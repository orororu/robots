//// Runs and models standing where a test needs them: built directly, no
//// browser and no real-time battles.

import gleam/list
import gleam/option.{None, Some}
import gleam/string
import lustre/element.{type Element}
import robots/construction/wear
import robots/meta/profile
import robots/run/map
import robots/run/state.{type Run, Run}
import robots_client/battle/model.{type Battle, Fight} as battle
import robots_client/battle/update.{Env} as battle_update
import robots_client/common/layout.{type Layout, Narrow, Wide}
import robots_client/model.{type Model, Model}

/// A new run that walked into `event` on its first step.
pub fn at(event: map.Event) -> Run {
  let run = state.new(5)
  let assert Ok(first) = list.find(state.choices(run), fn(n) { n.row == 0 })
  let nodes =
    list.map(run.map.nodes, fn(n) {
      case n.id == first.id {
        True -> map.Node(..n, event:, hidden: False)
        False -> n
      }
    })
  let run = Run(..run, map: map.Map(..run.map, nodes:))
  let assert Ok(run) = state.go(run, first.id)
  run
}

/// A new run standing at its first battle.
pub fn at_battle() -> Run {
  let run = state.new(5)
  let assert Ok(first) =
    list.find(state.choices(run), fn(n) {
      case n.event {
        map.Battle(..) -> True
        _ -> False
      }
    })
  let assert Ok(run) = state.go(run, first.id)
  run
}

/// The run with a second robot sent in first: "Wreck", a copy of the
/// starter worn down to 2 HP (0.2 in the rules' units).
pub fn with_wreck(run: Run) -> Run {
  let assert [bot, ..] = run.robots
  let assert Ok(built) = state.build(bot)
  let #(chassis, parts) =
    wear.assign(bot.chassis, bot.parts, wear.taken(built.hp, 0.2))
  Run(
    ..run,
    robots: [state.Bot(name: "Wreck", chassis:, parts:), bot],
    truck: 2,
  )
}

/// Both views: every screen and board test runs on each.
pub const layouts = [Wide, Narrow]

/// The app's model for `run`, at time 0, on a wide screen.
pub fn model(run: Run) -> Model {
  model.new_model(run, profile.new(), None, Wide, 0)
}

/// The app's model for `run` on `layout`.
pub fn model_in(run: Run, layout: Layout) -> Model {
  Model(..model(run), layout:)
}

/// The battle at the run's node, just started at time 0.
pub fn battle(run: Run) -> Battle {
  let #(c, _) =
    battle_update.update(
      battle.new_combat(run),
      run,
      Fight,
      Env(now: 0, seed: 1, brain_seed: 2),
    )
  let assert Some(b) = c.battle
  b
}

/// Whether the rendered element contains `text`.
pub fn shows(el: Element(msg), text: String) -> Bool {
  string.contains(element.to_string(el), text)
}
