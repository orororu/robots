//// Autopilot: refit each robot for the battle ahead, as a player who sees
//// the enemy would (not before an ambush: that enemy isn't seen coming).
////
//// A build's score against the enemy team is its attack value plus, for
//// each counter card (a card that lowers the opponent's cards: a Buckler's
//// parry, a Kinetic shield, a Sweep against drones), its value times how
//// much of the enemy's threat it can touch, less `dead_share`. So a Buckler
//// scores against brawlers and costs a little against a drone carrier, and
//// a Machine gun's Sweep scores against drones. The refit swaps defence
//// parts and weapons with the spares, one move at a time, while the score
//// rises; armor and batteries stay.

import gleam/int
import gleam/list
import robots/construction/builder
import robots/construction/part.{type Component}
import robots/construction/robot
import robots/content/enemies.{type Enemy}
import robots/rules/card.{type Card, type Scope}
import robots/run/state.{type Bot, type Run}

/// The share of the enemy's threat a counter card must touch to be worth
/// its slot in the deck.
const dead_share = 0.25

/// At most this many moves per robot per battle.
const max_moves = 6

/// What the enemy team does to you: its attack cards and the drones it
/// launches, with their values.
pub type Threat {
  Threat(cards: List(#(Card, Int)), total: Int)
}

pub fn threat(foes: List(Enemy)) -> Threat {
  let cards =
    foes
    |> list.flat_map(fn(e) { robot.deck(enemies.robot(e)) })
    |> list.filter_map(fn(c) {
      case c.target {
        card.Launch(drone) -> Ok(#(drone, drone.value))
        card.OpponentHp ->
          case card.has(c, card.Attack) || card.has(c, card.Drone) {
            True -> Ok(#(c, c.value))
            False -> Error(Nil)
          }
        _ -> Error(Nil)
      }
    })
  Threat(cards:, total: list.fold(cards, 0, fn(sum, c) { sum + c.1 }))
}

/// The share of the threat (by value) a counter with this scope can touch.
fn share(threat: Threat, scope: Scope) -> Float {
  case threat.total {
    0 -> 0.0
    total -> {
      let matched =
        list.fold(threat.cards, 0, fn(sum, c) {
          case card.matches(c.0, scope.matching) {
            True -> sum + c.1
            False -> sum
          }
        })
      int.to_float(matched) /. int.to_float(total)
    }
  }
}

/// How well these parts do against the threat (see the module doc).
pub fn score(parts: List(Component), threat: Threat) -> Float {
  parts
  |> list.flat_map(part.cards)
  |> list.fold(0.0, fn(sum, c) {
    sum
    +. case c.target {
      card.OpponentHp ->
        case card.has(c, card.Attack) {
          True -> int.to_float(c.value)
          False -> 0.0
        }
      card.Launch(drone) -> int.to_float(drone.value)
      card.Opponent(scope) | card.Both(scope) ->
        int.to_float(c.value) *. { share(threat, scope) -. dead_share }
      _ -> 0.0
    }
  })
}

/// Refit every robot that can fight for the battle against `foes`.
pub fn refit(
  run: Run,
  foes: List(Enemy),
  fits: fn(Bot) -> Bool,
) -> Run {
  let threat = threat(foes)
  list.index_fold(run.robots, run, fn(run, _, r) {
    improve(run, r, threat, fits, max_moves)
  })
}

fn improve(
  run: Run,
  r: Int,
  threat: Threat,
  fits: fn(Bot) -> Bool,
  moves: Int,
) -> Run {
  let assert [bot, ..] = list.drop(run.robots, r)
  case moves > 0 && state.can_fight(bot) {
    False -> run
    True -> {
      let now = score(bot.parts, threat)
      let min_deck =
        int.min(builder.deck_size(bot.chassis, bot.parts), builder.minimum_deck)
      let best =
        candidates(run, r, bot)
        |> list.filter_map(fn(next) {
          let assert [after, ..] = list.drop(next.robots, r)
          case
            state.can_fight(after)
            && fits(after)
            && builder.deck_size(after.chassis, after.parts) >= min_deck
          {
            True -> Ok(#(next, score(after.parts, threat)))
            False -> Error(Nil)
          }
        })
        |> list.fold(#(run, now), fn(best, c) {
          case c.1 >. best.1 +. 0.5 {
            True -> c
            False -> best
          }
        })
      case best.1 >. now {
        True -> improve(best.0, r, threat, fits, moves - 1)
        False -> run
      }
    }
  }
}

/// Every single move with a defence part or a weapon: take one off, put a
/// spare on, or trade one for a spare of the same kind.
fn candidates(run: Run, r: Int, bot: Bot) -> List(Run) {
  let movable = fn(p: Component) {
    p.kind == part.Defence || p.kind == part.Weapon
  }
  let installed =
    list.index_map(bot.parts, fn(p, i) { #(i, p) })
    |> list.filter(fn(x) { movable(x.1) })
  let spares =
    list.index_map(run.parts, fn(p, j) { #(j, p) })
    |> list.filter(fn(x) { movable(x.1) })
  let off = list.map(installed, fn(x) { state.uninstall(run, r, x.0) })
  let on = list.map(spares, fn(x) { state.install(run, r, x.0) })
  let trades =
    list.flat_map(installed, fn(x) {
      spares
      |> list.filter(fn(y) { { y.1 }.kind == { x.1 }.kind })
      |> list.map(fn(y) { state.swap(run, r, x.0, y.0) })
    })
  [off, on, trades]
  |> list.flatten
  |> list.filter_map(fn(result) {
    case result {
      Ok(next) -> Ok(next)
      Error(_) -> Error(Nil)
    }
  })
}
