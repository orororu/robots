//// The battle has two boards, wide and narrow. Both are checked against
//// the same list, built from the battle itself: what a player needs to
//// see. A board that drops something fails here.

import fixtures
import gleam/int
import gleam/list
import gleam/option.{Some}
import gleam/string
import lustre/element
import robots/rules/scale
import robots_client/battle/model.{type Battle, Battle, Fall}
import robots_client/battle/scene.{type Fighter, type Meter}
import robots_client/battle/view
import robots_client/common/layout.{type Layout, Narrow, Wide}

/// Things a board may leave out on purpose, and why. Anything else
/// missing is a bug.
fn leaves_out(layout: Layout) -> List(String) {
  case layout {
    Wide -> []
    // No room on a phone: the parts are shown by their cards.
    Narrow -> ["parts"]
  }
}

/// One thing a board must show: what it is, and the HTML that shows it
/// (any one of several ways).
type Need {
  Need(what: String, html: List(String))
}

/// Text that must appear, as it does in the HTML.
fn shown(what: String, text: String) -> Need {
  Need(what, [escape(text)])
}

/// What a fighter's panel must show: name, chassis, HP, energy, deck,
/// discard, who's waiting, parts, and every card on its table with its key
/// on the card ("[1] ATTACK" on a full card, "1" on a small one).
fn fighter_needs(f: Fighter) -> List(Need) {
  list.flatten([
    [
      shown("name", f.name),
      shown("chassis", f.chassis),
      shown("HP", meter(f.hp)),
      shown("energy", meter(f.energy)),
      shown("deck", "deck " <> int.to_string(f.deck)),
      shown("discard", "discard " <> int.to_string(f.discard)),
    ],
    case f.next {
      [] -> []
      waiting -> [shown("next", "next: " <> string.join(waiting, ", "))]
    },
    list.map(f.parts, shown("parts", _)),
    list.flat_map(f.cards, fn(slot) {
      [
        shown("card", slot.card.name),
        Need("card key " <> slot.label, [
          "cardrole\">[" <> slot.label <> "] ",
          "cardrole\">" <> slot.label <> "<",
        ]),
      ]
    }),
  ])
}

fn meter(m: Meter) -> String {
  int.to_string(m.shown) <> "/" <> int.to_string(m.shown_max)
}

/// Everything `layout`'s board misses, as "what: text".
fn missing(b: Battle, layout: Layout, now: Int) -> List(String) {
  let s = scale.default()
  let scene = scene.of(b.game, s, now)
  let page = element.to_string(view.view_battle(b, s, now, layout))
  let needs =
    list.flatten([
      fighter_needs(scene.foe),
      fighter_needs(scene.you),
      case scene.log {
        [newest, ..] -> [shown("newest log line", string.trim(newest))]
        [] -> []
      },
    ])
  needs
  |> list.filter(fn(need) { !list.contains(leaves_out(layout), need.what) })
  |> list.filter(fn(need) {
    !list.any(need.html, fn(html) { string.contains(page, html) })
  })
  |> list.map(fn(need) { need.what <> ": " <> string.join(need.html, " or ") })
}

/// Text as it appears in the HTML (Lustre escapes it with houdini).
fn escape(text: String) -> String {
  text
  |> string.replace("&", "&amp;")
  |> string.replace("<", "&lt;")
  |> string.replace(">", "&gt;")
  |> string.replace("\"", "&quot;")
  |> string.replace("'", "&#39;")
}

fn on_both(check: fn(Layout) -> Nil) -> Nil {
  list.each(fixtures.layouts, check)
}

pub fn both_boards_show_the_battle_test() {
  let b = fixtures.battle(fixtures.with_wreck(fixtures.at_battle()))
  use layout <- on_both
  assert missing(b, layout, 100) == []
}

pub fn both_boards_show_a_fall_test() {
  let b = fixtures.battle(fixtures.with_wreck(fixtures.at_battle()))
  let b = Battle(..b, fallen: Some(Fall("Wreck", "Tinker", 5000)))
  let page = fn(layout, now) {
    element.to_string(view.view_battle(b, scale.default(), now, layout))
  }
  use layout <- on_both
  assert string.contains(page(layout, 4000), "WRECK IS DESTROYED")
  assert string.contains(page(layout, 4000), "Tinker goes in")
  assert !string.contains(page(layout, 6000), "WRECK IS DESTROYED")
}
