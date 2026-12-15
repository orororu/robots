//// The game's amounts come in whole points (0.1, shown as 1): every card
//// value and cost, pack and combo bonus, armor HP, battery capacity and
//// chassis HP in the content. Adding, subtracting and multiplying them by
//// a count keeps them whole, so the rules never need rounding; only a
//// fraction (an attribute's ×1.2, the defence floor, growth over time)
//// snaps its result.

import gleam/float
import gleam/int
import gleam/list
import gleam/option.{Some}
import robots/ai/brain
import robots/balance/simulation
import robots/construction/part
import robots/construction/robot
import robots/content/cards
import robots/content/components
import robots/content/enemies
import robots/content/starters
import robots/rules/amount
import robots/rules/card.{type Card}
import robots/rules/game
import robots/rules/scale
import robots/rules/table

fn whole(a: Float) -> Bool {
  float.loosely_equals(a, amount.snap(a), 0.000000001)
}

/// "Laser value 1.05" for each amount of the card that isn't whole, and of
/// the cards it makes.
fn card_faults(c: Card) -> List(String) {
  let own =
    [
      #("cost", c.cost),
      #("value", c.value),
      ..list.flat_map(c.traits, fn(t) {
        case t {
          card.Pack(bonus:, ..) -> [#("pack bonus", bonus)]
          card.Chain(bonus:, ..) -> [#("combo bonus", bonus)]
          card.Grows(cap:, ..) -> [#("growth cap", cap)]
          _ -> []
        }
      })
    ]
    |> list.filter(fn(pair) { !whole(pair.1) })
    |> list.map(fn(pair) {
      c.name <> " " <> pair.0 <> " " <> float.to_string(pair.1)
    })
  let made = case c.target {
    card.Launch(drone) -> [drone]
    card.Burn(fire) -> [fire]
    card.Ready(strike:, ..) -> [strike]
    card.Opportunity(open:, closed: Some(closed), ..) -> [open, closed]
    card.Opportunity(open:, ..) -> [open]
    _ -> []
  }
  list.append(own, list.flat_map(made, card_faults))
}

fn part_faults(p: part.Component) -> List(String) {
  [#("hp", p.hp), #("energy cap", p.energy_cap)]
  |> list.filter(fn(pair) { !whole(pair.1) })
  |> list.map(fn(pair) {
    p.name <> " " <> pair.0 <> " " <> float.to_string(pair.1)
  })
  |> list.append(list.flat_map(p.cards, card_faults))
}

pub fn the_content_comes_in_whole_points_test() {
  let roster =
    enemies.levels()
    |> list.flat_map(fn(l) { [l.boss, ..list.append(l.enemies, l.strong)] })
  let parts =
    list.append(components.all(), list.flat_map(roster, fn(e) { e.parts }))
  let chassis =
    list.append(components.chassis(), list.map(roster, fn(e) { e.chassis }))
  let faults =
    list.flatten([
      list.flat_map(parts, part_faults),
      list.flat_map(chassis, fn(c) {
        case whole(c.hp) {
          True -> []
          False -> [c.name <> " hp " <> float.to_string(c.hp)]
        }
        |> list.append(list.flat_map(c.cards, card_faults))
      }),
    ])
    |> list.unique
  assert faults == []
}

/// Whole points from 0.1 to 3.0.
fn amounts() -> List(Float) {
  list.repeat(Nil, 30)
  |> list.index_map(fn(_, i) { int.to_float(i + 1) /. 10.0 })
}

pub fn a_hit_shown_as_big_as_the_hp_shown_always_destroys_test() {
  // Whole points, summed the way battles do (float sums drift a little).
  let s = scale.default()
  use hp <- list.each(amounts())
  use damage <- list.each(amounts())
  let hp = hp +. 0.1 -. 0.1
  case scale.value(s, damage) >= scale.value(s, hp) {
    True -> {
      let bot =
        robot.new(
          "B",
          chassis: "Test",
          max_hp: 3.0,
          energy_cap: 1.0,
          components: [],
        )
      let bot = robot.Robot(..bot, hp:)
      assert robot.is_destroyed(robot.take_damage(bot, damage))
    }
    False -> Nil
  }
}

pub fn battles_keep_every_amount_on_whole_points_test() {
  // Packs (Junk hound), drones that grow (Hive keeper) and combos (Scrap
  // boxer) against the Tinker.
  let foes = [
    enemies.junk_hound(),
    enemies.hive_keeper(),
    enemies.scrap_boxer(),
  ]
  use foe <- list.each(foes)
  use seed <- list.each([1, 2])
  let g =
    simulation.teams(
      game.default_config(),
      [starters.tinker()],
      [enemies.robot(foe)],
      seed,
      brain.human,
    )
  use side <- list.each([g.p1, g.p2])
  assert whole(side.robot.hp)
  assert whole(side.robot.max_hp)
  assert whole(side.energy.cap)
  use s <- list.each(side.table)
  assert whole(s.value)
  assert whole(s.card.cost)
}

pub fn growth_comes_a_whole_point_at_a_time_test() {
  // A Compress grows 1.1 points a second: after 2.5 s it shows 2 more.
  let start = table.placed(cards.compress(), 0)
  assert whole(table.value_at(start, 2500))
  assert float.loosely_equals(
    table.value_at(start, 2500),
    cards.compress().value +. 0.2,
    0.000001,
  )
}

pub fn settling_often_never_slows_growth_test() {
  // Settled every 50 ms for 10 s, it has grown as much as left alone.
  let start = table.placed(cards.compress(), 0)
  let settled =
    list.fold(list.repeat(Nil, 200), #(start, 0), fn(acc, _) {
      let #(slot, now) = acc
      #(table.settle(slot, now + 50), now + 50)
    }).0
  assert table.value_at(settled, 10_000) == table.value_at(start, 10_000)
}
