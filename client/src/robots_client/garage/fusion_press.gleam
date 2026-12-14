//// The Fusion press: two copies of a part pressed into one, Overclocked,
//// keeping the better attribute of each card. One press, then on.

import gleam/list
import lustre/attribute
import lustre/element/html
import robots/construction/part
import robots/run/state.{type Run, type Target, Installed, Spare}
import robots_client/common/ui.{type Screen, act, screen, text}
import robots_client/garage/model.{type Msg, FrontTab, Fuse, Leave}
import robots_client/garage/view.{
  type GarageView, done_lines, front, garage_buttons, garage_note, is_done,
  to_garage, view_garage,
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
  let exit = case is_done(g) {
    True -> "Leave"
    False -> "Leave without pressing"
  }
  case g.tab, is_done(g) {
    FrontTab, True ->
      front(g, done_lines(g), "Pressed.", to_garage(g, "To the garage"), exit)
    FrontTab, False ->
      front(
        g,
        [
          text(
            "",
            "A hydraulic press that fuses two copies of a part into one: "
              <> "Overclocked (+15% value), each card keeping the better "
              <> "attribute of the two. The spare copy is used up.",
          ),
          text("dim", "Free, once, and optional. What you can press:"),
          html.div([attribute.class("rowbuttons presses")], presses),
        ],
        case state.fusions(g.run) {
          [] -> "Nothing to press."
          _ -> "Press two copies into one, once."
        },
        [],
        exit,
      )
    _, done ->
      screen(
        [
          text("", case done {
            True -> "FUSION PRESS · the press is done."
            False -> "FUSION PRESS · the presses are on the Fusion press tab."
          }),
          view_garage(g),
        ],
        garage_note(g),
        garage_buttons(g),
        [#(exit, Leave)],
      )
  }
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
