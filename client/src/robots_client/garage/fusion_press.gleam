//// The Fusion press: two copies of a part pressed into one, Overclocked,
//// keeping the better attribute of each card. One press, then on.

import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import robots/construction/part
import robots/run/state.{type Run, type Target, Installed, Spare}
import robots_client/common/ui.{button_class, text}
import robots_client/garage/model.{type Msg, Fuse, Leave}
import robots_client/garage/view.{type GarageView, view_garage}

pub fn view_fusion_press(g: GarageView) -> Element(Msg) {
  let presses = case state.fusions(g.run) {
    [] -> [
      text(
        "dim",
        "  No two copies of the same part: nothing to press. Spares count, and "
          <> "so do installed parts.",
      ),
    ]
    fusions ->
      // Copies alike give the same press: each one is offered once.
      list.map(fusions, fn(f) {
        #(
          "→ Press the spare "
            <> name(g.run, Spare(f.melt))
            <> " into "
            <> where(g.run, f.keep),
          f,
        )
      })
      |> list.fold([], fn(kept, pair) {
        case list.key_find(kept, pair.0) {
          Ok(_) -> kept
          Error(Nil) -> [pair, ..kept]
        }
      })
      |> list.reverse
      |> list.map(fn(pair) { button_class(pair.0, "choice", Fuse(pair.1)) })
  }
  html.div([], [
    text(
      "",
      "FUSION PRESS · two copies of a part become one: Overclocked (+15% "
        <> "value), each card keeping the better attribute of the two. The "
        <> "spare is used up. Free, once.",
    ),
    html.div([attribute.class("table")], presses),
    button_class(">>> Leave without pressing", "banner", Leave),
    view_garage(g),
  ])
}

fn name(run: Run, target: Target) -> String {
  case state.target_part(run, target) {
    Ok(p) -> part.display_name(p)
    Error(_) -> "?"
  }
}

/// "Tinker's Laser", "the spare Laser".
fn where(run: Run, target: Target) -> String {
  case target {
    Installed(robot:, ..) ->
      case list.drop(run.robots, robot) {
        [bot, ..] -> bot.name <> "'s " <> name(run, target)
        [] -> name(run, target)
      }
    Spare(_) -> "the spare " <> name(run, target)
  }
}
