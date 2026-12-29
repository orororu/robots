import gleam/list
import gleam/option.{Some}
import robots/construction/builder.{
  DeadCard, NoBattery, NoWeapon, Overweight, TooManyWeapons, Unaffordable,
  WeaponTooHeavy,
}
import robots/construction/part
import robots/construction/robot
import robots/content/components
import robots/content/starters
import robots/rules/amount
import robots/rules/card.{Attack, Card, Defence, One, Opponent, OpponentHp}

// STARTERS --------------------------------------------------------------------

pub fn starters_use_different_chassis_test() {
  assert starters.tinker().chassis == "Frame"
  assert starters.scrapper().chassis == "Brute"
}

/// A chassis with no cards of its own, for deck-size tests.
fn bare() -> builder.Chassis {
  builder.Chassis(..components.frame(), name: "Bare", cards: [])
}

/// The chassis plus 16 filler cards, so tests of other rules aren't tripped
/// by the minimum deck size. Fillers are defences: never dead, never buffed.
fn padded(chassis: builder.Chassis) -> builder.Chassis {
  let filler =
    Card("Filler", [Defence], 5, 4, Opponent(One([Attack])), traits: [])
  builder.Chassis(
    ..chassis,
    cards: list.append(chassis.cards, list.repeat(filler, 16)),
  )
}

pub fn chassis_cards_join_every_deck_test() {
  let assert Ok(bot) =
    builder.build("B", components.scout(), [
      components.machine_gun(),
      components.machine_gun(),
      components.machine_gun(),
      components.cell(),
    ])
  let names = list.map(robot.deck(bot), fn(c) { c.name })
  assert list.take(names, 5) == ["Jump", "Jump", "Dodge", "Dodge", "Burst"]
  // 4 chassis cards and 5 per Machine gun.
  assert list.length(names) == 19
}

pub fn armor_adds_block_cards_test() {
  let assert Ok(bot) =
    builder.build("B", padded(bare()), [
      components.laser(),
      components.cell(),
      components.plating(),
      components.heavy_plating(),
    ])
  let blocks = list.count(robot.deck(bot), fn(c) { c.name == "Block" })
  assert blocks == 3
}

pub fn starters_have_no_warnings_test() {
  assert builder.warnings(starters.tinker()) == []
  assert builder.warnings(starters.scrapper()) == []
}

pub fn every_chassis_has_a_legal_signature_build_test() {
  let assert Ok(_) =
    builder.build("Tank", components.tank(), [
      components.cannon(),
      components.cell(),
      components.kinetic_shield(),
      components.deflector(),
      components.buckler(),
      components.heavy_plating(),
    ])
  let assert Ok(_) =
    builder.build("Scout", components.scout(), [
      components.machine_gun(),
      components.machine_gun(),
      components.machine_gun(),
      components.cell(),
    ])
  let assert Ok(_) =
    builder.build("Brute", components.brute(), [
      components.saw_arm(),
      components.fist(),
      components.hydraulics(),
      components.deflector(),
      components.battery(),
    ])
}

// STATS -----------------------------------------------------------------------

pub fn armor_adds_hp_and_the_battery_its_energy_test() {
  let assert Ok(bot) =
    builder.build("B", padded(components.frame()), [
      components.laser(),
      components.fist(),
      components.battery(),
      components.plating(),
    ])
  assert bot.max_hp == 30 + 20
  assert bot.hp == bot.max_hp
  assert bot.energy_cap == 25
}

// ERRORS ----------------------------------------------------------------------

pub fn modules_and_batteries_need_sockets_test() {
  // A Frame has 3 module sockets for shields and utilities, and one
  // battery socket. Armor takes none.
  let assert Ok(_) =
    builder.build("B", padded(components.frame()), [
      components.machine_gun(),
      components.deflector(),
      components.deflector(),
      components.buckler(),
      components.cell(),
      components.plating(),
    ])
  let assert Error(errors) =
    builder.build("B", padded(components.frame()), [
      components.machine_gun(),
      components.deflector(),
      components.deflector(),
      components.deflector(),
      components.buckler(),
      components.cell(),
      components.cell(),
    ])
  assert errors
    == [
      builder.TooManyModules(count: 4, sockets: 3),
      builder.TooManyBatteries(2),
    ]
}

pub fn fit_drops_parts_beyond_the_sockets_test() {
  let #(kept, dropped) =
    builder.fit(components.frame(), [
      components.machine_gun(),
      components.cell(),
      components.cell(),
      components.deflector(),
      components.deflector(),
      components.deflector(),
      components.deflector(),
    ])
  assert list.length(kept) == 5
  assert list.map(dropped, fn(p) { p.name }) == ["Cell", "Deflector"]
}

pub fn overweight_is_rejected_test() {
  // Frame carries 12: 3 + 1 + 2 + 4 + 4 = 14.
  assert builder.build("B", padded(components.frame()), [
      components.laser(),
      components.fist(),
      components.battery(),
      components.heavy_plating(),
      components.heavy_plating(),
    ])
    == Error([Overweight(total: 14.0, capacity: 12.0)])
}

pub fn light_parts_make_room_test() {
  // The same build fits when the Heavy platings are Light (4 → 3 each).
  let light_plating = components.heavy_plating() |> part.with(part.light())
  let assert Ok(bot) =
    builder.build("B", padded(components.frame()), [
      components.laser(),
      components.fist(),
      components.battery(),
      light_plating,
      light_plating,
    ])
  // Light changes weight only, not HP.
  assert bot.max_hp == 30 + 80
}

pub fn too_many_weapons_is_rejected_test() {
  assert builder.build("B", padded(components.frame()), [
      components.fist(),
      components.fist(),
      components.fist(),
      components.battery(),
    ])
    == Error([TooManyWeapons(count: 3, mounts: 2)])
}

pub fn weapon_too_heavy_for_any_mount_is_rejected_test() {
  assert builder.build("B", padded(components.frame()), [
      components.cannon(),
      components.fist(),
      components.battery(),
    ])
    == Error([WeaponTooHeavy(weapon: "Cannon", weight: 6.0, mount_limit: 4.0)])
}

pub fn weapons_are_matched_to_mounts_by_size_test() {
  // Brute has mounts 4 and 2: a Saw arm (3) and a Fist (1) fit, two Saw
  // arms don't, because the second would need the small mount.
  let assert Ok(_) =
    builder.build("B", padded(components.brute()), [
      components.fist(),
      components.saw_arm(),
      components.battery(),
    ])
  assert builder.build("B", padded(components.brute()), [
      components.saw_arm(),
      components.saw_arm(),
      components.battery(),
    ])
    == Error([WeaponTooHeavy(weapon: "Saw arm", weight: 3.0, mount_limit: 2.0)])
}

pub fn a_battery_is_required_test() {
  assert builder.build("B", padded(components.frame()), [
      components.laser(),
      components.fist(),
    ])
    == Error([NoBattery])
}

/// A weapon with a single card, for deck-size tests.
fn one_shot(weight: Float) -> part.Component {
  let shot = Card("Shot", [Attack], 10, 10, OpponentHp, traits: [])
  part.new("One-shot", part.Weapon, weight, [shot])
}

pub fn a_small_deck_plays_with_a_warning_test() {
  let parts = [components.battery(), components.plating(), one_shot(1.0)]
  let assert Ok(bot) = builder.build("B", bare(), parts)
  // 2 cards (Block, Shot): it plays as it is, with a warning.
  assert builder.deck_size(bare(), parts) == 2
  assert robot.deck(bot) |> list.length == 2
  assert list.contains(builder.warnings(bot), builder.SmallDeck(2, 16))
  // A full deck gets none.
  assert builder.warnings(starters.tinker()) == []
}

pub fn all_problems_are_reported_together_test() {
  let assert Error(errors) =
    builder.build("B", builder.Chassis(..components.scout(), cards: []), [
      one_shot(6.0),
    ])
  assert list.length(errors) == 2
  assert list.contains(errors, NoBattery)
  assert list.contains(
    errors,
    WeaponTooHeavy(weapon: "One-shot", weight: 6.0, mount_limit: 2.0),
  )
}

// MODIFIERS -------------------------------------------------------------------

pub fn overclocked_parts_are_stronger_test() {
  let hot = components.laser() |> part.with(part.overclocked())
  let values = list.map(part.cards(hot), fn(c) { c.value })
  assert values
    == list.map(components.laser().cards, fn(c) { amount.times(c.value, 1.15) })
  // Costs and weight don't change.
  assert list.map(part.cards(hot), fn(c) { c.cost })
    == list.map(components.laser().cards, fn(c) { c.cost })
  assert part.weight(hot) == 3.0
  // Overclocked armor gives more HP.
  assert part.hp(components.plating() |> part.with(part.overclocked()))
    == amount.times(20, 1.15)
}

pub fn modifiers_stack_and_name_the_part_test() {
  let loot =
    components.laser()
    |> part.with(part.light())
    |> part.with(part.overclocked())
  assert part.display_name(loot) == "Light overclocked laser"
  assert part.weight(loot) == 2.25
}

// WARNINGS --------------------------------------------------------------------

pub fn buff_without_matching_own_cards_is_dead_test() {
  // Lock on raises [attack, range] cards; a Saw arm is melee only.
  let assert Ok(bot) =
    builder.build("B", padded(components.frame()), [
      components.saw_arm(),
      components.targeting_computer(),
      components.battery(),
    ])
  assert builder.warnings(bot)
    == [
      DeadCard(card: "Quick lock"),
      DeadCard(card: "Lock on"),
      DeadCard(card: "Full lock"),
    ]
}

pub fn card_costing_more_than_the_batteries_hold_is_flagged_test() {
  let nuke = Card("Nuke", [Attack], 40, 40, OpponentHp, traits: [])
  let bot =
    robot.new("B", chassis: "Test", max_hp: 50, energy_cap: 30, components: [
      part.new("Launcher", part.Weapon, 1.0, [nuke, nuke]),
    ])
  let assert [Unaffordable(card: "Nuke", cost: 40, cap: 30), ..] =
    builder.warnings(bot)
}

pub fn a_weapon_is_required_test() {
  // The Frame's own Kick isn't enough.
  assert builder.build("B", padded(components.frame()), [
      components.kinetic_shield(),
      components.deflector(),
      components.battery(),
    ])
    == Error([NoWeapon])
}

pub fn mounts_show_which_weapon_sits_where_test() {
  let assert [#(4.0, Some(saw)), #(2.0, Some(fist))] =
    builder.mounts(components.brute(), [
      components.fist(),
      components.plating(),
      components.saw_arm(),
    ])
  assert saw.name == "Saw arm"
  assert fist.name == "Fist"
  assert builder.mounts(components.frame(), [components.laser()])
    |> list.map(fn(m) { m.1 |> option.is_some })
    == [True, False]
}

pub fn fit_keeps_what_fits_a_chassis_test() {
  // The Scout's mounts take up to 2: the Laser doesn't fit, the rest does.
  let #(kept, dropped) =
    builder.fit(components.scout(), [
      components.laser(),
      components.cell(),
      components.plating(),
    ])
  assert kept == [components.cell(), components.plating()]
  assert dropped == [components.laser()]
}

pub fn a_carrier_only_mounts_drone_bays_test() {
  let carrier = components.carrier()
  let battery = components.battery()
  let assert Ok(_) =
    builder.build("Carrier", carrier, [components.drone_bay(), battery])
  let assert Error(errors) =
    builder.build("Carrier", carrier, [components.laser(), battery])
  assert list.contains(errors, builder.NotADroneBay("Laser"))
}

pub fn only_a_juggernaut_holds_a_wrecking_ball_test() {
  let parts = [components.wrecking_ball(), components.big_battery()]
  let assert Ok(_) = builder.build("Juggernaut", components.juggernaut(), parts)
  let assert Error(_) = builder.build("Tank", components.tank(), parts)
}
