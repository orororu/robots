//// A crash site: its front tab tells what the wreck held (already in the
//// spares); the garage's tabs fit it.

import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import robots/meta/blueprint
import robots/run/map
import robots_client/common/ui.{type Screen, screen, text}
import robots_client/common/wording.{part_line}
import robots_client/garage/model.{type Msg, FrontTab, Leave}
import robots_client/garage/view.{
  type GarageView, front, garage_buttons, garage_note, to_garage, view_garage,
}

pub fn view_crash_site(g: GarageView) -> Screen(Msg) {
  let node =
    option.to_result(g.run.at, Nil) |> result.try(map.node(g.run.map, _))
  case g.tab, node {
    FrontTab, Ok(map.Node(event: map.Archive, ..)) -> view_archive(g)
    FrontTab, _ -> {
      let found = case
        option.to_result(g.run.at, Nil) |> result.try(map.node(g.run.map, _))
      {
        Ok(map.Node(event: map.CrashSite(parts:, chassis:, money:), ..)) ->
          list.flatten([
            [text("ally", "  + " <> int.to_string(money) <> " scrap")],
            list.map(parts, fn(p) {
              text("ally", "  + " <> part_line(g.scale, p))
            }),
            case chassis {
              Some(c) -> [text("ally", "  + a " <> c.name <> " chassis")]
              None -> []
            },
          ])
        _ -> []
      }
      front(
        g,
        [
          text(
            "",
            "A wrecked robot lies off the road, no one around. You strip it "
              <> "for everything that still works:",
          ),
          ..list.append(found, [
            text(
              "dim",
              "It's all in your spares now: fit it on your robots in their "
                <> "tabs, or sell it at a shop.",
            ),
          ])
        ],
        "You salvaged the wreck.",
        to_garage(g, "Fit the parts"),
        "Leave",
      )
    }
    _, _ ->
      screen([view_garage(g)], garage_note(g), garage_buttons(g), [
        #("Leave", Leave),
      ])
  }
}

/// An archive: the blueprint it held, already found.
fn view_archive(g: GarageView) -> Screen(Msg) {
  let found = case list.last(g.run.found) {
    Ok(b) -> [text("ally", "  + blueprint: " <> blueprint.describe(b))]
    Error(Nil) -> []
  }
  front(
    g,
    [
      text(
        "",
        "An abandoned design office, its terminals still humming. One "
          <> "archive still opens:",
      ),
      ..list.append(found, [
        text(
          "dim",
          "It goes home with you, even if the run is lost: research it in "
            <> "the hangar to build it.",
        ),
      ])
    ],
    "You copied a blueprint.",
    to_garage(g, "To the garage"),
    "Leave",
  )
}
