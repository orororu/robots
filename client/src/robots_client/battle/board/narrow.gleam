//// The battle board on a narrow (phone) screen, all on one screen without
//// scrolling: the foe and its cards at the top, the last few lines of the
//// log, then you and your cards at the bottom, near the thumbs. Robots are
//// two short lines with bars; cards are small, four to a row.

import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import robots/rules/scale.{type Scale}
import robots_client/battle/board/marks.{aimed}
import robots_client/battle/scene.{type Fighter, type Meter, type Scene}
import robots_client/common/card_view

/// Log lines shown: the newest ones.
const log_lines = 3

pub fn view(scene: Scene, s: Scale, on_play: fn(Int) -> msg) -> Element(msg) {
  html.div([attribute.class("board narrow")], [
    fighter("ENEMY", "foe", scene.foe),
    cards(scene.foe, s, None),
    html.div(
      [attribute.class("minilog")],
      list.take(scene.log, log_lines)
        |> list.map(fn(line) {
          html.div([], [element.text(string.trim_start(line))])
        }),
    ),
    fighter("YOU", "ally", scene.you),
    cards(scene.you, s, Some(on_play)),
  ])
}

/// "ENEMY Broken grinder · Brute · deck 5 · discard 2", "next: ..." if
/// robots are waiting, and the HP and energy bars side by side.
fn fighter(label: String, class: String, f: Fighter) -> Element(msg) {
  let next = case f.next {
    [] -> []
    waiting -> [
      html.div([attribute.class("fighterinfo")], [
        element.text("next: " <> string.join(waiting, ", ")),
      ]),
    ]
  }
  html.div([attribute.class("fighter " <> class)], [
    html.div([attribute.class("fightername")], [
      html.b([], [element.text(label <> " " <> f.name)]),
      html.span([attribute.class("fighterinfo")], [
        element.text(
          " · "
          <> f.chassis
          <> " · deck "
          <> int.to_string(f.deck)
          <> " · discard "
          <> int.to_string(f.discard),
        ),
      ]),
    ]),
    ..list.append(next, [
      html.div([attribute.class("meters")], [
        meter("HP", "hp", f.hp),
        meter("⚡", "energy", f.energy),
      ]),
    ])
  ])
}

fn meter(label: String, class: String, m: Meter) -> Element(msg) {
  let percent = case m.max >. 0.0 {
    True -> float.truncate(m.value /. m.max *. 100.0) |> int.clamp(0, 100)
    False -> 0
  }
  html.div([attribute.class("meter " <> class)], [
    html.div(
      [
        attribute.class("meterfill"),
        attribute.style("width", int.to_string(percent) <> "%"),
      ],
      [],
    ),
    html.span([attribute.class("meterlabel")], [
      element.text(
        label
        <> " "
        <> int.to_string(m.shown)
        <> "/"
        <> int.to_string(m.shown_max),
      ),
    ]),
  ])
}

/// A fighter's cards; `on_play` makes them playable (dimmed until affordable).
fn cards(
  f: Fighter,
  s: Scale,
  on_play: Option(fn(Int) -> msg),
) -> Element(msg) {
  html.div(
    [attribute.class("minicards")],
    list.index_map(f.cards, fn(slot, index) {
      card_view.mini(
        s,
        slot.card,
        current: slot.current,
        key: slot.label,
        dim: on_play != None && !slot.affordable,
        on_click: option.map(on_play, fn(play) { play(index) }),
        table: slot.table,
      )
      |> aimed(slot.aims, "noted mini")
    }),
  )
}
