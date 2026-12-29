import gleam/list
import gleam/option.{None, Some}
import gleam/string
import robots/construction/attribute
import robots/construction/part
import robots/content/components
import robots/meta/blueprint.{ChassisBlueprint, PartBlueprint}
import robots/meta/profile.{Design, Profile}
import robots/rules/rng
import robots/run/map
import robots/run/state.{Bot, Run}

/// The plain blueprint of a part.
fn bp(p: part.Component) {
  blueprint.of_part(p)
}

/// A Laser whose first two cards are tuned up: a different blueprint.
fn rapid_laser() {
  components.laser()
  |> part.attach(0, attribute.rapid())
  |> part.attach(1, attribute.precise())
}

pub fn a_new_profile_fabricates_the_tinker_test() {
  let p = profile.new()
  let assert Ok(run) = profile.start(p, 1)
  let assert [bot] = run.robots
  assert bot.name == "Tinker"
  assert bot.chassis == components.frame()
  assert run.truck == 2
  // One copy of each blueprint the Tinker uses.
  assert profile.copies(p, bp(components.laser())) == 1
  assert profile.copies(p, bp(components.plating())) == 1
}

pub fn research_takes_data_and_unlocks_the_blueprint_test() {
  let railgun = bp(components.railgun())
  let p = Profile(..profile.new(), data: 1000, found: [railgun])
  let assert Ok(after) = profile.research(p, railgun)
  assert after.data == 1000 - blueprint.research_cost(railgun)
  assert profile.copies(after, railgun) == 1
  assert after.found == []
  // Only found blueprints, and only with the Data for it.
  let assert Error(profile.NotFound(_)) = profile.research(after, railgun)
  let assert Error(profile.NotFound(_)) =
    profile.research(p, bp(components.cannon()))
  let assert Error(profile.NotEnoughData(..)) =
    profile.research(Profile(..p, data: 0), railgun)
}

pub fn a_design_needs_researched_blueprints_and_a_legal_build_test() {
  let p = profile.new()
  let gunner =
    Design("Gunner", "Frame", [components.machine_gun(), components.cell()])
  let assert Error(profile.NotResearched(PartBlueprint(_))) =
    profile.set_design(p, 0, gunner)
  let p =
    Profile(..p, researched: [
      bp(components.machine_gun()),
      bp(components.cell()),
      ..p.researched
    ])
  let assert Ok(p) = profile.set_design(p, 0, gunner)
  let assert Ok(run) = profile.start(p, 1)
  let assert [bot] = run.robots
  assert bot.name == "Gunner"
  // No battery: it can be fabricated, to be finished in a run, but a run
  // needs one robot that can fight.
  let assert Ok(unfinished) =
    profile.set_design(p, 0, Design("Bad", "Frame", [components.machine_gun()]))
  assert profile.start(unfinished, 1) == Error(profile.NoFighter)
  // Too heavy for its chassis: not a build at all.
  let assert Error(profile.CantBuild(..)) =
    profile.set_design(
      Profile(..p, researched: [bp(components.cannon()), ..p.researched]),
      0,
      Design("Bad", "Frame", [components.cannon(), components.cell()]),
    )
}

pub fn an_unfinished_design_rides_along_test() {
  let p = profile.new()
  let p =
    Profile(..p, researched: [
      ChassisBlueprint("Frame"),
      bp(components.machine_gun()),
      ..p.researched
    ])
  let assert Ok(p) =
    profile.set_design(
      p,
      1,
      Design("Later", "Frame", [components.machine_gun()]),
    )
  let assert Ok(run) = profile.start(p, 1)
  assert list.map(run.robots, fn(b) { b.name }) == ["Tinker", "Later"]
  assert state.fighters(run) == [0]
}

pub fn one_blueprint_makes_one_part_test() {
  let p = profile.new()
  let assert [tinker] = p.designs
  // A second Laser needs a second Laser blueprint (one Plating fewer, to
  // keep the weight).
  let twin =
    Design(..tinker, parts: [components.laser(), ..list.take(tinker.parts, 4)])
  let assert Error(profile.NotEnoughCopies(PartBlueprint(_), 1, 2)) =
    profile.set_design(p, 0, twin)
  let p2 = Profile(..p, researched: [bp(components.laser()), ..p.researched])
  let assert Ok(_) = profile.set_design(p2, 0, twin)
}

pub fn a_better_part_is_its_own_blueprint_test() {
  let p = profile.new()
  let assert [tinker] = p.designs
  let better =
    Design(..tinker, parts: [rapid_laser(), ..list.drop(tinker.parts, 1)])
  // The plain Laser's blueprint doesn't make a Rapid one.
  let assert Error(profile.NotResearched(_)) = profile.set_design(p, 0, better)
  let p = Profile(..p, data: 1000, found: [bp(rapid_laser())])
  let assert Ok(p) = profile.research(p, bp(rapid_laser()))
  let assert Ok(p) = profile.set_design(p, 0, better)
  // The fabricator builds it with its attributes.
  let assert Ok(run) = profile.start(p, 1)
  let assert [bot] = run.robots
  assert list.contains(bot.parts, rapid_laser())
  // Much stronger parts cost more to research.
  let strong =
    components.laser()
    |> part.attach(2, attribute.masterwork())
    |> part.attach(3, attribute.masterwork())
    |> part.attach(4, attribute.masterwork())
  assert blueprint.research_cost(bp(strong))
    > blueprint.research_cost(bp(components.laser()))
}

pub fn the_fabricator_builds_every_design_it_has_copies_for_test() {
  let p = profile.new()
  let assert [tinker] = p.designs
  let second = Design(..tinker, name: "Second")
  // Two robots need two copies of everything they're built from.
  let assert Error(profile.NotEnoughCopies(..)) =
    profile.set_design(p, 1, second)
  let p = Profile(..p, researched: list.append(p.researched, p.researched))
  let assert Ok(p) = profile.set_design(p, 1, second)
  let assert Ok(run) = profile.start(p, 1)
  assert list.map(run.robots, fn(b) { b.name }) == ["Tinker", "Second"]
  // No more designs than the truck carries.
  assert profile.set_design(p, 2, Design(..tinker, name: "Third"))
    == Error(profile.TruckFull)
}

pub fn a_duplicate_blueprint_is_one_more_copy_test() {
  let laser = bp(components.laser())
  let p = Profile(..profile.new(), data: 1000, found: [laser])
  let assert Ok(p) = profile.research(p, laser)
  assert profile.copies(p, laser) == 2
}

pub fn a_finished_run_pays_data_and_keeps_its_blueprints_test() {
  let p = profile.new()
  let assert Ok(run) = profile.start(p, 1)
  let railgun = bp(components.railgun())
  let run =
    Run(
      ..run,
      phase: state.Over,
      level: 2,
      money: 45,
      wins: [map.Boss, map.Strong, map.Normal, map.Normal],
      found: [railgun],
    )
  // Wins 10 + 3 + 1 + 1, one level past the first 5, scrap 45 / 20 = 2.
  assert state.data(run) == 22
  let e = profile.earnings(p, run)
  assert e.bonus == profile.first_boss_bonus
  let after = profile.finish(p, run)
  assert after.data == 22 + profile.first_boss_bonus
  assert after.found == [railgun]
  assert after.best_level == 1
  assert after.runs == 1
  // The first-boss bonus is paid once.
  assert profile.earnings(after, run).bonus == 0
}

pub fn a_profile_survives_saving_test() {
  let light_rapid = rapid_laser() |> part.with(part.light())
  let base = profile.new()
  let assert [tinker] = base.designs
  let p =
    Profile(
      data: 37,
      researched: [bp(light_rapid), ..base.researched],
      found: [bp(components.railgun()), ChassisBlueprint("Scout")],
      designs: [
        Design(..tinker, parts: [light_rapid, ..list.drop(tinker.parts, 1)]),
      ],
      truck: 3,
      best_level: 1,
      runs: 4,
    )
  assert profile.decode(profile.encode(p)) == Ok(p)
  assert profile.decode("") == Error(Nil)
  assert profile.decode("garbage") == Error(Nil)
}

pub fn a_saved_profile_forgets_what_left_the_game_test() {
  let text =
    profile.encode(Profile(..profile.new(), found: [bp(components.railgun())]))
    <> "|p:Gone gun|p:Laser+0=Gone attribute"
  let assert Ok(p) = profile.decode(text)
  assert p.found == [bp(components.railgun())]
}

pub fn bosses_always_drop_a_blueprint_test() {
  list.each([1, 2, 3, 4, 5], fn(seed) {
    let #(drop, _) =
      blueprint.roll(1, map.Boss, ambush: False, seed: rng.new(seed))
    let assert Some(b) = drop
    assert blueprint.exists(b)
  })
  let #(drop, _) =
    blueprint.roll(1, map.Normal, ambush: False, seed: rng.new(1))
  assert drop == None
}

pub fn blueprints_come_in_different_qualities_test() {
  let #(_, drops) =
    list.map_fold(list.repeat(Nil, 200), rng.new(3), fn(seed, _) {
      let #(drop, seed) = blueprint.roll(2, map.Boss, ambush: False, seed: seed)
      #(seed, drop)
    })
  let parts =
    list.filter_map(option.values(drops), fn(b) {
      case b {
        PartBlueprint(p) -> Ok(p)
        ChassisBlueprint(_) -> Error(Nil)
      }
    })
  assert list.any(parts, fn(p) { p.attributes != [] })
  assert list.any(parts, fn(p) { p.attributes == [] && p.modifiers == [] })
  // New, whatever the loot was.
  assert list.all(parts, fn(p) { p.wear == 0 })
}

pub fn strong_enemies_sometimes_drop_a_blueprint_test() {
  let #(_, drops) =
    list.map_fold(list.repeat(Nil, 400), rng.new(7), fn(seed, _) {
      let #(drop, seed) =
        blueprint.roll(1, map.Strong, ambush: False, seed: seed)
      #(seed, drop)
    })
  let share = list.length(option.values(drops)) * 100 / 400
  assert share >= blueprint.strong_percent - 6
  assert share <= blueprint.strong_percent + 6
}

pub fn an_ambush_has_a_better_blueprint_chance_test() {
  let share = fn(tier) {
    let #(_, drops) =
      list.map_fold(list.repeat(Nil, 400), rng.new(7), fn(seed, _) {
        let #(drop, seed) = blueprint.roll(1, tier, ambush: True, seed:)
        #(seed, drop)
      })
    list.length(option.values(drops)) * 100 / 400
  }
  let normal = share(map.Normal)
  assert normal >= blueprint.ambush_percent - 6
  assert normal <= blueprint.ambush_percent + 6
  let strong = share(map.Strong)
  let expected = blueprint.strong_percent + blueprint.ambush_percent
  assert strong >= expected - 7
  assert strong <= expected + 7
}

pub fn the_truck_limits_the_robots_test() {
  let run = state.new(1)
  let tinker = Bot("Tinker", components.frame(), [])
  let full = Run(..run, robots: [tinker, tinker], chassis: [components.frame()])
  let assert Error(state.TruckFull(2)) = state.assemble(full, "Third", 0, [])
}

pub fn blueprints_sell_for_a_little_data_test() {
  let railgun = bp(components.railgun())
  let laser = bp(components.laser())
  let p = Profile(..profile.new(), found: [railgun])
  assert profile.sell_price(railgun) == blueprint.research_cost(railgun) / 5
  let assert Ok(after) = profile.sell_found(p, railgun)
  assert after.found == []
  assert after.data == profile.sell_price(railgun)
  let assert Error(profile.NotFound(_)) = profile.sell_found(after, railgun)
  // A component sells, the starting kit's too, unless a design needs every
  // one of it.
  let assert Error(profile.InUse(_)) =
    profile.sell_researched(profile.new(), laser)
  let assert [kit] = profile.new().designs
  let spare_laser =
    Profile(..profile.new(), researched: [laser, ..profile.new().researched])
  let assert Ok(_) = profile.sell_researched(spare_laser, laser)
  let no_laser =
    Profile(..profile.new(), designs: [
      Design(..kit, parts: [components.fist(), ..list.drop(kit.parts, 1)]),
    ])
  let assert Ok(sold_kit) = profile.sell_researched(no_laser, laser)
  // And it stays sold after saving.
  let assert Ok(back) = profile.decode(profile.encode(sold_kit))
  assert profile.copies(back, laser) == 0
  let extra =
    Profile(..profile.new(), researched: [railgun, ..profile.new().researched])
  let assert Ok(sold) = profile.sell_researched(extra, railgun)
  assert profile.copies(sold, railgun) == 0
  let assert [tinker] = extra.designs
  let uses =
    Profile(..extra, designs: [
      Design(..tinker, parts: [
        components.railgun(),
        ..list.drop(tinker.parts, 1)
      ]),
    ])
  let assert Error(profile.InUse(_)) = profile.sell_researched(uses, railgun)
}

pub fn a_profile_saved_with_the_old_fabricator_upgrade_loads_test() {
  // The upgrade was removed: its blueprint and the fabricator's size are
  // dropped, the rest loads.
  let text =
    profile.encode(Profile(..profile.new(), found: [bp(components.railgun())]))
    <> "|f:upgrade\nfabricator:2"
  let assert Ok(p) = profile.decode(text)
  assert p.found == [bp(components.railgun())]
}

pub fn a_profile_saved_before_the_plasma_cell_rename_loads_test() {
  // The Tinker's battery was the "Big capacitor".
  let fresh = profile.new()
  let old =
    profile.encode(fresh) |> string.replace("Big plasma cell", "Big capacitor")
  assert old != profile.encode(fresh)
  assert profile.decode(old) == Ok(fresh)
}

// EDITING DESIGNS: the garage's rules, on designs ----------------------------

pub fn a_design_edit_must_fit_its_chassis_test() {
  let p =
    Profile(..profile.new(), researched: [
      PartBlueprint(components.cannon()),
      PartBlueprint(components.plating()),
      ..profile.new().researched
    ])
  // A Cannon is too heavy for the Frame's mounts.
  let assert Error(profile.CantBuild(..)) =
    profile.change_parts(p, p.designs, 0, [], [components.cannon()])
  // A Plating fits; taking it back off does too.
  let assert Ok([tinker]) =
    profile.change_parts(p, p.designs, 0, [], [components.plating()])
  assert list.length(tinker.parts) == 5
  let assert Ok(_) = profile.change_parts(p, [tinker], 0, [4], [])
  // Too heavy with a second Plating.
  let assert Error(profile.CantBuild(..)) =
    profile.change_parts(p, [tinker], 0, [], [components.plating()])
  // Only what the fabricator has.
  let assert Error(profile.NotResearched(..)) =
    profile.change_parts(p, p.designs, 0, [], [components.deflector()])
  assert profile.change_parts(p, p.designs, 1, [], [])
    == Error(profile.NoSuchDesign)
}

pub fn a_design_edit_keeps_a_robot_that_can_fight_test() {
  let p = profile.new()
  let assert [tinker] = p.designs
  // The Tinker's Laser is its only weapon.
  let assert Ok(#(laser, _)) =
    list.index_map(tinker.parts, fn(c, i) { #(i, c) })
    |> list.find(fn(x) { { x.1 }.kind == part.Weapon })
  assert profile.change_parts(p, p.designs, 0, [laser], [])
    == Error(profile.NoFighter)
}

pub fn rebuilding_a_design_sends_what_doesnt_fit_to_the_spares_test() {
  let p =
    Profile(..profile.new(), researched: [
      ChassisBlueprint("Scout"),
      PartBlueprint(components.machine_gun()),
      ..profile.new().researched
    ])
  // The Scout's small mounts can't take the Laser: without another weapon
  // nothing could fight.
  assert profile.rebuild(p, p.designs, 0, "Scout") == Error(profile.NoFighter)
  let assert Ok([gunner]) =
    profile.change_parts(p, p.designs, 0, [], [components.machine_gun()])
  let assert Ok(#([scout], dropped)) = profile.rebuild(p, [gunner], 0, "Scout")
  assert scout.chassis == "Scout"
  assert list.map(dropped, fn(c) { c.name }) == ["Laser"]
  assert list.contains(scout.parts, components.machine_gun())
  // Not a chassis the fabricator has.
  let assert Error(_) = profile.rebuild(p, [gunner], 0, "Tank")
}

pub fn designs_saved_overweight_lose_what_doesnt_fit_test() {
  let heavy =
    Design("Tinker", "Frame", [components.cannon(), ..starters_parts()])
  let assert [fixed] = profile.fitted([heavy])
  assert !list.contains(fixed.parts, components.cannon())
  // The rest stays (weapons first, as a rebuild orders them).
  assert list.sort(list.map(fixed.parts, fn(c) { c.name }), string.compare)
    == list.sort(list.map(starters_parts(), fn(c) { c.name }), string.compare)
  // A design that fits is left as it is.
  assert profile.fitted(profile.new().designs) == profile.new().designs
}

fn starters_parts() -> List(part.Component) {
  let assert [tinker] = profile.new().designs
  tinker.parts
}

// NAMES ------------------------------------------------------------------------

pub fn new_robots_are_named_after_their_chassis_test() {
  assert state.name_for("Scout", ["Tinker"]) == "Scout"
  assert state.name_for("Scout", ["Scout", "Scout 2"]) == "Scout 3"
  assert state.named_for("Scout 2", "Scout")
  assert !state.named_for("Scouter", "Scout")
  assert !state.named_for("Tinker", "Frame")
}

pub fn a_rebuilt_design_named_after_its_chassis_takes_the_new_name_test() {
  let p =
    Profile(..profile.new(), researched: [
      ChassisBlueprint("Scout"),
      PartBlueprint(components.machine_gun()),
      ..profile.new().researched
    ])
  let assert Ok([gunner]) =
    profile.change_parts(p, p.designs, 0, [], [components.machine_gun()])
  // The Tinker keeps its own name; a robot called "Frame" becomes "Scout".
  let assert Ok(#([kept], _)) = profile.rebuild(p, [gunner], 0, "Scout")
  assert kept.name == "Tinker"
  let assert Ok(#([renamed], _)) =
    profile.rebuild(p, [Design(..gunner, name: "Frame")], 0, "Scout")
  assert renamed.name == "Scout"
}

pub fn old_default_design_names_take_their_chassis_name_test() {
  let assert [tinker] = profile.new().designs
  let assert [a, b] =
    profile.fitted([
      Design(..tinker, name: "Robot 1"),
      Design(..tinker, name: "Robot 2"),
    ])
  assert a.name == "Frame"
  assert b.name == "Frame 2"
}
