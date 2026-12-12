//// A crash site: what the wreck held (already in the spares), then the
//// garage's tabs to fit it.

import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import lustre/element.{type Element}
import lustre/element/html
import robots/run/map
import robots_client/common/ui.{button_class, text}
import robots_client/common/wording.{part_line}
import robots_client/garage/model.{type Msg, Leave}
import robots_client/garage/view.{type GarageView, view_garage}

pub fn view_crash_site(g: GarageView) -> Element(Msg) {
  let found = case
    option.to_result(g.run.at, Nil) |> result.try(map.node(g.run.map, _))
  {
    Ok(map.Node(event: map.CrashSite(parts:, chassis:, money:), ..)) -> [
      text(
        "",
        "CRASH SITE · a wreck, no one around. You salvage +"
          <> int.to_string(money)
          <> " scrap and:",
      ),
      ..list.flatten([
        list.map(parts, fn(p) { text("ally", "  + " <> part_line(g.scale, p)) }),
        case chassis {
          Some(c) -> [text("ally", "  + a " <> c.name <> " chassis")]
          None -> []
        },
        [text("dim", "It's all in your spares: fit it in the garage below.")],
      ])
    ]
    _ -> [text("", "CRASH SITE")]
  }
  html.div([], [
    html.div([], found),
    button_class(">>> Leave", "banner", Leave),
    view_garage(g),
  ])
}
