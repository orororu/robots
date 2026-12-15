//// The battle board on a wide screen: text panels for both robots, their
//// full cards in rows, and the log.

import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import robots/rules/scale.{type Scale}
import robots_client/battle/board/marks.{aimed}
import robots_client/battle/scene.{type Fighter, type Scene}
import robots_client/common/card_view
import robots_client/common/wording.{bar}

pub fn view(scene: Scene, s: Scale, on_play: fn(Int) -> msg) -> Element(msg) {
  html.div([], [
    html.pre([attribute.class("foe")], [
      element.text(status_panel("ENEMY", scene.foe)),
    ]),
    cards(scene.foe, s, None),
    html.pre([attribute.class("dim")], [element.text(string.repeat("─", 64))]),
    html.pre([attribute.class("ally")], [
      element.text(status_panel("YOU", scene.you)),
    ]),
    cards(scene.you, s, Some(on_play)),
    html.pre([attribute.class("dim")], [element.text("[1-9] play a card")]),
    html.pre([attribute.class("dim")], [
      element.text(
        "LOG\n"
        <> scene.log
        |> list.map(fn(line) { "  " <> line })
        |> string.join("\n"),
      ),
    ]),
  ])
}

/// A fighter's cards; `on_play` makes them playable (dimmed until affordable).
fn cards(
  f: Fighter,
  s: Scale,
  on_play: option.Option(fn(Int) -> msg),
) -> Element(msg) {
  card_view.row(
    list.index_map(f.cards, fn(slot, index) {
      card_view.view(
        s,
        slot.card,
        current: slot.current,
        key: Some(slot.label),
        dim: on_play != None && !slot.affordable,
        on_click: option.map(on_play, fn(play) { play(index) }),
        table: Some(slot.table),
      )
      |> aimed(slot.aims, "noted")
    }),
  )
}

fn status_panel(label: String, f: Fighter) -> String {
  let next = case f.next {
    [] -> ""
    waiting -> "\n  next: " <> string.join(waiting, ", ")
  }
  [
    string.pad_end(label, 7, " ") <> f.name <> " (" <> f.chassis <> ")",
    "  HP      "
      <> bar(f.hp.shown, f.hp.shown_max, 20)
      <> " "
      <> int.to_string(f.hp.shown)
      <> "/"
      <> int.to_string(f.hp.shown_max),
    "  energy  "
      <> bar(f.energy.shown, f.energy.shown_max, 20)
      <> " "
      <> int.to_string(f.energy.shown)
      <> "/"
      <> int.to_string(f.energy.shown_max),
    "  deck "
      <> int.to_string(f.deck)
      <> " · discard "
      <> int.to_string(f.discard)
      <> " · parts: "
      <> string.join(f.parts, ", ")
      <> next,
  ]
  |> string.join("\n")
}
