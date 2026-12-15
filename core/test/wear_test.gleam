import gleam/list
import robots/construction/attribute
import robots/construction/builder
import robots/construction/part.{type Component, Component}
import robots/construction/wear
import robots/content/cards
import robots/content/components
import robots/content/starters

/// An armor plate with 2 HP and a Block card.
fn plate(name: String, worn: Int) -> Component {
  Component(..part.armor(name, 1.0, 20, [cards.block()]), wear: worn)
}

fn wear_of(parts: List(Component)) -> List(#(String, Int)) {
  list.map(parts, fn(p) { #(p.name, p.wear) })
}

pub fn plates_break_one_at_a_time_test() {
  // Three 2-HP plates and 5 damage: two break, the third is at 50%.
  let parts = [
    components.laser(),
    plate("A", 0),
    plate("B", 0),
    plate("C", 0),
  ]
  let #(chassis, parts) = wear.assign(components.frame(), parts, 50)
  assert wear_of(parts) == [#("Laser", 0), #("A", 20), #("B", 20), #("C", 10)]
  assert list.map(parts, wear.is_broken) == [False, True, True, False]
  assert chassis.wear == 0
}

pub fn the_most_worn_plate_goes_first_test() {
  let parts = [plate("Fresh", 0), plate("Worn", 15)]
  let #(_, parts) = wear.assign(components.frame(), parts, 10)
  // Worn (0.5 left) breaks; the remaining 0.5 goes on Fresh.
  assert wear_of(parts) == [#("Fresh", 5), #("Worn", 20)]
}

pub fn damage_beyond_the_armor_hits_the_chassis_test() {
  let #(chassis, parts) = wear.assign(components.frame(), [plate("A", 0)], 50)
  assert wear_of(parts) == [#("A", 20)]
  assert chassis.wear == 30
}

pub fn a_broken_plate_keeps_its_cards_but_broken_test() {
  let #(_, parts) = wear.assign(components.frame(), [components.plating()], 30)
  let assert [broken] = parts
  assert part.remaining_hp(broken) == 0
  assert part.display_name(broken) == "Broken plating"
  let assert [block] = part.cards(broken)
  assert block.name == "Broken Block"
  // A broken plate takes no more damage: it all goes to the chassis.
  let #(chassis, _) = wear.assign(components.frame(), parts, 10)
  assert chassis.wear == 10
}

pub fn a_worn_robot_keeps_its_deck_size_test() {
  let frame = components.frame()
  let parts = [
    components.laser(),
    components.buckler(),
    components.big_plasma_cell(),
    components.plating(),
  ]
  let #(frame, parts) = wear.assign(frame, parts, 27)
  // The plating broke, but its Block stays: still a legal 16-card deck.
  let assert Ok(bot) = builder.build("Tinker", frame, parts)
  // 20 went on the plating, 7 on the Frame (30 HP): 23 left.
  assert bot.hp == 23
}

pub fn chassis_wear_never_exceeds_its_hp_test() {
  let #(chassis, _) = wear.assign(components.frame(), [], 1000)
  assert chassis.wear == components.frame().hp
  assert builder.chassis_hp(chassis) == 0
}

pub fn a_robot_starts_with_what_its_worn_parts_have_left_test() {
  let fresh = starters.tinker()
  let worn_frame = builder.Chassis(..components.frame(), wear: 20)
  let worn_plating = Component(..components.plating(), wear: 10)
  let assert Ok(worn) =
    builder.build("Tinker", worn_frame, [
      components.laser(),
      components.buckler(),
      components.big_plasma_cell(),
      worn_plating,
      components.plating(),
    ])
  // Max HP counts parts as new; current HP is 3.0 lower.
  assert worn.max_hp == fresh.max_hp
  assert worn.hp == fresh.hp - 30
}

pub fn good_armor_attributes_add_hp_test() {
  let plain = components.plating()
  let hardened = part.attach(plain, 0, attribute.tuned())
  let thick = part.attach(plain, 0, attribute.strong())
  assert part.hp(hardened) > part.hp(plain)
  assert part.hp(thick) > part.hp(hardened)
  // A bad attribute weakens the card, not the HP.
  assert part.hp(part.attach(plain, 0, attribute.damaged())) == part.hp(plain)
  // Hardened Plating: 25 HP for 20.
  assert part.hp(hardened) == 25
  assert part.hp(thick) == 30
  // Two cards share it: one Thick card on Heavy plating is +25%.
  let heavy = components.heavy_plating()
  let one = part.attach(heavy, 0, attribute.strong())
  assert part.hp(one) == 50
  // Broken, it loses the extra HP with the card: none left, repaired plain.
  let broken = wear.break(thick)
  assert wear.is_broken(broken)
  assert part.hp(wear.repair_part(broken)) == part.hp(plain)
}
