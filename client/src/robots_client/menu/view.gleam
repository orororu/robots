//// The start menu: continue the saved run or start a new one.

import gleam/int
import gleam/list
import gleam/option.{None, Some}

import lustre/element.{type Element}
import lustre/element/html
import robots/meta/profile.{type Profile}
import robots/rules/scale.{type Scale}
import robots/run/state
import robots_client/common/kinds.{robot_summaries}
import robots_client/common/ui.{button, button_class, text}
import robots_client/menu/model.{type Menu, type Msg, ContinueRun, NewGame}

pub fn view_menu(menu: Menu, p: Profile, s: Scale) -> Element(Msg) {
  let continue = case menu.saved {
    Some(run) -> {
      let where = case run.phase {
        state.Over -> "over, not paid out yet"
        state.Fighting(_) -> "before a battle"
        state.Repairing(_) -> "at a repair shop"
        state.Upgrading(_) -> "at a workshop"
        state.Salvaging(_) -> "at a crash site"
        state.Overclocking(_) -> "at an Overclock bay"
        state.Fusing(_) -> "at a Fusion press"
        state.Choosing -> "on the map"
      }
      [
        button_class(">>> Continue", "banner", ContinueRun),
        text(
          "dim",
          "    level "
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
    None -> [text("dim", "    Continue: no run in progress")]
  }
  let new = case menu.saved {
    Some(run) -> {
      let e = profile.earnings(p, run)
      button(
        ">>> New run · abandons the current one (it pays "
          <> int.to_string(e.data + e.bonus)
          <> " Data, as if lost)",
        NewGame,
      )
    }
    None -> button_class(">>> New run", "banner", NewGame)
  }
  html.div([], [text("", "MENU"), ..list.append(continue, [new])])
}
