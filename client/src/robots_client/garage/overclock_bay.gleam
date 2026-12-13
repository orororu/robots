//// The Overclock bay: gamble one component, in the garage.

import gleam/int
import robots/run/upgrade
import robots_client/common/ui.{type Screen, screen, text}
import robots_client/garage/model.{type Msg, Leave}
import robots_client/garage/view.{
  type GarageView, garage_buttons, garage_note, view_garage,
}

pub fn view_overclock_bay(g: GarageView) -> Screen(Msg) {
  screen(
    [
      text(
        "",
        "OVERCLOCK BAY · pick a component and overclock it with the button "
          <> "under it: "
          <> int.to_string(upgrade.overclock_percent)
          <> "% of the time every card gets better, else every card is "
          <> "Damaged (a workshop can fix that later). Free, once.",
      ),
      view_garage(g),
    ],
    garage_note(g),
    garage_buttons(g),
    [#("Leave without overclocking", Leave)],
  )
}
