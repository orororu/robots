//// The workshop: upgrade one component for free, in the garage. Its front
//// tab says so.

import robots_client/common/ui.{type Screen, screen, text}
import robots_client/garage/model.{type Msg, FrontTab, Leave}
import robots_client/garage/view.{
  type GarageView, done_lines, front, garage_buttons, garage_note, is_done,
  to_garage, view_garage,
}

pub fn view_workshop(g: GarageView) -> Screen(Msg) {
  let exit = case is_done(g) {
    True -> "Leave"
    False -> "Leave without upgrading"
  }
  case g.tab, is_done(g) {
    FrontTab, True ->
      front(g, done_lines(g), "Upgraded.", to_garage(g, "To the garage"), exit)
    FrontTab, False ->
      front(
        g,
        [
          text(
            "",
            "A mechanic's bench with good tools, free to use. Upgrade one "
              <> "component: one of its cards gets a good attribute, or a good "
              <> "one goes up a tier.",
          ),
          text(
            "dim",
            "Free, once. Pick a component in a robot's tab, then press "
              <> "Upgrade under it. Spares count too.",
          ),
        ],
        "One free upgrade.",
        to_garage(g, "Choose a component"),
        exit,
      )
    _, done ->
      screen(
        [
          text("", case done {
            True -> "WORKSHOP · the upgrade is done."
            False -> "WORKSHOP · pick a component, then press Upgrade under it."
          }),
          view_garage(g),
        ],
        garage_note(g),
        garage_buttons(g),
        [#(exit, Leave)],
      )
  }
}
