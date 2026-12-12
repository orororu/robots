//// The Overclock bay: gamble one component, in the garage.

import gleam/int
import lustre/element.{type Element}
import lustre/element/html
import robots/run/upgrade
import robots_client/common/ui.{button_class, text}
import robots_client/garage/model.{type Msg, Leave}
import robots_client/garage/view.{type GarageView, view_garage}

pub fn view_overclock_bay(g: GarageView) -> Element(Msg) {
  html.div([], [
    text(
      "",
      "OVERCLOCK BAY · select a component below and overclock it: "
        <> int.to_string(upgrade.overclock_percent)
        <> "% of the time every card gets better, else every card is "
        <> "Damaged (a workshop can fix that later). Free, once.",
    ),
    button_class(">>> Leave without overclocking", "banner", Leave),
    view_garage(g),
  ])
}
