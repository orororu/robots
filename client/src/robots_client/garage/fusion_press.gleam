//// The Fusion press: two copies of a part pressed into one, Overclocked,
//// keeping the better attribute of each card. One press, then on.

import gleam/list
import lustre/attribute
import lustre/element/html
import robots/construction/part
import robots/run/state.{type Run, type Target, Installed, Spare}
import robots_client/common/ui.{type Screen, act, screen, text}
import robots_client/garage/model.{type Msg, Fuse, Leave}
import robots_client/garage/view.{
  type GarageView, garage_buttons, garage_note, view_garage,
}

pub fn view_fusion_press(g: GarageView) -> Screen(Msg) {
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
          "Press the spare "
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
      |> list.map(fn(pair) { act(pair.0, Fuse(pair.1)) })
  }
  screen(
    [
      text(
        "",
        "FUSION PRESS · two copies of a part become one: Overclocked (+15% "
          <> "value), each card keeping the better attribute of the two. The "
          <> "spare is used up. Free, once.",
      ),
      html.div([attribute.class("rowbuttons presses")], presses),
      view_garage(g),
    ],
    garage_note(g),
    garage_buttons(g),
    [#("Leave without pressing", Leave)],
  )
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
