//// Every screen but a battle in progress has a dock with its way out, and
//// Enter presses it when there's just one. Each runs on both layouts.

import fixtures
import gleam/list
import gleam/option.{None, Some}
import robots/meta/profile
import robots/run/map
import robots/run/state
import robots_client/battle/model.{Combat, Continue, Fight, Report} as battle
import robots_client/battle/update.{Env} as battle_update
import robots_client/common/ui
import robots_client/garage/model.{Leave} as _
import robots_client/hangar/model.{StartRun, hangar_for} as _
import robots_client/map/model.{Go} as _
import robots_client/menu/model.{
  AskReset, CancelReset, ContinueRun, NewGame, ResetGame,
} as menu_model
import robots_client/model.{
  type Model, BattleMsg, GarageMsg, HangarMsg, KeyDown, MapMsg, MenuMsg, Model,
}
import robots_client/screens
import robots_client/update

fn exit(model: Model) {
  screens.current(model) |> ui.exit
}

pub fn report() -> battle.Report {
  Report(
    won: True,
    enemy: "Broken welder",
    enemy_hp: 0.0,
    enemy_max_hp: 60.0,
    robots: [#("Tinker", 70.0, 50.0, 70.0)],
    lost: [],
    seconds: 40,
    reward: state.Reward(money: 20, parts: [], chassis: None, blueprint: None),
    level_before: 1,
    level_after: 1,
  )
}

pub fn menu_without_a_run_starts_one_test() {
  use layout <- list.each(fixtures.layouts)
  let m = fixtures.model_in(state.new(1), layout)
  let m = Model(..m, menu: Some(menu_model.new(None)))
  assert exit(m) == Ok(MenuMsg(NewGame))
}

pub fn menu_with_a_run_continues_it_test() {
  use layout <- list.each(fixtures.layouts)
  let run = state.new(1)
  let m =
    Model(
      ..fixtures.model_in(run, layout),
      menu: Some(menu_model.new(Some(run))),
    )
  assert exit(m) == Ok(MenuMsg(ContinueRun))
}

pub fn hangar_starts_a_run_test() {
  use layout <- list.each(fixtures.layouts)
  let m = fixtures.model_in(state.new(1), layout)
  let m = Model(..m, hangar: Some(hangar_for(profile.new())))
  assert exit(m) == Ok(HangarMsg(StartRun))
}

pub fn map_offers_each_choice_in_the_dock_test() {
  use layout <- list.each(fixtures.layouts)
  let run = state.new(1)
  let s = screens.current(fixtures.model_in(run, layout))
  assert list.map(s.dock.exits, fn(e) { e.1 })
    == list.map(state.choices(run), fn(n) { MapMsg(Go(n.id)) })
}

pub fn before_a_battle_enter_fights_test() {
  use layout <- list.each(fixtures.layouts)
  assert exit(fixtures.model_in(fixtures.at_battle(), layout))
    == Ok(BattleMsg(Fight))
}

pub fn a_battle_in_progress_has_no_dock_test() {
  use layout <- list.each(fixtures.layouts)
  let run = fixtures.at_battle()
  let m = fixtures.model_in(run, layout)
  let #(combat, _) =
    battle_update.update(
      m.combat,
      run,
      Fight,
      Env(now: 0, seed: 1, brain_seed: 2),
    )
  let assert Some(_) = combat.battle
  assert !ui.has_dock(screens.current(Model(..m, combat:)))
}

pub fn the_report_continues_test() {
  use layout <- list.each(fixtures.layouts)
  let m = fixtures.model_in(state.new(1), layout)
  let m = Model(..m, combat: Combat(..m.combat, report: Some(report())))
  assert exit(m) == Ok(BattleMsg(Continue))
}

pub fn enter_leaves_the_report_test() {
  use layout <- list.each(fixtures.layouts)
  let m = fixtures.model_in(state.new(1), layout)
  let m = Model(..m, combat: Combat(..m.combat, report: Some(report())))
  let #(after, _) = update.update(m, KeyDown("Enter"))
  assert after.combat.report == None
}

pub fn shop_and_workshop_leave_test() {
  use layout <- list.each(fixtures.layouts)
  assert exit(fixtures.model_in(fixtures.at(map.RepairShop), layout))
    == Ok(GarageMsg(Leave))
  assert exit(fixtures.model_in(fixtures.at(map.Workshop), layout))
    == Ok(GarageMsg(Leave))
}

pub fn reset_asks_first_then_starts_a_new_player_test() {
  use layout <- list.each(fixtures.layouts)
  let run = state.new(1)
  let rich = profile.Profile(..profile.new(), data: 500)
  let m =
    Model(
      ..fixtures.model_in(run, layout),
      profile: rich,
      menu: Some(menu_model.new(Some(run))),
    )
  let #(asking, _) = update.update(m, MenuMsg(AskReset))
  // Erasing is the dock's one exit; Back is an action.
  assert exit(asking) == Ok(MenuMsg(ResetGame))
  let #(back, _) = update.update(asking, MenuMsg(CancelReset))
  assert exit(back) == Ok(MenuMsg(ContinueRun))
  let #(reset, _) = update.update(asking, MenuMsg(ResetGame))
  assert reset.profile == profile.new()
  assert reset.menu == None
  assert exit(reset) == Ok(HangarMsg(StartRun))
}
