//// The run's garage: a tab per robot (modify it, rebuild it on a spare
//// chassis), a New robot tab, the shared spare parts and what's selected.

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
import robots/rules/scale.{type Scale}

import robots/run/map
import robots/run/price
import robots/run/state.{type Run}
import robots/run/upgrade
import robots_client/common/kinds.{chassis_table, robot_table, spare_table}
import robots_client/common/preview.{preview_section, view_upgrade}
import robots_client/common/ui.{
  type Choice, type Screen, Choice, act, choice, note, screen, tabs, text,
}
import robots_client/common/wording.{describe_error, offer_deck, robot_title}
import robots_client/garage/model.{
  type Garage, type Msg, type Pick, type Tab, Assemble, BattleTab, BuyTab,
  ClickChassis, ClickInstalled, ClickOwnChassis, ClickSpare, Draft, ForSale,
  FrontTab, GoTab, Install, Leave, NewRobotTab, OverclockPicked, OwnChassis,
  Picked, Rebuild, Remove, Repair, RepairPicked, RobotTab, SellTab, SpareChassis,
  StockPart, StockRobot, Swap, UpgradePicked, at_battle, at_shop, current_tab,
  repair_target, upgrade_target,
}

/// What the garage shows: the run, what's selected, the open tab (made
/// valid, see `model.current_tab`) and the display scale.
/// What the garage's screens need. `news` and `upgraded` are what the
/// place's one use did, for its front tab once it's `Done`.
pub type GarageView {
  GarageView(
    run: Run,
    pick: Pick,
    tab: Tab,
    scale: Scale,
    news: String,
    upgraded: Option(#(String, upgrade.Change)),
  )
}

pub fn view_of(run: Run, garage: Garage, scale: Scale) -> GarageView {
  GarageView(
    run:,
    pick: garage.pick,
    tab: current_tab(run, garage.tab),
    scale:,
    news: "",
    upgraded: None,
  )
}

/// Whether the place's one use is spent.
pub fn is_done(g: GarageView) -> Bool {
  case g.run.phase {
    state.Done(_) -> True
    _ -> False
  }
}

/// What the place's one use did: the news, and the card it changed.
pub fn done_lines(g: GarageView) -> List(Element(Msg)) {
  [text("ally big", g.news), view_upgrade(g.scale, g.upgraded)]
}

/// Battle (before a battle) | Buy | Sell (at a shop) | a tab per robot |
/// + New robot.
pub fn garage_tabs(g: GarageView) -> Element(Msg) {
  let open = g.tab
  tabs(
    list.flatten([
      case at_battle(g.run), place_name(g.run) {
        True, _ -> [#("Battle", open == BattleTab, GoTab(BattleTab))]
        False, Ok(name) -> [#(name, open == FrontTab, GoTab(FrontTab))]
        False, Error(Nil) -> []
      },
      case at_shop(g.run) {
        True -> [
          #("Buy", open == BuyTab, GoTab(BuyTab)),
          #("Sell", open == SellTab, GoTab(SellTab)),
        ]
        False -> []
      },
      list.index_map(g.run.robots, fn(bot, r) {
        #(bot.name, open == RobotTab(r), GoTab(RobotTab(r)))
      }),
      [#("+ New robot", open == NewRobotTab, GoTab(NewRobotTab))],
    ]),
  )
}

/// The name of the place the run stands at, for its front tab.
pub fn place_name(run: Run) -> Result(String, Nil) {
  case run.phase {
    state.Repairing(_) -> Ok("Repair shop")
    state.Upgrading(_) -> Ok("Workshop")
    state.Salvaging(_) -> Ok("Crash site")
    state.Overclocking(_) -> Ok("Overclock bay")
    state.Fusing(_) -> Ok("Fusion press")
    state.Done(_) ->
      case option.to_result(run.at, Nil) |> result.try(map.node(run.map, _)) {
        Ok(map.Node(event: map.Workshop, ..)) -> Ok("Workshop")
        Ok(map.Node(event: map.OverclockBay, ..)) -> Ok("Overclock bay")
        Ok(map.Node(event: map.FusionPress, ..)) -> Ok("Fusion press")
        _ -> Error(Nil)
      }
    state.Choosing | state.Fighting(_) | state.Over -> Error(Nil)
  }
}

/// "THE ? WAS A CRASH SITE" when the node the player just reached was a
/// mystery on the map; nothing otherwise.
pub fn mystery(run: Run) -> Element(msg) {
  case option.to_result(run.at, Nil) |> result.try(map.node(run.map, _)) {
    Ok(map.Node(hidden: True, event:, ..)) ->
      text("news", "THE ? WAS " <> string.uppercase(what(event)))
    _ -> element.none()
  }
}

fn what(event: map.Event) -> String {
  case event {
    map.Battle(tier: map.Normal, ..) -> "an ambush"
    map.Battle(tier: map.Strong, ..) -> "a strong enemy's ambush"
    map.Battle(tier: map.Boss, ..) -> "the boss"
    map.RepairShop -> "a repair shop"
    map.Workshop -> "a workshop"
    map.CrashSite(..) -> "a crash site"
    map.OverclockBay -> "an Overclock bay"
    map.FusionPress -> "a Fusion press"
  }
}

/// A place's front tab: the tabs, its name, and what it's about.
pub fn front(
  g: GarageView,
  body: List(Element(Msg)),
  note: String,
  buttons: List(Element(Msg)),
  exit: String,
) -> Screen(Msg) {
  let title = case place_name(g.run) {
    Ok(name) -> string.uppercase(name)
    Error(Nil) -> ""
  }
  screen(
    [
      garage_tabs(g),
      html.div([attribute.class("front")], [
        mystery(g.run),
        text("banner big", title),
        ..body
      ]),
    ],
    note,
    buttons,
    [#(exit, Leave)],
  )
}

/// A button into the garage, on the first robot's tab.
pub fn to_garage(g: GarageView, label: String) -> List(Element(Msg)) {
  case g.run.robots {
    [] -> []
    _ -> [act(label, GoTab(RobotTab(0)))]
  }
}

/// The garage: a tab per robot, where it's modified or rebuilt on another
/// chassis, and one to assemble a new robot from a spare chassis. The
/// spare parts are shared.
pub fn view_garage(g: GarageView) -> Element(Msg) {
  html.div([], [
    garage_tabs(g),
    case g.tab {
      RobotTab(r) -> robot_room(g, r)
      NewRobotTab | BattleTab | FrontTab | BuyTab | SellTab -> new_robot_room(g)
    },
  ])
}

/// Spare parts in a table grouped by kind; `select` says which are picked
/// and what buttons they open.
pub fn spare_rows(
  g: GarageView,
  select: fn(Int) -> Choice(Msg),
) -> List(Element(Msg)) {
  case g.run.parts {
    [] -> [text("dim", "  none")]
    parts -> [spare_table(g.scale, parts, select)]
  }
}

/// Spare chassis in a table (none: no rows).
pub fn chassis_rows(
  g: GarageView,
  select: fn(Int) -> Choice(Msg),
) -> List(Element(Msg)) {
  case g.run.chassis {
    [] -> []
    spares -> [
      chassis_table(
        g.scale,
        list.index_map(spares, fn(c, i) { #(i, c) }),
        "Value",
        price.of_chassis,
        select,
      ),
    ]
  }
}

/// Repair (at a shop) and upgrade (at a workshop, an Overclock bay) for
/// what's picked, when one thing is.
pub fn service_actions(g: GarageView) -> List(Element(Msg)) {
  let run = g.run
  let repair = case at_shop(g.run), repair_target(g.pick) {
    True, Some(target) ->
      case state.repair_one_price(run, target) {
        Ok(cost) if cost > 0 && cost > run.money -> [
          note(
            "foe",
            "Repair costs "
              <> int.to_string(cost)
              <> " scrap; you have "
              <> int.to_string(run.money),
          ),
        ]
        Ok(cost) if cost > 0 -> [
          act("Repair · " <> int.to_string(cost) <> " scrap", RepairPicked),
        ]
        Ok(_) -> [note("dim", "as new")]
        Error(_) -> []
      }
    _, _ -> []
  }
  let upgrade = case run.phase, upgrade_target(g.pick) {
    state.Upgrading(_), Some(target) ->
      case state.target_part(run, target) {
        Ok(p) ->
          case upgrade.can_upgrade(p) {
            True -> [act("Upgrade", UpgradePicked)]
            False -> [note("dim", "every card is at its best")]
          }
        Error(_) -> []
      }
    state.Overclocking(_), Some(target) ->
      case state.target_part(run, target) {
        Ok(p) ->
          case upgrade.can_upgrade(p) {
            True -> [
              act(
                "Overclock · "
                  <> int.to_string(upgrade.overclock_percent)
                  <> "%: every card better, else every card Damaged",
                OverclockPicked,
              ),
            ]
            False -> [note("dim", "every card is at its best")]
          }
        Error(_) -> []
      }
    _, _ -> []
  }
  list.append(upgrade, repair)
}

/// One robot's room: the robot, the shared spare parts, and spare chassis
/// to rebuild it on. A picked row opens its buttons under it.
pub fn robot_room(g: GarageView, r: Int) -> Element(Msg) {
  let run = g.run
  let assert [bot, ..] = list.drop(run.robots, r)
  let #(installed, spare) = case g.pick {
    Picked(installed, spare) -> #(installed, spare)
    _ -> #(None, None)
  }
  // The change's button when it works, else the reason it doesn't.
  let gated = fn(button) {
    case fit_check(g) {
      Ok(lines) -> [button, ..lines]
      Error(why) -> [why]
    }
  }
  let installed_actions = case spare {
    Some(_) -> gated(act("Swap them", Swap))
    None -> list.append(gated(act("Remove part", Remove)), service_actions(g))
  }
  let spare_actions = case installed {
    Some(#(pr, _)) if pr == r -> gated(act("Swap them", Swap))
    _ ->
      list.append(
        gated(act("Install on " <> bot.name, Install(r))),
        service_actions(g),
      )
  }
  let robot =
    html.div([attribute.class("robot")], [
      text("ally", robot_title(g.scale, bot)),
      robot_table(
        g.scale,
        bot,
        Choice(g.pick == OwnChassis(r), ClickOwnChassis(r), service_actions(g)),
        fn(i) {
          Choice(
            installed == Some(#(r, i)),
            ClickInstalled(r, i),
            installed_actions,
          )
        },
      ),
    ])
  let chassis =
    chassis_rows(g, fn(c) {
      Choice(
        g.pick == SpareChassis(c),
        ClickChassis(c),
        gated(act("Rebuild " <> bot.name <> " on it", Rebuild)),
      )
    })
  html.div([attribute.class("garage")], [
    html.div([], [
      html.div([attribute.class("table")], [robot]),
      text("", "SPARE PARTS"),
      html.div(
        [attribute.class("table")],
        spare_rows(g, fn(j) {
          Choice(spare == Some(j), ClickSpare(j), spare_actions)
        }),
      ),
      case chassis {
        [] -> text("", "")
        _ ->
          html.div([attribute.class("table")], [
            text("", "SPARE CHASSIS · rebuild " <> bot.name <> " on one"),
            ..chassis
          ])
      },
    ]),
    view_selected(g),
  ])
}

/// Assemble a new robot: a spare chassis and spare parts.
pub fn new_robot_room(g: GarageView) -> Element(Msg) {
  let run = g.run
  let #(chassis, drafted) = case g.pick {
    Draft(c, parts, _) -> #(Some(c), parts)
    _ -> #(None, [])
  }
  let room = list.length(run.robots) < run.truck
  html.div([attribute.class("garage")], [
    html.div([], [
      text(
        "",
        "NEW ROBOT · "
          <> case room, run.chassis {
          False, _ ->
            "the truck is full ("
            <> int.to_string(run.truck)
            <> " robots): a spare chassis waits"
          True, [] -> "no spare chassis: win or buy one"
          True, _ ->
            case chassis {
              None -> "pick a spare chassis to build on"
              Some(_) -> "pick spare parts for it, then assemble"
            }
        },
      ),
      html.div([attribute.class("table")], [
        text("", "SPARE CHASSIS"),
        ..case run.chassis {
          [] -> [text("dim", "  none")]
          _ ->
            chassis_rows(g, fn(c) {
              choice(chassis == Some(c), ClickChassis(c))
            })
        }
      ]),
      text("", "SPARE PARTS"),
      html.div(
        [attribute.class("table")],
        spare_rows(g, fn(j) {
          case g.pick {
            Draft(..) -> choice(list.contains(drafted, j), ClickSpare(j))
            Picked(_, spare) ->
              Choice(spare == Some(j), ClickSpare(j), service_actions(g))
            _ -> choice(False, ClickSpare(j))
          }
        }),
      ),
    ]),
    view_selected(g),
  ])
}

/// The dock's line for the garage: what to do with what's picked, or
/// whether a new robot can be built.
pub fn garage_note(g: GarageView) -> String {
  case g.pick, g.tab {
    Draft(chassis, parts, _), _ ->
      case state.assemble(g.run, "New", chassis, parts) {
        Ok(_) -> "✓ it can be built: assemble it"
        Error(e) -> "✗ " <> describe_error(e)
      }
    _, RobotTab(r) ->
      case list.drop(g.run.robots, r) {
        [bot, ..] -> bot.name <> " · " <> hint(g.pick)
        [] -> hint(g.pick)
      }
    _, _ -> hint(g.pick)
  }
}

/// The dock's buttons for the garage's open tab: repair a whole robot (at
/// a shop), assemble a new one.
pub fn garage_buttons(g: GarageView) -> List(Element(Msg)) {
  case g.tab, g.pick {
    NewRobotTab, Draft(..) -> [act("Assemble robot", Assemble)]
    RobotTab(r), _ ->
      case at_shop(g.run), list.drop(g.run.robots, r) {
        True, [bot, ..] ->
          case state.repair_price(bot) {
            0 -> []
            cost -> [
              act(
                "Repair all of "
                  <> bot.name
                  <> " · "
                  <> int.to_string(cost)
                  <> " scrap",
                Repair(r),
              ),
            ]
          }
        _, _ -> []
      }
    _, _ -> []
  }
}

/// The cards of what's selected: an installed part, a spare, both (what
/// goes out and what comes in), or a chassis being built on.
pub fn view_selected(g: GarageView) -> Element(Msg) {
  let run = g.run
  let installed_part = fn(r, i) {
    case list.drop(run.robots, r) {
      [bot, ..] -> list.drop(bot.parts, i) |> list.first |> option.from_result
      [] -> None
    }
  }
  let spare_part = fn(i) {
    list.drop(run.parts, i) |> list.first |> option.from_result
  }
  let sections = case g.pick {
    Picked(installed, spare) -> {
      let out =
        option.then(installed, fn(pair) { installed_part(pair.0, pair.1) })
      let incoming = option.then(spare, spare_part)
      case out, incoming {
        Some(o), Some(n) -> [
          preview_section(g.scale, "OUT", o),
          preview_section(g.scale, "IN", n),
        ]
        Some(o), None -> [preview_section(g.scale, "", o)]
        None, Some(n) -> [preview_section(g.scale, "", n)]
        None, None -> [
          text("dim", "Select a part, spare or chassis to see its cards."),
        ]
      }
    }
    Draft(chassis, _, last) -> {
      let body =
        list.drop(run.chassis, chassis)
        |> list.first
        |> option.from_result
        |> option.map(builder.body)
      list.flatten([
        case body {
          Some(b) -> [preview_section(g.scale, "CHASSIS", b)]
          None -> []
        },
        case option.then(last, spare_part) {
          Some(p) -> [preview_section(g.scale, "PART", p)]
          None -> []
        },
      ])
    }
    ForSale(StockPart, i) ->
      case list.drop(run.shop.parts, i) {
        [p, ..] -> [preview_section(g.scale, "FOR SALE", p)]
        [] -> []
      }
    ForSale(StockRobot, i) ->
      case list.drop(run.shop.robots, i) {
        [o, ..] -> [
          text("", "FOR SALE: " <> o.name <> " · " <> offer_deck(o)),
          preview_section(g.scale, "CHASSIS", builder.body(o.chassis)),
          ..list.map(o.parts, preview_section(g.scale, "PART", _))
        ]
        [] -> []
      }
    OwnChassis(r) ->
      case list.drop(run.robots, r) {
        [bot, ..] -> [preview_section(g.scale, "", builder.body(bot.chassis))]
        [] -> []
      }
    SpareChassis(c) ->
      case list.drop(run.chassis, c) {
        [frame, ..] -> [
          preview_section(g.scale, "CHASSIS", builder.body(frame)),
        ]
        [] -> []
      }
  }
  html.div([attribute.class("preview")], sections)
}

pub fn hint(pick: Pick) -> String {
  case pick {
    Picked(None, None) ->
      "pick a part or spare: its buttons open under it; a spare chassis to rebuild on"
    Picked(Some(_), None) -> "remove it, or pick a spare to swap it for"
    Picked(None, Some(_)) -> "install it, or pick an installed part to swap"
    Picked(Some(_), Some(_)) -> "swap them, or change either pick"
    Draft(..) -> "pick spare parts for the new robot, then assemble"
    OwnChassis(_) -> "the chassis' own cards; it can be repaired at a shop"
    ForSale(..) -> "on sale: buy it with the button under it"
    SpareChassis(_) -> "rebuild the robot on it: the parts that fit move over"
  }
}

/// What the selected change would do to each robot it could apply to:
/// "✓ fits on Tinker" or "✗ Tinker: Too heavy: 14, max weight 12".
/// Whether the picked change works: `Ok` with what to know about it (the
/// parts a rebuild sends to the spares), or `Error` with why not.
pub fn fit_check(g: GarageView) -> Result(List(Element(Msg)), Element(Msg)) {
  let run = g.run
  let why = fn(e) { note("foe", "✗ " <> describe_error(e)) }
  let plain = fn(result) {
    case result {
      Ok(_) -> Ok([])
      Error(e) -> Error(why(e))
    }
  }
  case g.pick, g.tab {
    Picked(None, Some(spare)), RobotTab(r) ->
      plain(state.install(run, r, spare))
    SpareChassis(c), RobotTab(r) ->
      case state.rebuild(run, r, c) {
        Ok(#(_, [])) -> Ok([])
        Ok(#(_, dropped)) ->
          Ok([
            note(
              "dim",
              "to the spares: "
                <> string.join(list.map(dropped, part.display_name), ", "),
            ),
          ])
        Error(e) -> Error(why(e))
      }
    Picked(Some(#(r, i)), Some(spare)), _ -> plain(state.swap(run, r, i, spare))
    Picked(Some(#(r, i)), None), _ -> plain(state.uninstall(run, r, i))
    _, _ -> Ok([])
  }
}
