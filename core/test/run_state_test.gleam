import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import robots/ai/brain
import robots/balance/simulation
import robots/construction/builder
import robots/construction/part
import robots/construction/wear
import robots/content/components
import robots/content/enemies
import robots/content/starters
import robots/meta/blueprint
import robots/rules/game
import robots/rules/rng
import robots/run/loot
import robots/run/map
import robots/run/price
import robots/run/state.{type Run, Bot, Outcome, Run}

/// A run standing at its first battle.
fn at_first_battle() -> Run {
  let run = state.new(1)
  let assert [first, ..] = state.choices(run)
  let assert Ok(run) = state.go(run, first.id)
  run
}

/// A run standing at a node with the given event, reached by setting the
/// position directly.
fn at(run: Run, event: fn(map.Event) -> Bool) -> Run {
  let assert Ok(node) = list.find(run.map.nodes, fn(n) { event(n.event) })
  let phase = case node.event {
    map.RepairShop -> state.Repairing(node.id)
    map.Battle(..) -> state.Fighting(node.id)
    map.Workshop -> state.Upgrading(node.id)
    map.CrashSite(..) -> state.Salvaging(node.id)
    map.OverclockBay -> state.Overclocking(node.id)
    map.FusionPress -> state.Fusing(node.id)
    map.Archive -> state.Salvaging(node.id)
  }
  Run(..run, at: Some(node.id), phase:)
}

fn tinker_hp() -> Int {
  starters.tinker().hp
}

pub fn a_run_starts_with_the_tinker_on_the_first_row_test() {
  let run = state.new(1)
  assert run.level == 1
  assert run.phase == state.Choosing
  assert list.map(run.robots, fn(b) { b.name }) == ["Tinker"]
  assert state.choices(run) == map.start(run.map)
}

pub fn moves_follow_the_links_test() {
  let run = state.new(1)
  // A boss node isn't reachable from the start.
  let assert Ok(boss) = list.last(run.map.nodes)
  assert state.go(run, boss.id) == Error(state.NotReachable(boss.id))
  let run = at_first_battle()
  let assert Ok(#(map.Normal, _)) = state.battle(run)
  // At a battle, the next step waits for the battle.
  assert state.choices(run) == []
  assert state.go(run, 0) == Error(state.WrongPhase)
}

pub fn a_battle_order_names_every_robot_once_test() {
  let run = at_first_battle()
  assert state.team(run, []) == Error(state.BadOrder)
  assert state.team(run, [0, 0]) == Error(state.BadOrder)
  assert state.team(run, [1]) == Error(state.BadOrder)
  let assert Ok([tinker]) = state.team(run, [0])
  assert tinker.name == "Tinker"
}

pub fn a_win_wears_the_robot_and_pays_out_test() {
  let run = at_first_battle()
  let assert Some(node_id) = run.at
  let assert Ok(#(after, reward)) =
    state.finish(run, [0], Outcome(won: True, hp_left: [tinker_hp() - 40]))
  assert after.phase == state.Choosing
  assert reward.money == state.money_normal
  assert after.money == state.money_normal
  assert reward.chassis == None
  assert list.length(reward.parts) == state.drops_normal
  assert after.parts == reward.parts
  // A plating broke and the Frame took the rest.
  let assert [tinker] = after.robots
  assert list.any(tinker.parts, wear.is_broken)
  assert tinker.chassis.wear > 10
  // The next choices follow from the battle's node.
  let assert Ok(node) = map.node(after.map, node_id)
  assert state.choices(after) == map.next(after.map, node)
}

pub fn a_loss_ends_the_run_test() {
  let run = at_first_battle()
  let assert Ok(#(after, reward)) =
    state.finish(run, [0], Outcome(won: False, hp_left: [0]))
  assert after.phase == state.Over
  assert after.robots == []
  assert reward.money == 0
  assert state.choices(after) == []
}

pub fn destroyed_robots_are_lost_but_the_team_can_still_win_test() {
  let run = with_scrapper(at_first_battle())
  // The Scrapper fights first and is destroyed; the Tinker wins.
  let assert Ok(#(after, _)) =
    state.finish(run, [1, 0], Outcome(won: True, hp_left: [0, tinker_hp()]))
  assert list.map(after.robots, fn(b) { b.name }) == ["Tinker"]
  assert after.phase == state.Choosing
}

pub fn beating_the_boss_opens_the_next_level_test() {
  let run =
    at(state.new(3), fn(e) {
      case e {
        map.Battle(tier: map.Boss, ..) -> True
        _ -> False
      }
    })
  let assert Ok(#(after, reward)) =
    state.finish(run, [0], Outcome(won: True, hp_left: [tinker_hp()]))
  assert reward.money == state.money_boss
  let assert Some(chassis) = reward.chassis
  assert after.chassis == [chassis]
  assert after.level == 2
  assert after.map.level == 2
  assert after.at == None
  assert state.choices(after) == map.start(after.map)
}

pub fn the_repair_shop_restores_wear_for_money_test() {
  let run = at(state.new(1), fn(e) { e == map.RepairShop })
  let assert [tinker] = run.robots
  let #(chassis, parts) = wear.assign(tinker.chassis, tinker.parts, 20)
  let worn = state.Bot(..tinker, chassis:, parts:)
  let run = Run(..run, robots: [worn])
  // 2 HP of wear at 20 scrap per HP.
  assert state.repair_price(worn) == 40
  assert state.repair(run, 0) == Error(state.NotEnoughMoney(40, 0))
  let assert Ok(repaired) = state.repair(Run(..run, money: 50), 0)
  assert repaired.money == 10
  let assert [fixed] = repaired.robots
  assert fixed == tinker
  // Repairs only happen at a shop.
  assert state.repair(Run(..run, phase: state.Choosing, money: 50), 0)
    == Error(state.WrongPhase)
  let assert Ok(left) = state.leave(repaired)
  assert left.phase == state.Choosing
}

pub fn the_repair_shop_can_fix_one_part_at_a_time_test() {
  let run = at(state.new(1), fn(e) { e == map.RepairShop })
  let assert [tinker] = run.robots
  // 25 HP: the Plating (20) breaks, 5 reaches the Frame.
  let #(chassis, parts) = wear.assign(tinker.chassis, tinker.parts, 25)
  let run =
    Run(..run, money: 45, robots: [state.Bot(..tinker, chassis:, parts:)])
  assert state.repair_one_price(run, state.RepairChassis(0)) == Ok(10)
  assert state.repair_one_price(run, state.RepairPart(0, 3)) == Ok(40)
  // The Laser doesn't wear.
  assert state.repair_one_price(run, state.RepairPart(0, 0)) == Ok(0)
  let assert Ok(run) = state.repair_one(run, state.RepairPart(0, 3))
  assert run.money == 5
  let assert [bot] = run.robots
  let assert [_, _, _, fixed] = bot.parts
  assert !wear.is_broken(fixed)
  assert bot.chassis.wear == 5
  assert state.repair_one(run, state.RepairChassis(0))
    == Error(state.NotEnoughMoney(10, 5))
  // A broken plate taken off can be repaired among the spares.
  let assert [_, _, _, broken] = parts
  assert wear.is_broken(broken)
  let run = Run(..run, money: 100, parts: [broken])
  let assert Ok(run) = state.repair_one(run, state.RepairSpare(0))
  let assert [spare] = run.parts
  assert !wear.is_broken(spare)
  assert run.money == 60
  assert state.repair_one(run, state.RepairSpare(5)) == Error(state.NoSuchPart)
}

pub fn the_repair_shop_lists_and_repairs_everything_worn_test() {
  let run = at(state.new(1), fn(e) { e == map.RepairShop })
  let assert [tinker] = run.robots
  // 25 HP: the Plating (20) breaks, 5 reaches the Frame.
  let #(chassis, parts) = wear.assign(tinker.chassis, tinker.parts, 25)
  let assert [_, _, _, broken] = parts
  let worn_frame = builder.Chassis(..tinker.chassis, wear: 3)
  let run =
    Run(
      ..run,
      robots: [state.Bot(..tinker, chassis:, parts:)],
      parts: [broken, components.laser()],
      chassis: [worn_frame],
    )
  // Installed or spare, only what's worn, at 2 scrap per point of wear.
  assert state.damaged(run)
    == [
      #(state.RepairChassis(0), 10),
      #(state.RepairPart(0, 3), 40),
      #(state.RepairSpare(0), 40),
      #(state.RepairSpareChassis(0), 6),
    ]
  assert state.repair_all_price(run) == 96
  assert state.repair_all(run) == Error(state.NotEnoughMoney(96, 0))
  let assert Ok(fixed) = state.repair_all(Run(..run, money: 100))
  assert fixed.money == 4
  assert state.damaged(fixed) == []
  let assert [bot] = fixed.robots
  assert bot == tinker
  // A spare chassis can be repaired on its own too.
  let assert Ok(one) =
    state.repair_one(Run(..run, money: 6), state.RepairSpareChassis(0))
  assert one.chassis == [tinker.chassis]
}

pub fn spare_parts_sell_for_half_their_price_at_a_shop_test() {
  let laser = components.laser()
  let run =
    Run(..at(state.new(1), fn(e) { e == map.RepairShop }), money: 5, parts: [
      components.cell(),
      laser,
    ])
  let assert Ok(sold) = state.sell(run, 1)
  assert sold.money == 5 + price.sell(laser)
  assert price.sell(laser) * 2 - price.of(laser) <= 1
  assert sold.parts == [components.cell()]
  assert state.sell(run, 2) == Error(state.NoSuchPart)
  assert state.sell(Run(..run, phase: state.Choosing), 0)
    == Error(state.WrongPhase)
}

pub fn spare_chassis_sell_for_half_their_price_at_a_shop_test() {
  let assert Ok(scout) = blueprint.chassis("Scout")
  let assert Ok(frame) = blueprint.chassis("Frame")
  let run =
    Run(..at(state.new(1), fn(e) { e == map.RepairShop }), money: 5, chassis: [
      frame,
      scout,
    ])
  let assert Ok(sold) = state.sell_chassis(run, 1)
  assert sold.money == 5 + price.sell_chassis(scout)
  assert price.sell_chassis(scout) * 2 - price.of_chassis(scout) <= 1
  assert sold.chassis == [frame]
  assert state.sell_chassis(run, 2) == Error(state.NoSuchChassis)
  assert state.sell_chassis(Run(..run, phase: state.Choosing), 0)
    == Error(state.WrongPhase)
}

pub fn an_extra_robot_sells_with_its_parts_but_not_the_last_test() {
  let assert [tinker] = state.new(1).robots
  let unfinished =
    state.Bot("Spare", tinker.chassis, [components.plating()])
  let run =
    Run(..at(state.new(1), fn(e) { e == map.RepairShop }), money: 5, robots: [
      tinker,
      unfinished,
    ])
  // Chassis and parts, each at its spare price.
  assert state.robot_sell_price(tinker)
    == price.sell_chassis(tinker.chassis)
    + list.fold(tinker.parts, 0, fn(sum, p) { sum + price.sell(p) })
  let assert Ok(sold) = state.sell_robot(run, 1)
  assert sold.robots == [tinker]
  assert sold.money == 5 + state.robot_sell_price(unfinished)
  // Not the only robot that can fight, nor the last one.
  assert state.sell_robot(run, 0) == Error(state.NoFighter)
  assert state.sell_robot(sold, 0) == Error(state.NoFighter)
  assert state.sell_robot(run, 2) == Error(state.NoSuchRobot)
  assert state.sell_robot(Run(..run, phase: state.Choosing), 1)
    == Error(state.WrongPhase)
}

pub fn garage_changes_must_leave_a_legal_build_test() {
  let run =
    Run(..state.new(1), parts: [
      components.cannon(),
      part.with(components.plating(), part.overclocked()),
      components.laser(),
    ])
  // A Cannon is too heavy for the Tinker.
  let assert Error(state.CantBuild("Tinker", _)) = state.install(run, 0, 0)
  // Its only weapon can't just be taken off: nothing could fight...
  let assert Error(state.NoFighter) = state.uninstall(run, 0, 0)
  // ...but it can be swapped for another.
  let assert Ok(swapped) = state.swap(run, 0, 0, 2)
  let assert [tinker] = swapped.robots
  assert list.length(tinker.parts) == 4
  assert list.length(swapped.parts) == 3
  assert state.swap(run, 0, 9, 1) == Error(state.NoSuchPart)
  // A broken plate is swapped for a fresh one; it goes to the spares, still
  // broken.
  let assert [tinker] = run.robots
  // 2 damage: the first Plating breaks, the second is worn.
  let #(chassis, parts) = wear.assign(tinker.chassis, tinker.parts, 20)
  let run = Run(..run, robots: [state.Bot(..tinker, chassis:, parts:)])
  let assert Ok(fixed) = state.swap(run, 0, 3, 1)
  let assert [tinker] = fixed.robots
  assert !list.any(tinker.parts, wear.is_broken)
  assert list.any(fixed.parts, wear.is_broken)
}

pub fn a_spare_chassis_becomes_a_new_robot_test() {
  let run = with_scrapper(state.new(1))
  assert list.map(run.robots, fn(b) { b.name }) == ["Tinker", "Scrapper"]
  assert run.chassis == []
  assert run.parts == []
  let assert Ok([first, second]) = state.team(run, [1, 0])
  assert first.name == "Scrapper"
  assert second.name == "Tinker"
}

pub fn outcome_reads_the_finished_game_test() {
  let tinker = starters.tinker()
  let foe = enemies.robot(enemies.rusty_brawler())
  let final =
    simulation.teams(
      game.default_config(),
      [tinker, tinker],
      [foe],
      3,
      brain.human,
    )
  let outcome = state.outcome(final, 2)
  assert list.length(outcome.hp_left) == 2
  case final.status {
    game.Won(game.P1) -> {
      assert outcome.won
      assert list.any(outcome.hp_left, fn(hp) { hp > 0 })
    }
    _ -> {
      assert !outcome.won
      assert outcome.hp_left == [0, 0]
    }
  }
}

/// Give the run a second robot: the Scrapper, assembled from spares.
fn with_scrapper(run: Run) -> Run {
  let run =
    Run(..run, chassis: [components.brute()], parts: [
      components.saw_arm(),
      components.fist(),
      components.hydraulics(),
      components.deflector(),
      components.battery(),
      components.plating(),
      components.plating(),
    ])
  let assert Ok(run) = state.assemble(run, "Scrapper", 0, [0, 1, 2, 3, 4, 5, 6])
  run
}

pub fn a_dropped_chassis_comes_as_a_wreck_that_can_fight_test() {
  list.each(enemies.levels(), fn(l) {
    list.each(loot.chart(l.level).strong_chassis, fn(c) {
      list.each([1, 2, 3], fn(seed) {
        let #(parts, _) = loot.wreck(l.level, c, rng.new(seed))
        let assert [weapon, battery] = parts
        assert weapon.kind == part.Weapon
        assert battery.name == "Cell"
        // Worn: every card that can take a wear attribute has one (Ignite
        // has no value to wear down).
        let wearable =
          list.index_map(weapon.cards, fn(_, i) { i })
          |> list.filter(fn(i) {
            list.any(loot.wreck_condition(), fn(e) {
              part.can_attach(weapon, i, e.1)
            })
          })
        assert list.length(weapon.attributes) == list.length(wearable)
        let assert Ok(_) = builder.build("Wreck", c, parts)
      })
    })
  })
}

pub fn a_workshop_upgrades_one_component_once_test() {
  let run = at(state.new(1), fn(e) { e == map.Workshop })
  let assert state.Upgrading(_) = run.phase
  let assert [bot, ..] = run.robots
  let assert [before, ..] = bot.parts
  let assert Ok(#(after_run, change)) =
    state.upgrade(run, state.Installed(0, 0))
  assert change.before != change.after
  let assert [bot, ..] = after_run.robots
  let assert [after, ..] = bot.parts
  assert after.attributes != before.attributes
  // One upgrade per visit: the player stays to see it, then leaves.
  let assert state.Done(_) = after_run.phase
  let assert Error(state.WrongPhase) =
    state.upgrade(after_run, state.Installed(0, 0))
  let assert Ok(gone) = state.leave(after_run)
  assert gone.phase == state.Choosing
  // Or leave without upgrading.
  let assert Ok(left) = state.leave(run)
  assert left.phase == state.Choosing
}

pub fn rebuilding_on_another_chassis_keeps_what_fits_test() {
  let run = state.new(1)
  let bot =
    Bot("Tinker", components.frame(), [
      components.laser(),
      components.fist(),
      components.cell(),
      components.plating(),
    ])
  let run = Run(..run, robots: [bot], parts: [], chassis: [components.scout()])
  // The Scout's mounts take up to 2: the Laser (3) comes off, the Fist stays.
  let assert Ok(#(after, dropped)) = state.rebuild(run, 0, 0)
  assert dropped == [components.laser()]
  let assert [rebuilt] = after.robots
  assert rebuilt.chassis == components.scout()
  assert rebuilt.parts
    == [components.fist(), components.cell(), components.plating()]
  assert after.parts == [components.laser()]
  assert after.chassis == [components.frame()]
  // With only the Laser for a weapon, nothing could fight: refused.
  let laser_only =
    Run(..run, robots: [
      Bot(..bot, parts: [components.laser(), components.cell()]),
    ])
  let assert Error(state.NoFighter) = state.rebuild(laser_only, 0, 0)
}

pub fn a_robot_without_a_battery_sits_battles_out_test() {
  let tinker = Bot("Tinker", components.frame(), starters.tinker_parts())
  let later = Bot("Later", components.frame(), [components.machine_gun()])
  let run =
    Run(..state.new(1), robots: [tinker, later], parts: [components.cell()])
  // It rides in the truck, taking a slot.
  assert state.fighters(run) == [0]
  assert state.assemble(Run(..run, chassis: [components.frame()]), "X", 0, [])
    == Error(state.TruckFull(2))
  // Battles are fought by the ones that can fight.
  assert state.team(run, [0, 1]) == Error(state.BadOrder)
  let assert Ok([_]) = state.team(run, [0])
  // A battery finishes it.
  let assert Ok(run) = state.install(run, 1, 0)
  assert state.fighters(run) == [0, 1]
  // Either one can be stripped again, as long as the other can fight.
  let assert Ok(stripped) = state.uninstall(run, 0, 0)
  assert state.fighters(stripped) == [1]
  assert state.uninstall(stripped, 1, 0) == Error(state.NoFighter)
}

/// A run one step before a crash site: standing on a node that links to
/// one, or at the start if it's on the first row.
fn before_crash_site() -> #(Run, map.Node) {
  // The first seed whose map has a crash site.
  let assert Ok(#(run, crash)) =
    list.find_map(int.range(1, 51, [], list.prepend), fn(seed) {
      let run = state.new(seed)
      list.find(run.map.nodes, fn(n) {
        case n.event {
          map.CrashSite(..) -> True
          _ -> False
        }
      })
      |> result.map(fn(crash) { #(run, crash) })
    })
  let assert Ok(from) =
    list.find(run.map.nodes, fn(n) { list.contains(n.next, crash.id) })
  #(Run(..run, at: Some(from.id), path: [from.id]), crash)
}

pub fn a_crash_site_is_salvaged_on_arrival_test() {
  let #(run, crash) = before_crash_site()
  let assert map.CrashSite(parts:, chassis:, money:) = crash.event
  assert !state.revealed(run, crash)
  let assert Ok(there) = state.go(run, crash.id)
  assert there.phase == state.Salvaging(crash.id)
  assert there.parts == list.append(run.parts, parts)
  assert there.chassis == list.append(run.chassis, option.values([chassis]))
  assert there.money == run.money + money
  assert state.revealed(there, crash)
  let assert Ok(left) = state.leave(there)
  assert left.phase == state.Choosing
}

pub fn a_fusion_press_presses_a_spare_into_a_copy_test() {
  let run = at(run_with(map.FusionPress), fn(e) { e == map.FusionPress })
  let run =
    Run(..run, parts: [
      components.laser(),
      components.cannon(),
      components.laser(),
    ])
  // The Tinker's own parts may match too; the spare Laser into the first
  // spare Laser is one of the options.
  let fusion = state.Fusion(keep: state.Spare(0), melt: 2)
  assert list.contains(state.fusions(run), fusion)
  let assert Ok(fused) = state.fuse(run, fusion)
  let assert state.Done(_) = fused.phase
  let assert Error(_) = state.fuse(fused, fusion)
  let assert [laser, cannon] = fused.parts
  assert part.strength(laser) >. 1.0
  assert cannon.name == "Cannon"
  // Not into itself, and not two different parts.
  let assert Error(_) =
    state.fuse(run, state.Fusion(keep: state.Spare(2), melt: 2))
  let assert Error(_) =
    state.fuse(run, state.Fusion(keep: state.Spare(1), melt: 2))
}

pub fn an_overclock_bay_gambles_once_test() {
  let run = at(run_with(map.OverclockBay), fn(e) { e == map.OverclockBay })
  let run = Run(..run, parts: [components.laser()])
  let assert Ok(#(after, _worked)) = state.overclock(run, state.Spare(0))
  let assert state.Done(_) = after.phase
  let assert Error(state.WrongPhase) = state.overclock(after, state.Spare(0))
  assert after.parts != run.parts
}

/// A new run whose map has this event somewhere.
fn run_with(event: map.Event) -> Run {
  let assert Ok(run) =
    list.find_map(int.range(1, 301, [], list.prepend), fn(seed) {
      let run = state.new(seed)
      case list.any(run.map.nodes, fn(n) { n.event == event }) {
        True -> Ok(run)
        False -> Error(Nil)
      }
    })
  run
}

pub fn an_archive_gives_a_blueprint_on_arrival_test() {
  let run = run_with(map.Archive)
  let assert Ok(archive) =
    list.find(run.map.nodes, fn(n) { n.event == map.Archive })
  assert archive.hidden
  let run = case
    list.find(run.map.nodes, fn(n) { list.contains(n.next, archive.id) })
  {
    Ok(from) -> Run(..run, at: Some(from.id), path: [from.id])
    Error(Nil) -> run
  }
  let assert Ok(there) = state.go(run, archive.id)
  assert there.phase == state.Salvaging(archive.id)
  let assert [_] = list.drop(there.found, list.length(run.found))
  let assert Ok(left) = state.leave(there)
  assert left.phase == state.Choosing
}

pub fn an_ambush_drops_one_more_part_test() {
  let run = at_first_battle()
  let assert Some(id) = run.at
  // Make the first battle a mystery: an ambush.
  let nodes =
    list.map(run.map.nodes, fn(n) {
      case n.id == id {
        True -> map.Node(..n, hidden: True)
        False -> n
      }
    })
  let run = state.Run(..run, map: map.Map(..run.map, nodes:))
  let assert Ok(#(_, reward)) =
    state.finish(run, [0], Outcome(won: True, hp_left: [tinker_hp()]))
  assert reward.money == state.money_normal
  assert list.length(reward.parts) == state.drops_normal + state.drops_ambush
}

pub fn a_reinforcement_fights_after_the_enemy_and_pays_too_test() {
  let run = at_first_battle()
  let assert Some(id) = run.at
  let assert Ok(#(_, enemy)) = state.battle(run)
  // Give the first battle a reinforcement.
  let nodes =
    list.map(run.map.nodes, fn(n) {
      case n.id == id {
        True ->
          map.Node(
            ..n,
            event: map.Battle(tier: map.Normal, enemy:, reinforcements: [enemy]),
          )
        False -> n
      }
    })
  let run = state.Run(..run, map: map.Map(..run.map, nodes:))
  let assert Ok([first, second]) = state.foes(run)
  assert first == enemy && second == enemy
  let assert Ok(#(after, reward)) =
    state.finish(run, [0], Outcome(won: True, hp_left: [tinker_hp()]))
  assert reward.money == 2 * state.money_normal
  assert list.length(reward.parts) == 2 * state.drops_normal
  assert after.money == reward.money
}
