//// The end of a run and what it pays out.

import gleam/int
import gleam/list
import gleam/string
import lustre/element.{type Element}
import lustre/element/html
import robots/meta/blueprint
import robots/meta/profile.{type Profile}
import robots/rules/scale.{type Scale}
import robots/run/state.{type Run}
import robots_client/common/kinds.{robot_summaries}
import robots_client/common/ui.{button_class, text}
import robots_client/map/model.{type Journal, type Msg, ToHangar}

pub fn view_over(run: Run, j: Journal, p: Profile, s: Scale) -> Element(Msg) {
  let robots = case run.robots {
    [] -> [text("dim", "No robots made it to the end.")]
    bots -> [text("", "YOUR ROBOTS"), ..robot_summaries(s, bots)]
  }
  html.div(
    [],
    list.append(
      [
        text("news", j.news),
        text(
          "foe",
          "THE RUN IS OVER. You reached level "
            <> int.to_string(run.level)
            <> ".",
        ),
        view_earnings(p, run),
        button_class(">>> To the hangar", "banner", ToHangar),
      ],
      robots,
    ),
  )
}

/// What the run that just ended pays out.
pub fn view_earnings(p: Profile, run: Run) -> Element(msg) {
  let e = profile.earnings(p, run)
  let lines =
    list.flatten([
      [
        "DATA · +"
        <> int.to_string(e.data)
        <> " (battles won, levels reached and scrap left)",
      ],
      case e.bonus {
        0 -> []
        b -> [
          "  +" <> int.to_string(b) <> " for beating a boss for the first time",
        ]
      },
      case e.found {
        [] -> []
        found -> [
          "BLUEPRINTS FOUND · "
          <> string.join(list.map(found, blueprint.describe), ", ")
          <> " · research them in the hangar",
        ]
      },
    ])
  text("ally", string.join(lines, "\n"))
}
