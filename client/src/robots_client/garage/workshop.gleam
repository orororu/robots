//// The workshop: upgrade one component for free, in the garage.

import robots_client/common/ui.{type Screen, screen, text}
import robots_client/garage/model.{type Msg, Leave}
import robots_client/garage/view.{
  type GarageView, garage_buttons, garage_note, view_garage,
}

pub fn view_workshop(g: GarageView) -> Screen(Msg) {
  screen(
    [
      text(
        "",
        "WORKSHOP · pick a component, then upgrade it with the button under "
          <> "it: one card gets a good attribute, or a good one goes up a "
          <> "tier. Free, once.",
      ),
      view_garage(g),
    ],
    garage_note(g),
    garage_buttons(g),
    [#("Leave without upgrading", Leave)],
  )
}
