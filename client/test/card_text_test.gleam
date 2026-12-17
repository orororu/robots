//// What a card says it does, for cards whose effect isn't a plain number.

import gleam/option.{None}
import gleam/string
import lustre/element
import robots/content/cards
import robots/rules/card.{type Card}
import robots/rules/scale
import robots_client/common/card_view

fn page(c: Card) -> String {
  element.to_string(card_view.view(
    scale.default(),
    c,
    current: c.value,
    key: None,
    dim: False,
    on_click: None,
    table: None,
  ))
}

pub fn en_garde_says_what_it_readies_test() {
  let page = page(cards.en_garde())
  // The value line holds only the number: the condition is in the details.
  assert string.contains(page, "<div class=\"cardvalue\">4</div>")
  assert string.contains(page, "4 per foe melee attack")
  assert string.contains(page, "readies a riposte, played once")
}

pub fn scan_says_when_it_strikes_test() {
  let page = page(cards.scan())
  assert string.contains(page, "<div class=\"cardvalue\">16</div>")
  assert string.contains(page, "16 if no foe shield card up")
  assert string.contains(
    page,
    "raises all own attacks; else one own attack by 7",
  )
}

pub fn berserk_says_its_value_counts_attacks_test() {
  let page = page(cards.berserk())
  assert string.contains(page, "<div class=\"cardvalue\">4</div>")
  assert string.contains(page, "4 × own attacks")
}

pub fn capacitor_says_it_gives_energy_test() {
  let page = page(cards.capacitor())
  assert string.contains(page, "⚡4")
  assert string.contains(page, "⚡4 × own capacitors")
}

pub fn a_core_lance_says_it_costs_hp_test() {
  assert card_view.synergy_text(scale.default(), cards.core_lance())
    == ["also costs 9 HP"]
}
