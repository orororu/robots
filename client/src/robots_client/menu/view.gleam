//// The start menu: continue the saved run or start a new one.

import gleam/int
import gleam/list
import gleam/option.{None, Some}

import robots/meta/profile.{type Profile}
import robots/rules/scale.{type Scale}
import robots/run/state
import robots_client/common/kinds.{robot_summaries}
import robots_client/common/ui.{type Screen, act, screen, text}
import robots_client/menu/model.{
  type Menu, type Msg, AskReset, CancelReset, ContinueRun, NewGame, ResetGame,
}

pub fn view_menu(menu: Menu, p: Profile, s: Scale) -> Screen(Msg) {
  case menu.resetting {
    True ->
      screen(
        [
          text("", "RESET GAME"),
          text(
            "",
            "Erase everything: Data, researched blueprints, designs, the "
              <> "truck and fabricator upgrades, and the run in progress. "
              <> "You start again as a new player.",
          ),
        ],
        "This can't be undone.",
        [act("Back", CancelReset)],
        [#("Erase everything", ResetGame)],
      )
    False -> view_choices(menu, p, s)
  }
}

fn view_choices(menu: Menu, p: Profile, s: Scale) -> Screen(Msg) {
  let continue = case menu.saved {
    Some(run) -> {
      let where = case run.phase {
        state.Over -> "over, not paid out yet"
        state.Fighting(_) -> "before a battle"
        state.Repairing(_) -> "at a repair shop"
        state.Upgrading(_) -> "at a workshop"
        state.Salvaging(_) -> "at a crash site or archive"
        state.Overclocking(_) -> "at an Overclock bay"
        state.Fusing(_) -> "at a Fusion press"
        state.Done(_) -> "about to leave a stop"
        state.Choosing -> "on the map"
      }
      [
        text(
          "",
          "YOUR RUN · level "
            <> int.to_string(run.level)
            <> ", "
            <> where
            <> " · "
            <> int.to_string(run.money)
            <> " scrap · "
            <> int.to_string(list.length(run.wins))
            <> " battles won"
            <> case run.robots {
            [] -> " · no robots left"
            _ -> ""
          },
        ),
        ..robot_summaries(s, run.robots)
      ]
    }
    None -> [text("dim", "No run in progress.")]
  }
  case menu.saved {
    Some(run) -> {
      let e = profile.earnings(p, run)
      screen(
        [text("", "MENU"), ..continue],
        "Continue your run, or start a new one.",
        [
          act(
            "New run · abandons this one (it pays "
              <> int.to_string(e.data + e.bonus)
              <> " Data, as if lost)",
            NewGame,
          ),
          act("Reset game · erase all progress", AskReset),
        ],
        [#("Continue", ContinueRun)],
      )
    }
    None ->
      screen(
        [text("", "MENU"), ..continue],
        "",
        [act("Reset game · erase all progress", AskReset)],
        [#("New run", NewGame)],
      )
  }
}
