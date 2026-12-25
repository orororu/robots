//// The hangar between runs: the overview, the research lab, a tab per
//// robot design and a New robot tab.

import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import robots/construction/builder
import robots/construction/part
import robots/meta/blueprint.{type Blueprint, ChassisBlueprint, PartBlueprint}
import robots/meta/profile.{type Profile}
import robots/rules/scale.{type Scale}

import robots/run/price
import robots/run/state
import robots_client/common/kinds.{chassis_table, robot_table, spare_table}
import robots_client/common/preview.{preview_section}
import robots_client/common/ui.{
  type Choice, type Screen, Choice, act, act_bad, button_class, choice,
  choice_item, note, screen, tabs, text,
}
import robots_client/common/wording.{describe_profile_error, needs, robot_title}
import robots_client/hangar/model.{
  type Hangar, type Msg, AddPart, AssembleDesign, Hangar, HangarGo,
  HangarInstalled, HangarOwnChassis, HangarSelect, HangarSpare,
  HangarSpareChassis, Lab, NewRoom, Overview, PickDesignChassis, PickDraft,
  PickFound, PickGarage, PickSpareChassis, RemovePart, Research, Room,
  SellBlueprint, StartRun, SwapPart, ToMenu, UseChassis, at, blueprint_component,
  change_room, design_bot, rebuild_room, room, spare_chassis, spare_parts,
}

/// What the hangar's views need: the profile, the hangar being edited, and
/// the display scale.
pub type HangarView {
  HangarView(profile: Profile, hangar: Hangar, scale: Scale)
}

pub fn view_hangar(v: HangarView) -> Screen(Msg) {
  let h = v.hangar
  let h = case h.screen == NewRoom && !can_design(v) {
    True -> Hangar(..h, screen: Overview)
    False -> h
  }
  let v = HangarView(..v, hangar: h)
  let #(body, note) = case h.screen {
    Overview -> #(
      view_hangar_overview(v),
      "click a robot to change it in its tab",
    )
    Lab -> #(view_lab(v), "pick a blueprint: its buttons open under it")
    Room(_) -> #(design_room(v), room_hint(h.pick))
    NewRoom -> new_design_room(v)
  }
  let assemble = case h.screen, h.pick {
    NewRoom, PickDraft(..) -> [act("Assemble robot", AssembleDesign)]
    _, _ -> []
  }
  screen(
    [hangar_tabs(v), body],
    note,
    list.append(assemble, [act("Menu", ToMenu)]),
    [#("Start a run", StartRun)],
  )
}

/// Whether the design can be fabricated, or why not.
pub fn design_status(p: Profile, d: profile.Design) -> Element(Msg) {
  case profile.fabricate(p, d) {
    Ok(bot) ->
      case state.build(bot) {
        Ok(_) -> text("ally", "✓ ready to fabricate")
        Error(state.CantBuild(errors:, ..)) ->
          text(
            "dim",
            "✓ ready to fabricate · sits battles out: " <> needs(errors),
          )
        Error(_) -> text("ally", "✓ ready to fabricate")
      }
    Error(e) -> text("foe", "✗ " <> describe_profile_error(e))
  }
}

/// Whether another robot could be designed: a spare chassis, and room in
/// the truck.
pub fn can_design(v: HangarView) -> Bool {
  let h = v.hangar
  spare_chassis(v.profile, h.designs) != []
  && list.length(h.designs) < v.profile.truck
}

pub fn hangar_tabs(v: HangarView) -> Element(Msg) {
  let h = v.hangar
  let found = list.length(v.profile.found)
  tabs([
    #("Hangar", h.screen == Overview, HangarGo(Overview)),
    #(
      "Research lab"
        <> case found {
        0 -> ""
        n -> " (" <> int.to_string(n) <> ")"
      },
      h.screen == Lab,
      HangarGo(Lab),
    ),
    ..list.append(
      list.index_map(h.designs, fn(d, i) {
        #(d.name, h.screen == Room(i), HangarGo(Room(i)))
      }),
      case can_design(v) {
        True -> [#("+ New robot", h.screen == NewRoom, HangarGo(NewRoom))]
        False -> []
      },
    )
  ])
}

pub fn view_hangar_overview(v: HangarView) -> Element(Msg) {
  let h = v.hangar
  let p = v.profile
  html.div([], [
    text(
      "",
      "HANGAR · the truck carries "
        <> int.to_string(p.truck)
        <> " robots · the fabricator builds each one for every run from its components",
    ),
    text("", "ROBOTS · click one to change it in its tab"),
    ..list.index_map(h.designs, fn(d, i) {
      let open = HangarGo(Room(i))
      case design_bot(d) {
        Some(bot) ->
          html.div([attribute.class("robot")], [
            button_class(robot_title(v.scale, bot), "ally", open),
            robot_table(v.scale, bot, choice(False, open), fn(_) {
              choice(False, open)
            }),
            design_status(v.profile, d),
          ])
        None -> text("foe", "  " <> d.name <> ": unknown chassis " <> d.chassis)
      }
    })
  ])
}

pub fn view_lab(v: HangarView) -> Element(Msg) {
  let h = v.hangar
  let p = v.profile
  let found =
    list.map(p.found, fn(b) {
      let cost = blueprint.research_cost(b)
      choice_item(
        "  "
          <> blueprint.describe(b)
          <> " · research "
          <> int.to_string(cost)
          <> " Data",
        "",
        Choice(h.pick == PickFound(b), HangarSelect(PickFound(b)), [
          case cost > p.data {
            True ->
              note(
                "foe",
                "Research costs "
                  <> int.to_string(cost)
                  <> " Data; you have "
                  <> int.to_string(p.data),
              )
            False ->
              act("Research · " <> int.to_string(cost) <> " Data", Research)
          },
          sell_button(b),
        ]),
      )
    })
  let preview = case h.pick {
    PickFound(b) ->
      case blueprint_component(b) {
        Some(c) -> preview_section(v.scale, "", c)
        None -> text("dim", "")
      }
    _ -> text("dim", "Pick a blueprint to see its cards.")
  }
  html.div([], [
    html.div([attribute.class("garage")], [
      html.div([], [
        text(
          "",
          "RESEARCH LAB · blueprints found in runs: research one to get its component in the fabricator",
        ),
        html.div([attribute.class("table")], case found {
          [] -> [
            text(
              "dim",
              "  none yet: strong enemies sometimes drop one, bosses always",
            ),
          ]
          _ -> found
        }),
      ]),
      html.div([attribute.class("preview")], [preview]),
    ]),
  ])
}

/// The fabricator's spare components, one per copy, in a table grouped by
/// kind; `chosen` are selected. Installing one takes it off the list.
pub fn fabricator_spare_rows(
  v: HangarView,
  select: fn(Int) -> Choice(Msg),
) -> List(Element(Msg)) {
  let h = v.hangar
  case spare_parts(v.profile, h.designs) {
    [] -> [text("dim", "  none: research blueprints in the research lab")]
    parts -> [spare_table(v.scale, parts, select)]
  }
}

/// The fabricator's spare chassis in a table (none: no rows); `chosen` is
/// selected.
pub fn fabricator_chassis_rows(
  v: HangarView,
  select: fn(Int) -> Choice(Msg),
) -> List(Element(Msg)) {
  let h = v.hangar
  let spares =
    spare_chassis(v.profile, h.designs)
    |> list.index_map(fn(name, i) {
      blueprint.chassis(name) |> result.map(fn(c) { #(i, c) })
    })
    |> result.values
  case spares {
    [] -> []
    _ -> [
      chassis_table(v.scale, spares, "Value", price.of_chassis, select),
    ]
  }
}

pub fn spare_chassis_at(v: HangarView, i: Int) -> Option(builder.Chassis) {
  let h = v.hangar
  option.then(at(spare_chassis(v.profile, h.designs), i), fn(name) {
    option.from_result(blueprint.chassis(name))
  })
}

/// A design's room, like a robot's tab in a run: the robot, the
/// fabricator's spare components and chassis. Install, remove, swap,
/// rebuild on another chassis, or sell a spare.
pub fn design_room(v: HangarView) -> Element(Msg) {
  let h = v.hangar
  let s = v.scale
  let d = room(h)
  let spares = spare_parts(v.profile, h.designs)
  let #(installed, spare) = case h.pick {
    PickGarage(installed, spare) -> #(installed, spare)
    _ -> #(None, None)
  }
  // A change the rules refuse (`change_room`) shows why instead of its
  // button.
  let try_change = fn(off, on, label, msg) {
    case change_room(v.profile, h, off, on) {
      Ok(_) -> act(label, msg)
      Error(e) -> note("foe", "✗ " <> describe_profile_error(e))
    }
  }
  let installed_actions = fn(i) {
    case spare {
      Some(j) -> [try_change([i], [j], "Swap them", SwapPart)]
      None -> [try_change([i], [], "Remove part", RemovePart)]
    }
  }
  let spare_actions = fn(j) {
    case installed {
      Some(i) -> [try_change([i], [j], "Swap them", SwapPart)]
      None ->
        list.flatten([
          [try_change([], [j], "Install on " <> d.name, AddPart)],
          case at(spares, j) {
            Some(c) -> [sell_button(PartBlueprint(c))]
            None -> []
          },
        ])
    }
  }
  let robot = case design_bot(d) {
    Some(bot) ->
      html.div([attribute.class("robot")], [
        text("ally", robot_title(s, bot)),
        robot_table(
          s,
          bot,
          choice(h.pick == PickDesignChassis, HangarOwnChassis),
          fn(i) {
            Choice(
              installed == Some(i),
              HangarInstalled(i),
              installed_actions(i),
            )
          },
        ),
        design_status(v.profile, d),
      ])
    None -> text("foe", "  " <> d.name <> ": unknown chassis")
  }
  let chassis_rows =
    fabricator_chassis_rows(v, fn(i) {
      Choice(
        h.pick == PickSpareChassis(i),
        HangarSpareChassis(i),
        list.flatten([
          rebuild_check(v, d, i),
          case at(spare_chassis(v.profile, h.designs), i) {
            Some(name) -> [sell_button(ChassisBlueprint(name))]
            None -> []
          },
        ]),
      )
    })
  let previews = case h.pick {
    PickGarage(installed, spare) ->
      case
        option.then(installed, at(d.parts, _)),
        option.then(spare, at(spares, _))
      {
        Some(o), Some(n) -> [
          preview_section(v.scale, "OUT", o),
          preview_section(v.scale, "IN", n),
        ]
        Some(o), None -> [preview_section(v.scale, "", o)]
        None, Some(n) -> [preview_section(v.scale, "", n)]
        None, None -> []
      }
    PickSpareChassis(i) ->
      case spare_chassis_at(v, i) {
        Some(c) -> [preview_section(v.scale, "CHASSIS", builder.body(c))]
        None -> []
      }
    PickDesignChassis ->
      case blueprint.chassis(d.chassis) {
        Ok(c) -> [preview_section(v.scale, "", builder.body(c))]
        Error(Nil) -> []
      }
    _ -> []
  }
  let previews = case previews {
    [] -> [text("dim", "Pick a part, component or chassis to see its cards.")]
    _ -> previews
  }
  html.div([attribute.class("garage")], [
    html.div([], [
      html.div([attribute.class("table")], [robot]),
      text(
        "",
        "FABRICATOR · spare components it can make, one per researched blueprint",
      ),
      html.div(
        [attribute.class("table")],
        fabricator_spare_rows(v, fn(j) {
          Choice(spare == Some(j), HangarSpare(j), spare_actions(j))
        }),
      ),
      case chassis_rows {
        [] -> text("", "")
        _ ->
          html.div([attribute.class("table")], [
            text("", "SPARE CHASSIS · rebuild " <> d.name <> " on one"),
            ..chassis_rows
          ])
      },
    ]),
    html.div([attribute.class("preview")], previews),
  ])
}

/// What rebuilding design `d` on spare chassis `i` would do
/// (`rebuild_room`): its button and what happens, or why it can't.
fn rebuild_check(
  v: HangarView,
  d: profile.Design,
  i: Int,
) -> List(Element(Msg)) {
  case rebuild_room(v.profile, v.hangar, i) {
    Ok(#(designs, dropped)) -> {
      let back = case dropped {
        [] -> ""
        _ ->
          " · back to the spares: "
          <> string.join(list.map(dropped, part.display_name), ", ")
      }
      let rebuilt =
        option.then(at(designs, model.room_index(v.hangar)), design_bot)
        |> option.map(state.build)
      [
        act("Rebuild " <> d.name <> " on it", UseChassis),
        case rebuilt {
          Some(Error(state.CantBuild(errors:, ..))) ->
            note(
              "dim",
              "✓ it fits, but sits battles out: " <> needs(errors) <> back,
            )
          _ ->
            note("ally", case dropped {
              [] -> "✓ every part fits"
              _ -> "✓ it works" <> back
            })
        },
      ]
    }
    Error(e) -> [note("foe", "✗ " <> describe_profile_error(e))]
  }
}

/// The dock's line in a design's room.
fn room_hint(pick: model.HangarPick) -> String {
  case pick {
    PickGarage(Some(_), None) -> "remove it, or pick a component to swap it for"
    PickGarage(None, Some(_)) -> "install it, or pick an installed part to swap"
    PickGarage(Some(_), Some(_)) -> "swap them, or change either pick"
    PickSpareChassis(_) ->
      "rebuild the robot on it: the parts that fit move over"
    PickDesignChassis -> "the chassis' own cards"
    _ ->
      "pick a part or component: its buttons open under it; a spare chassis to rebuild on"
  }
}

/// A new design from a spare chassis and spare components, while the
/// truck has room for another robot.
pub fn new_design_room(v: HangarView) -> #(Element(Msg), String) {
  let h = v.hangar
  let p = v.profile
  let spares = spare_parts(p, h.designs)
  let #(chassis, drafted) = case h.pick {
    PickDraft(c, parts) -> #(Some(c), parts)
    _ -> #(None, [])
  }
  let room_left = list.length(h.designs) < p.truck
  let chassis_rows =
    fabricator_chassis_rows(v, fn(i) {
      choice(chassis == Some(i), HangarSpareChassis(i))
    })
  let check = case h.pick, room_left {
    PickDraft(c, parts), True -> {
      let attempt =
        option.map(spare_chassis_at(v, c), fn(frame) {
          builder.build(
            "New",
            frame,
            list.filter_map(parts, fn(j) {
              at(spares, j) |> option.to_result(Nil)
            }),
          )
        })
      case attempt {
        Some(Ok(_)) -> "✓ it can be built: assemble it"
        Some(Error(errors)) ->
          case builder.only_missing(errors) {
            True ->
              "✓ it can be built, and finished in a run (it sits battles out: "
              <> needs(errors)
              <> "): assemble it"
            False ->
              "✗ "
              <> string.join(list.map(errors, builder.describe_error), "; ")
          }
        None -> ""
      }
    }
    _, _ -> "pick a spare chassis, then components for it"
  }
  let previews = case h.pick {
    PickDraft(c, parts) ->
      list.flatten([
        case spare_chassis_at(v, c) {
          Some(frame) -> [
            preview_section(v.scale, "CHASSIS", builder.body(frame)),
          ]
          None -> []
        },
        case list.last(parts) {
          Ok(j) ->
            case at(spares, j) {
              Some(part) -> [preview_section(v.scale, "PART", part)]
              None -> []
            }
          Error(Nil) -> []
        },
      ])
    _ -> [text("dim", "Pick a spare chassis to build on.")]
  }
  #(
    html.div([attribute.class("garage")], [
      html.div([], [
        text(
          "",
          "NEW ROBOT · "
            <> case room_left, chassis_rows, chassis {
            False, _, _ ->
              "the truck carries "
              <> int.to_string(p.truck)
              <> " robots: there's no room for another"
            True, [], _ -> "no spare chassis: research a chassis blueprint"
            True, _, None -> "pick a spare chassis to build on"
            True, _, Some(_) -> "pick components for it, then assemble"
          },
        ),
        html.div([attribute.class("table")], [
          text("", "SPARE CHASSIS"),
          ..case chassis_rows {
            [] -> [text("dim", "  none")]
            _ -> chassis_rows
          }
        ]),
        text("", "FABRICATOR · spare components"),
        html.div(
          [attribute.class("table")],
          fabricator_spare_rows(v, fn(j) {
            choice(list.contains(drafted, j), HangarSpare(j))
          }),
        ),
      ]),
      html.div([attribute.class("preview")], previews),
    ]),
    check,
  )
}

pub fn sell_button(b: Blueprint) -> Element(Msg) {
  act_bad(
    "Sell · +" <> int.to_string(profile.sell_price(b)) <> " Data",
    SellBlueprint,
  )
}
