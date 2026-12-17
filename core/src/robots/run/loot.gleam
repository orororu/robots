//// Loot charts: which parts can drop on each level, and how likely each is
//// (see docs/RUN.md). Weights are relative: a part with weight 10 drops twice
//// as often as one with weight 5. Plating stays common on every level: there
//// is no repair between nodes, so looted armor is how a robot heals.
////
//// Loot is worth picking up: never worse than a new part. Each card of a
//// drop may get one attribute (`attribute.gleam`), only neutral trade-offs
//// (Quick, Precise) and gains, likelier and better on later levels. (Bad
//// attributes are for worn-down enemies and broken plates.)
////
//// How many parts a battle drops is up to the run (`run/state`). Bosses
//// also drop a chassis: good chassis are special loot (or bought,
//// expensively).

import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import robots/construction/attribute.{type Attribute} as a
import robots/construction/builder.{type Chassis}
import robots/construction/part.{type Component}
import robots/content/components as c
import robots/rules/rng.{type Seed}

pub type Chart {
  Chart(
    level: Int,
    entries: List(#(Int, Component)),
    /// Percent chance that a drop is Light (lighter) and, separately, that
    /// it is Overclocked (stronger). A drop can be both.
    light_percent: Int,
    overclocked_percent: Int,
    /// Chassis the level's boss can drop, one picked at random.
    boss_chassis: List(Chassis),
    /// Cheap chassis a strong enemy sometimes drops
    /// (`strong_chassis_percent`), one picked at random.
    strong_chassis: List(Chassis),
    /// Percent chance that each card of a drop gets an attribute.
    attribute_percent: Int,
    /// Which attribute, when it does (relative weights).
    attributes: List(#(Int, Attribute)),
  )
}

pub fn charts() -> List(Chart) {
  [
    // The scrapyard: small, simple parts.
    Chart(
      level: 1,
      entries: [
        #(12, c.plating()),
        #(12, c.fist()),
        #(10, c.saw_arm()),
        #(10, c.machine_gun()),
        #(4, c.laser()),
        #(3, c.arc_welder()),
        #(4, c.needle_gun()),
        #(4, c.wolf_claws()),
        #(3, c.combat_servos()),
        #(3, c.duelist_blade()),
        #(10, c.buckler()),
        #(6, c.deflector()),
        #(6, c.kinetic_shield()),
        #(5, c.targeting_computer()),
        #(3, c.battle_computer()),
        #(3, c.rage_core()),
        #(3, c.capacitor_bank()),
        #(4, c.ballistic_computer()),
        #(6, c.hydraulics()),
        #(8, c.cell()),
        #(6, c.battery()),
        #(3, c.plasma_cell()),
        #(4, c.servo_pack()),
        #(4, c.shield_booster()),
        #(3, c.gyroscope()),
      ],
      light_percent: 10,
      overclocked_percent: 10,
      boss_chassis: [c.brute(), c.scout(), c.mosquito()],
      strong_chassis: [c.mosquito()],
      attribute_percent: 30,
      attributes: [
        #(4, a.worn()),
        #(3, a.sluggish()),
        #(6, a.quick()),
        #(6, a.precise()),
        #(10, a.tuned()),
        #(8, a.efficient()),
        #(5, a.strong()),
        #(3, a.rapid()),
        #(1, a.overcharged()),
      ],
    ),
    // Toxic waste: fire, fumes, acid and toxic barrels (missiles).
    Chart(
      level: 2,
      entries: [
        #(10, c.plating()),
        #(5, c.heavy_plating()),
        #(4, c.fist()),
        #(6, c.saw_arm()),
        #(5, c.machine_gun()),
        #(3, c.laser()),
        #(11, c.flamethrower()),
        #(9, c.napalm_tank()),
        #(9, c.acid_sprayer()),
        #(2, c.phase_cloak()),
        #(4, c.gatling_array()),
        #(3, c.scrap_launcher()),
        #(4, c.combat_servos()),
        #(4, c.duelist_blade()),
        #(1, c.pulse_sequencer()),
        #(1, c.mirror_plating()),
        #(3, c.mimic_arm()),
        #(7, c.missile_rack()),
        #(2, c.arc_welder()),
        #(3, c.needle_gun()),
        #(2, c.railgun()),
        #(5, c.buckler()),
        #(5, c.deflector()),
        #(6, c.kinetic_shield()),
        #(8, c.smoke_launcher()),
        #(4, c.point_defence()),
        #(4, c.targeting_computer()),
        #(3, c.battle_computer()),
        #(3, c.rage_core()),
        #(3, c.capacitor_bank()),
        #(4, c.ballistic_computer()),
        #(4, c.hydraulics()),
        #(4, c.shield_booster()),
        #(4, c.gyroscope()),
        #(6, c.battery()),
        #(4, c.big_battery()),
        #(4, c.plasma_cell()),
        #(3, c.big_plasma_cell()),
        #(3, c.unstable_reactor()),
        #(4, c.servo_pack()),
        #(3, c.big_servo_pack()),
      ],
      light_percent: 20,
      overclocked_percent: 20,
      boss_chassis: [c.scout(), c.tank(), c.carrier()],
      strong_chassis: [c.mosquito(), c.frame()],
      attribute_percent: 40,
      attributes: [
        #(2, a.worn()),
        #(2, a.sluggish()),
        #(5, a.quick()),
        #(6, a.precise()),
        #(8, a.tuned()),
        #(7, a.efficient()),
        #(8, a.strong()),
        #(6, a.rapid()),
        #(3, a.overcharged()),
        #(1, a.masterwork()),
      ],
    ),
    // The Drone factory: drones, flyers and point defence.
    Chart(
      level: 3,
      entries: [
        #(6, c.plating()),
        #(8, c.heavy_plating()),
        #(11, c.drone_bay()),
        #(10, c.hive_bay()),
        #(10, c.point_defence()),
        #(5, c.needle_gun()),
        #(5, c.arc_welder()),
        #(5, c.machine_gun()),
        #(4, c.gatling_array()),
        #(5, c.laser()),
        #(2, c.missile_rack()),
        #(2, c.railgun()),
        #(2, c.scrap_launcher()),
        #(3, c.pulse_sequencer()),
        #(4, c.deflector()),
        #(4, c.kinetic_shield()),
        #(3, c.buckler()),
        #(2, c.smoke_launcher()),
        #(2, c.phase_cloak()),
        #(2, c.mirror_plating()),
        #(6, c.gyroscope()),
        #(4, c.targeting_computer()),
        #(3, c.battle_computer()),
        #(3, c.rage_core()),
        #(3, c.capacitor_bank()),
        #(4, c.ballistic_computer()),
        #(4, c.shield_booster()),
        #(4, c.battery()),
        #(5, c.big_battery()),
        #(4, c.plasma_cell()),
        #(3, c.big_plasma_cell()),
      ],
      light_percent: 30,
      overclocked_percent: 30,
      boss_chassis: [c.carrier(), c.scout()],
      strong_chassis: [c.mosquito(), c.carrier()],
      attribute_percent: 45,
      attributes: [
        #(1, a.worn()),
        #(4, a.quick()),
        #(6, a.precise()),
        #(6, a.tuned()),
        #(6, a.efficient()),
        #(8, a.strong()),
        #(7, a.rapid()),
        #(4, a.overcharged()),
        #(2, a.masterwork()),
      ],
    ),
    // The Reactor: beams, arcs, plasma and reactors.
    Chart(
      level: 4,
      entries: [
        #(5, c.plating()),
        #(8, c.heavy_plating()),
        #(9, c.laser()),
        #(7, c.arc_welder()),
        #(6, c.pulse_sequencer()),
        #(5, c.railgun()),
        #(5, c.phase_cloak()),
        #(5, c.mirror_plating()),
        #(3, c.mimic_arm()),
        #(4, c.drone_bay()),
        #(2, c.needle_gun()),
        #(7, c.deflector()),
        #(3, c.kinetic_shield()),
        #(2, c.smoke_launcher()),
        #(3, c.point_defence()),
        #(5, c.shield_booster()),
        #(2, c.targeting_computer()),
        #(5, c.capacitor_bank()),
        #(6, c.plasma_cell()),
        #(6, c.big_plasma_cell()),
        #(6, c.unstable_reactor()),
        #(4, c.big_battery()),
        #(2, c.gyroscope()),
      ],
      light_percent: 30,
      overclocked_percent: 30,
      boss_chassis: [c.tank(), c.juggernaut()],
      strong_chassis: [c.frame(), c.brute(), c.carrier()],
      attribute_percent: 50,
      attributes: [
        #(4, a.quick()),
        #(6, a.precise()),
        #(5, a.tuned()),
        #(5, a.efficient()),
        #(9, a.strong()),
        #(8, a.rapid()),
        #(5, a.overcharged()),
        #(3, a.masterwork()),
      ],
    ),
    // The Arsenal: heavy military, cannons, missiles and drones.
    Chart(
      level: 5,
      entries: [
        #(5, c.plating()),
        #(10, c.heavy_plating()),
        #(3, c.saw_arm()),
        #(3, c.laser()),
        #(8, c.cannon()),
        #(8, c.missile_rack()),
        #(6, c.railgun()),
        #(6, c.gatling_array()),
        #(5, c.scrap_launcher()),
        #(4, c.wrecking_ball()),
        #(6, c.drone_bay()),
        #(4, c.hive_bay()),
        #(3, c.flamethrower()),
        #(3, c.napalm_tank()),
        #(3, c.buckler()),
        #(2, c.deflector()),
        #(6, c.kinetic_shield()),
        #(6, c.smoke_launcher()),
        #(6, c.point_defence()),
        #(5, c.targeting_computer()),
        #(4, c.ballistic_computer()),
        #(3, c.battle_computer()),
        #(3, c.battery()),
        #(6, c.big_battery()),
        #(4, c.big_servo_pack()),
      ],
      light_percent: 35,
      overclocked_percent: 35,
      boss_chassis: [c.tank(), c.juggernaut()],
      strong_chassis: [c.frame(), c.brute(), c.carrier()],
      attribute_percent: 55,
      attributes: [
        #(3, a.quick()),
        #(6, a.precise()),
        #(5, a.tuned()),
        #(5, a.efficient()),
        #(9, a.strong()),
        #(8, a.rapid()),
        #(6, a.overcharged()),
        #(4, a.masterwork()),
      ],
    ),
  ]
}

/// The chart for a level. Levels past the last chart use the last one.
pub fn chart(level: Int) -> Chart {
  let all = charts()
  let assert Ok(last) = list.last(all)
  case list.find(all, fn(ch) { ch.level == level }) {
    Ok(ch) -> ch
    Error(Nil) if level < 1 -> {
      let assert [first, ..] = all
      first
    }
    Error(Nil) -> last
  }
}

/// One random drop from the level's chart, with its modifiers.
pub fn roll(level: Int, seed: Seed) -> #(Component, Seed) {
  roll_from(chart(level), chart(level), seed)
}

/// A part a shop sells: one of the level's parts, a little better than
/// its drops. Modifiers and attributes come from the next level's chart,
/// and each is `shop_bonus_percent` likelier.
pub fn roll_shop(level: Int, seed: Seed) -> #(Component, Seed) {
  let better = chart(level + 1)
  let better =
    Chart(
      ..better,
      light_percent: int.min(100, better.light_percent + shop_bonus_percent),
      overclocked_percent: int.min(
        100,
        better.overclocked_percent + shop_bonus_percent,
      ),
      attribute_percent: int.min(
        100,
        better.attribute_percent + shop_bonus_percent,
      ),
    )
  roll_from(chart(level), better, seed)
}

pub const shop_bonus_percent = 10

/// A part from `parts`' entries, with modifiers and attributes by `quality`.
fn roll_from(parts: Chart, quality: Chart, seed: Seed) -> #(Component, Seed) {
  let ch = parts
  let total = int.sum(list.map(ch.entries, fn(e) { e.0 }))
  let #(pick, seed) = rng.int_below(seed, total)
  let component = pick_entry(ch.entries, pick)
  let #(light, seed) = rng.int_below(seed, 100)
  let #(overclocked, seed) = rng.int_below(seed, 100)
  let component = case light < quality.light_percent {
    True -> part.with(component, part.light())
    False -> component
  }
  let component = case overclocked < quality.overclocked_percent {
    True -> part.with(component, part.overclocked())
    False -> component
  }
  roll_attributes(quality, component, seed)
}

/// Each card may get one attribute, picked among those that affect it.
pub fn roll_attributes(
  ch: Chart,
  component: Component,
  seed: Seed,
) -> #(Component, Seed) {
  roll_card_attributes(component, ch.attribute_percent, ch.attributes, seed)
}

/// Give each card of `component`, with `percent` chance, an attribute from
/// the weighted `attributes` (only ones that affect that card).
pub fn roll_card_attributes(
  component: Component,
  percent: Int,
  attributes: List(#(Int, a.Attribute)),
  seed: Seed,
) -> #(Component, Seed) {
  component.cards
  |> list.index_map(fn(card, i) { #(i, card) })
  |> list.fold(#(component, seed), fn(acc, pair) {
    let #(component, seed) = acc
    let #(i, _) = pair
    let #(chance, seed) = rng.int_below(seed, 100)
    let options =
      list.filter(attributes, fn(e) { part.can_attach(component, i, e.1) })
    case chance < percent, options {
      True, [_, ..] -> {
        let total = int.sum(list.map(options, fn(e) { e.0 }))
        let #(pick, seed) = rng.int_below(seed, total)
        #(part.attach(component, i, pick_entry(options, pick)), seed)
      }
      _, _ -> #(component, seed)
    }
  })
}

/// `count` drops.
pub fn rolls(level: Int, count: Int, seed: Seed) -> #(List(Component), Seed) {
  let #(seed, drops) =
    list.map_fold(list.repeat(Nil, count), seed, fn(seed, _) {
      let #(drop, seed) = roll(level, seed)
      #(seed, drop)
    })
  #(drops, seed)
}

/// Percent chance that a strong enemy drops a chassis.
pub const strong_chassis_percent = 25

/// A strong enemy's chassis drop, sometimes: a cheap chassis of the level.
pub fn strong_chassis(level: Int, seed: Seed) -> #(Option(Chassis), Seed) {
  let options = chart(level).strong_chassis
  let #(chance, seed) = rng.int_below(seed, 100)
  case chance < strong_chassis_percent, options {
    True, [_, ..] -> {
      let #(i, seed) = rng.int_below(seed, list.length(options))
      let assert [pick, ..] = list.drop(options, i)
      #(Some(pick), seed)
    }
    _, _ -> #(None, seed)
  }
}

/// The parts a dropped chassis comes with, so it can be built at once: a
/// weapon from the level's chart that fits its biggest mount, and a Cell,
/// both in poor condition (`wreck_condition`), to be replaced by better
/// parts.
pub fn wreck(
  level: Int,
  chassis: Chassis,
  seed: Seed,
) -> #(List(Component), Seed) {
  let biggest_mount = list.fold(chassis.weapon_mounts, 0.0, float.max)
  let weapons =
    chart(level).entries
    |> list.filter(fn(e) {
      { e.1 }.kind == part.Weapon
      && part.weight(e.1) <=. biggest_mount
      && builder.takes(chassis, e.1)
    })
  let #(weapon, seed) = case weapons, chassis.mounts_take {
    [], builder.DroneBaysOnly -> #(c.drone_bay(), seed)
    [], builder.AnyWeapon -> #(c.fist(), seed)
    _, _ -> {
      let total = int.sum(list.map(weapons, fn(e) { e.0 }))
      let #(pick, seed) = rng.int_below(seed, total)
      #(pick_entry(weapons, pick), seed)
    }
  }
  let #(weapon, seed) =
    roll_card_attributes(weapon, 100, wreck_condition(), seed)
  let #(battery, seed) =
    roll_card_attributes(c.cell(), 100, wreck_condition(), seed)
  #([weapon, battery], seed)
}

/// How worn a wreck's parts are: every card gets one of these.
pub fn wreck_condition() -> List(#(Int, Attribute)) {
  [#(2, a.damaged()), #(4, a.weak()), #(4, a.worn())]
}

/// The boss's chassis drop.
pub fn boss_chassis(level: Int, seed: Seed) -> #(Chassis, Seed) {
  let options = chart(level).boss_chassis
  let #(i, seed) = rng.int_below(seed, list.length(options))
  let assert [pick, ..] = list.drop(options, i)
  #(pick, seed)
}

fn pick_entry(entries: List(#(Int, x)), pick: Int) -> x {
  case entries {
    [#(weight, component), ..rest] ->
      case pick < weight || rest == [] {
        True -> component
        False -> pick_entry(rest, pick - weight)
      }
    [] -> panic as "a loot chart can't be empty"
  }
}

/// Chance of each entry, in percent (0-100).
pub fn chances(ch: Chart) -> List(#(Component, Float)) {
  let total = int.to_float(int.sum(list.map(ch.entries, fn(e) { e.0 })))
  list.map(ch.entries, fn(e) { #(e.1, int.to_float(e.0) *. 100.0 /. total) })
}
