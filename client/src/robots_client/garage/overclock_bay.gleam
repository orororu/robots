//// The Overclock bay: gamble one component, in the garage. Its front tab
//// tells the odds.

import gleam/int
import robots/run/upgrade
import robots_client/common/ui.{type Screen, screen, text}
import robots_client/garage/model.{type Msg, FrontTab, Leave}
import robots_client/garage/view.{
  type GarageView, front, garage_buttons, garage_note, to_garage, view_garage,
}

pub fn view_overclock_bay(g: GarageView) -> Screen(Msg) {
  let exit = "Leave without overclocking"
  let odds = int.to_string(upgrade.overclock_percent) <> "%"
  case g.tab {
    FrontTab ->
      front(
        g,
        [
          text(
            "",
            "A test bay that pushes parts past their limits. Overclock one "
              <> "component: "
              <> odds
              <> " of the time every card on it gets better; otherwise every "
              <> "card is Damaged (a workshop can fix that later).",
          ),
          text(
            "dim",
            "Free, once, and optional. Pick a component in a robot's tab, "
              <> "then press Overclock under it.",
          ),
        ],
        "A gamble: " <> odds <> " better, else Damaged.",
        to_garage(g, "Choose a component"),
        exit,
      )
    _ ->
      screen(
        [
          text(
            "",
            "OVERCLOCK BAY · pick a component, then press Overclock under it ("
              <> odds
              <> " better, else Damaged).",
          ),
          view_garage(g),
        ],
        garage_note(g),
        garage_buttons(g),
        [#(exit, Leave)],
      )
  }
}
