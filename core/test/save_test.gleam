import gleam/list
import gleam/option.{Some}
import gleam/string
import robots/construction/attribute
import robots/construction/builder
import robots/construction/part
import robots/content/components
import robots/meta/blueprint.{PartBlueprint}
import robots/rules/rng
import robots/run/map
import robots/run/save
import robots/run/shop
import robots/run/state.{Run}

pub fn a_new_run_survives_saving_test() {
  list.each([1, 2, 3, 4, 5], fn(seed) {
    let run = state.new(seed)
    assert save.decode(save.encode(run)) == Ok(run)
  })
}

pub fn every_level_map_survives_saving_test() {
  // Every enemy on every level: their worn parts and chassis come back.
  list.each([1, 2, 3], fn(level) {
    list.each([1, 2, 3], fn(seed) {
      let #(m, _) = map.generate(level, rng.new(seed))
      let run = Run(..state.new(seed), level:, map: m)
      assert save.decode(save.encode(run)) == Ok(run)
    })
  })
}

pub fn wear_modifiers_attributes_and_the_rest_survive_saving_test() {
  let laser =
    components.laser()
    |> part.with(part.light())
    |> part.with(part.overclocked())
  let laser = part.Component(..laser, attributes: [#(1, attribute.strong())])
  let plate = part.Component(..components.plating(), wear: 12)
  let #(stock, _) = shop.stock(2, 300, rng.new(3))
  let run =
    Run(
      ..state.new(9),
      at: Some(3),
      path: [1, 3],
      phase: state.Repairing(3),
      parts: [laser, plate],
      chassis: [builder_frame_worn()],
      money: 123,
      shop: stock,
      truck: 3,
      wins: [map.Boss, map.Normal],
      found: [blueprint.of_part(laser), PartBlueprint(components.railgun())],
    )
  let assert Ok(back) = save.decode(save.encode(run))
  assert back == run
  // The seed carries on exactly: the same next shuffle.
  assert rng.next(back.seed) == rng.next(run.seed)
}

fn builder_frame_worn() {
  builder.Chassis(..components.frame(), wear: 5)
}

pub fn a_broken_save_does_not_load_test() {
  assert save.decode("") == Error(Nil)
  assert save.decode("(1 (garbage") == Error(Nil)
  // Something no longer in the game.
  let text = save.encode(state.new(1))
  let gone = text |> string.replace("\"Laser\"", "\"Gone gun\"")
  assert save.decode(gone) == Error(Nil)
}

pub fn crash_sites_and_salvaging_survive_saving_test() {
  // A wreck with a chassis, its parts worn, in a mystery node; and a run
  // standing at it.
  let #(crash, _) = map.crash_site(2, rng.new(3))
  let crash = case crash {
    map.CrashSite(parts:, money:, ..) ->
      map.CrashSite(parts:, chassis: Some(components.scout()), money:)
    other -> other
  }
  let run = state.new(4)
  let nodes =
    list.map(run.map.nodes, fn(n) {
      case n.row {
        1 -> map.Node(..n, event: crash, hidden: True)
        _ -> n
      }
    })
  let assert [node, ..] = list.filter(nodes, fn(n) { n.row == 1 })
  let run =
    Run(
      ..run,
      map: map.Map(..run.map, nodes:),
      at: Some(node.id),
      phase: state.Salvaging(node.id),
    )
  assert save.decode(save.encode(run)) == Ok(run)
}

pub fn overclock_bays_and_fusion_presses_survive_saving_test() {
  let run = state.new(5)
  let nodes =
    list.map(run.map.nodes, fn(n) {
      case n.row {
        1 -> map.Node(..n, event: map.OverclockBay, hidden: True)
        2 -> map.Node(..n, event: map.FusionPress, hidden: True)
        _ -> n
      }
    })
  let run = Run(..run, map: map.Map(..run.map, nodes:))
  assert save.decode(save.encode(run)) == Ok(run)
  let at = fn(phase) { Run(..run, phase:) }
  assert save.decode(save.encode(at(state.Overclocking(3))))
    == Ok(at(state.Overclocking(3)))
  assert save.decode(save.encode(at(state.Fusing(3))))
    == Ok(at(state.Fusing(3)))
  assert save.decode(save.encode(at(state.Done(3)))) == Ok(at(state.Done(3)))
}

pub fn a_run_saved_with_the_old_fabricator_loads_test() {
  // Before the fabricator upgrade was removed, a save held the fabricator's
  // size after the truck, and the upgrade could be among the blueprints
  // found: both are dropped.
  let run = state.new(1)
  let text = save.encode(run)
  let assert [tail, ..rest] = list.reverse(string.split(text, " () () "))
  let old =
    string.join(list.reverse(rest), " () () ")
    <> " 1 () ((\"fabricator\")) "
    <> tail
  assert save.decode(old) == Ok(run)
}
