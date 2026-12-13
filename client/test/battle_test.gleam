//// A robot that falls is announced in the battle and listed in the report
//// with what was lost. Battles are stepped in code, not in real time.

import fixtures
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lustre/element
import robots/construction/part
import robots/run/state.{type Run}
import robots_client/battle/model.{
  type Fall, type Report, Fall, Fight, Play, Report,
} as battle
import robots_client/battle/update.{Env, Over} as battle_update
import robots_client/battle/view
import screens_test

/// Fight the run's battle to the end: 100ms steps, playing the first
/// card each step. The report, and the first fall seen during the battle.
fn fight(run: Run) -> #(Report, Option(Fall)) {
  let #(c, _) =
    battle_update.update(
      battle.new_combat(run),
      run,
      Fight,
      Env(now: 0, seed: 1, brain_seed: 2),
    )
  step(c, run, 100, None)
}

fn step(
  c: battle.Combat,
  run: Run,
  now: Int,
  fall: Option(Fall),
) -> #(Report, Option(Fall)) {
  let assert True = now < 30 * 60 * 1000
  let #(c, outcome) =
    battle_update.update(c, run, Play(0), Env(now:, seed: 1, brain_seed: 2))
  let #(c, outcome) = case outcome {
    Over(..) -> #(c, outcome)
    _ -> battle_update.advance(c, run, now)
  }
  let fall = case fall, c.battle {
    None, Some(b) -> b.fallen
    _, _ -> fall
  }
  case outcome {
    Over(report:, ..) -> #(report, fall)
    _ -> step(c, run, now + 100, fall)
  }
}

pub fn a_fall_is_announced_in_battle_test() {
  let #(_, fall) = fight(fixtures.with_wreck(fixtures.at_battle()))
  let assert Some(Fall(robot: "Wreck", next: "Tinker", until: _)) = fall
}

pub fn the_report_lists_what_was_lost_test() {
  let run = fixtures.with_wreck(fixtures.at_battle())
  let assert [wreck, ..] = run.robots
  let #(report, _) = fight(run)
  assert list.find(report.lost, fn(e) { e.0 == "Wreck" })
    == Ok(#(
      "Wreck",
      wreck.chassis.name,
      list.map(wreck.parts, part.display_name),
    ))
}

pub fn no_fall_nothing_lost_test() {
  let #(report, fall) = fight(fixtures.at_battle())
  case report.won {
    True -> {
      assert fall == None
      assert report.lost == []
    }
    False -> Nil
  }
}

fn report_page(r: Report) -> #(String, String) {
  let s = view.view_report(r, fixtures_scale())
  #(element.to_string(element.fragment(s.body)), s.dock.note)
}

fn fixtures_scale() {
  fixtures.model(state.new(1)).scale
}

pub fn a_costly_win_says_so_test() {
  let r =
    Report(..screens_test.report(), lost: [
      #("Wreck", "Frame", ["Laser", "Buckler"]),
    ])
  let #(page, note) = report_page(r)
  assert string.contains(page, "VICTORY, AT A COST")
  assert string.contains(
    page,
    "WRECK WAS DESTROYED · lost for good: the Frame chassis, Laser, Buckler",
  )
  assert note == "Battle won, but Wreck was destroyed."
}

pub fn a_clean_win_is_a_victory_test() {
  let #(page, note) = report_page(screens_test.report())
  assert string.contains(page, "VICTORY against")
  assert !string.contains(page, "AT A COST")
  assert note == "Battle won."
}
