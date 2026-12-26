//// The hangar's messages, by what they change:
////
//// - `select`: only the hangar (what's selected, which tab is open);
//// - `edit`: the designs, reading the profile for the fabricator's spares;
//// - `spend`: the profile too (research, selling);
//// - `start`: a run from the designs.
////
//// They're pure; the root saves the profile and the run, and shows the
//// messages.

import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import robots/construction/part
import robots/meta/blueprint.{type Blueprint, ChassisBlueprint, PartBlueprint}
import robots/meta/profile.{type Profile}
import robots/run/state.{type Run}
import robots_client/common/wording.{describe_profile_error}
import robots_client/hangar/model.{
  type Hangar, type Msg, AddPart, AssembleDesign, Hangar, HangarGo,
  HangarInstalled, HangarOwnChassis, HangarSelect, HangarSpare,
  HangarSpareChassis, NewRoom, NoHangarPick, PickDesignChassis, PickDraft,
  PickFound, PickGarage, PickSpareChassis, RemovePart, Research, Room,
  SellBlueprint, StartRun, SwapPart, ToMenu, UseChassis, at, change_room,
  rebuild_room, room, spare_chassis, spare_parts, tidy, toggle,
}

/// What a hangar message did.
pub type Outcome {
  /// The hangar and the profile after it, and what to tell the player (""
  /// for nothing).
  Changed(hangar: Hangar, profile: Profile, message: String)
  /// It can't be done, and why.
  Refused(reason: String)
  /// A run started with the fabricated robots.
  Started(profile: Profile, run: Run)
  /// Back to the start menu.
  Menu
}

/// `seed` seeds a run, if one starts.
pub fn update(h: Hangar, p: Profile, msg: Msg, seed: Int) -> Outcome {
  case msg {
    ToMenu -> Menu
    StartRun ->
      case start(p, h, seed) {
        Ok(#(p, run)) -> Started(p, run)
        Error(e) -> Refused(describe_profile_error(e))
      }
    Research | SellBlueprint ->
      case spend(p, h, msg) {
        Ok(#(p, h, message)) -> Changed(h, p, message)
        Error(e) -> Refused(describe_profile_error(e))
      }
    AddPart | RemovePart | SwapPart | UseChassis | AssembleDesign ->
      case edit(p, h, msg) {
        Ok(#(h, message)) -> Changed(h, p, message)
        Error(reason) -> Refused(reason)
      }
    HangarSelect(_)
    | HangarGo(_)
    | HangarOwnChassis
    | HangarInstalled(_)
    | HangarSpare(_)
    | HangarSpareChassis(_) -> Changed(select(h, msg), p, "")
  }
}

/// Selecting and switching tabs.
fn select(h: Hangar, msg: Msg) -> Hangar {
  let toggle_pick = fn(pick) {
    case h.pick == pick {
      True -> NoHangarPick
      False -> pick
    }
  }
  case msg {
    HangarSelect(pick) -> Hangar(..h, pick: toggle_pick(pick))
    HangarGo(screen) -> Hangar(..h, screen:, pick: NoHangarPick)
    HangarOwnChassis -> Hangar(..h, pick: toggle_pick(PickDesignChassis))
    HangarInstalled(i) -> {
      let pick = case h.pick {
        PickGarage(installed, spare) -> PickGarage(toggle(installed, i), spare)
        _ -> PickGarage(Some(i), None)
      }
      Hangar(..h, pick: tidy(pick))
    }
    HangarSpare(i) -> {
      let pick = case h.pick {
        PickDraft(c, parts) ->
          PickDraft(c, case list.contains(parts, i) {
            True -> list.filter(parts, fn(x) { x != i })
            False -> list.append(parts, [i])
          })
        PickGarage(installed, spare) -> PickGarage(installed, toggle(spare, i))
        _ -> PickGarage(None, Some(i))
      }
      Hangar(..h, pick: tidy(pick))
    }
    HangarSpareChassis(i) ->
      Hangar(..h, pick: case h.screen, h.pick {
        NewRoom, PickDraft(c, _) if c == i -> NoHangarPick
        NewRoom, _ -> PickDraft(i, [])
        _, PickSpareChassis(c) if c == i -> NoHangarPick
        _, _ -> PickSpareChassis(i)
      })
    _ -> h
  }
}

/// Changes to the designs, from the fabricator's spares. `Ok` carries a
/// message to show ("" for none); `Error` why it can't be done.
fn edit(p: Profile, h: Hangar, msg: Msg) -> Result(#(Hangar, String), String) {
  let spares = spare_parts(p, h.designs)
  let quiet = fn(h) { Ok(#(h, "")) }
  case msg, h.pick {
    AddPart, PickGarage(None, Some(j)) -> changed(p, h, [], [j])
    RemovePart, PickGarage(Some(i), None) -> changed(p, h, [i], [])
    SwapPart, PickGarage(Some(i), Some(j)) -> changed(p, h, [i], [j])
    // Rebuild the design on a spare chassis: the parts that fit stay, the
    // rest go back to the fabricator's spares.
    UseChassis, PickSpareChassis(c) -> {
      use #(designs, dropped) <- result.try(
        rebuild_room(p, h, c) |> result.map_error(describe_profile_error),
      )
      let after = Hangar(..h, designs:, pick: NoHangarPick)
      let rebuilt = room(after)
      Ok(#(
        after,
        "Rebuilt "
          <> rebuilt.name
          <> " on the "
          <> rebuilt.chassis
          <> "."
          <> case dropped {
          [] -> ""
          _ ->
            " Back to the spares: "
            <> string.join(list.map(dropped, part.display_name), ", ")
            <> "."
        },
      ))
    }
    AssembleDesign, PickDraft(c, parts) ->
      case at(spare_chassis(p, h.designs), c) {
        Some(chassis) -> {
          let new =
            profile.Design(
              name: state.name_for(
                chassis,
                list.map(h.designs, fn(d) { d.name }),
              ),
              chassis:,
              parts: list.filter_map(parts, fn(j) {
                at(spares, j) |> option.to_result(Nil)
              }),
            )
          use _ <- result.try(
            profile.fabricate(p, new)
            |> result.map_error(describe_profile_error),
          )
          quiet(Hangar(
            designs: list.append(h.designs, [new]),
            pick: NoHangarPick,
            screen: Room(list.length(h.designs)),
          ))
        }
        None -> quiet(h)
      }
    _, _ -> quiet(h)
  }
}

/// A part change to the open room's design (`change_room`).
fn changed(
  p: Profile,
  h: Hangar,
  off: List(Int),
  on: List(Int),
) -> Result(#(Hangar, String), String) {
  case change_room(p, h, off, on) {
    Ok(designs) -> Ok(#(Hangar(..h, designs:, pick: NoHangarPick), ""))
    Error(e) -> Error(describe_profile_error(e))
  }
}

/// Research a found blueprint, or sell the selected one. Returns the new
/// profile, the hangar and what to tell the player.
fn spend(
  p: Profile,
  h: Hangar,
  msg: Msg,
) -> Result(#(Profile, Hangar, String), profile.Error) {
  case msg, h.pick {
    Research, PickFound(b) -> {
      use p <- result.map(profile.research(p, b))
      let message = case b {
        ChassisBlueprint(_) ->
          "Researched "
          <> blueprint.describe(b)
          <> ": build another robot on it in the + New robot tab."
        PartBlueprint(_) ->
          "Researched " <> blueprint.describe(b) <> ": it's in the fabricator."
      }
      #(p, Hangar(..h, pick: NoHangarPick), message)
    }
    SellBlueprint, PickFound(b) -> sold(h, b, profile.sell_found(p, b))
    SellBlueprint, PickGarage(None, Some(j)) ->
      case at(spare_parts(p, h.designs), j) {
        Some(c) -> {
          let b = PartBlueprint(c)
          sold(h, b, profile.sell_researched(p, b))
        }
        None -> Ok(#(p, h, ""))
      }
    SellBlueprint, PickSpareChassis(i) ->
      case at(spare_chassis(p, h.designs), i) {
        Some(name) -> {
          let b = ChassisBlueprint(name)
          sold(h, b, profile.sell_researched(p, b))
        }
        None -> Ok(#(p, h, ""))
      }
    _, _ -> Ok(#(p, h, ""))
  }
}

/// After a sale: a found blueprint stays selected while copies are left;
/// a spare's indexes shift, so its selection is cleared.
fn sold(
  h: Hangar,
  b: Blueprint,
  result: Result(Profile, profile.Error),
) -> Result(#(Profile, Hangar, String), profile.Error) {
  use p <- result.map(result)
  let left = case h.pick {
    PickFound(_) -> list.contains(p.found, b)
    _ -> False
  }
  let pick = case left {
    True -> h.pick
    False -> NoHangarPick
  }
  #(p, Hangar(..h, pick:), "Sold " <> blueprint.describe(b) <> ".")
}

/// Save the designs into the profile and start a run with the fabricated
/// robots.
fn start(
  p: Profile,
  h: Hangar,
  seed: Int,
) -> Result(#(Profile, Run), profile.Error) {
  use p <- result.try(profile.set_designs(p, h.designs))
  use run <- result.map(profile.start(p, seed))
  #(p, run)
}
