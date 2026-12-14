//// The Overclock bay: gamble one component, in the garage. Its front tab
//// tells the odds.

import gleam/int
import robots/run/upgrade
import robots_client/common/ui.{type Screen, screen, text}
import robots_client/garage/model.{type Msg, FrontTab, Leave}
import robots_client/garage/view.{
  type GarageView, done_lines, front, garage_buttons, garage_note, is_done,
  to_garage, view_garage,
}

pub fn view_overclock_bay(g: GarageView) -> Screen(Msg) {
  let exit = case is_done(g) {
    True -> "Leave"
    False -> "Leave without overclocking"
  }
  let odds = int.to_string(upgrade.overclock_percent) <> "%"
  case g.tab, is_done(g) {
    FrontTab, True ->
      front(
        g,
        done_lines(g),
        "Overclocked.",
        to_garage(g, "To the garage"),
        exit,
      )
    FrontTab, False ->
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
    _, done ->
      screen(
        [
          text("", case done {
            True -> "OVERCLOCK BAY · the overclock is done."
            False ->
              "OVERCLOCK BAY · pick a component, then press Overclock under it ("
              <> odds
              <> " better, else Damaged)."
          }),
          view_garage(g),
        ],
        garage_note(g),
        garage_buttons(g),
        [#(exit, Leave)],
      )
  }
}
