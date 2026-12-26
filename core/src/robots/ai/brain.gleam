//// A simple, pure AI opponent that reacts like a human.
////
//// Each step it works out what it would do right now (play a card or wait).
//// When that intent changes (a card became affordable, the opponent's play
//// changed the best answer, a new card was drawn) it waits a random
//// reaction delay, then acts if its intent is still the same. After playing,
//// the next situation is new again, so every play takes a reaction.
////
//// It can see both tables (everyone can) and rates every card on its own
//// table by *efficiency*: how much the card would achieve right now, per
//// energy spent. It plays the most efficient card, and when that card isn't
//// affordable yet it saves energy for it instead of spending on cheap filler.
//// It spends on the best affordable card only when energy is about to cap.
////
//// Cards that do nothing take table slots, so it clears them while saving:
//// but only when it can't hit the opponent instead, and Malfunctions first.

import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/order
import gleam/result
import robots/construction/robot
import robots/rules/amount
import robots/rules/card.{type Scope, All, One}
import robots/rules/energy
import robots/rules/game.{type Game, type Side, PlayCard, Running}
import robots/rules/rng.{type Seed}
import robots/rules/table.{type Slot}

/// How long it takes to react to a change, in ms (picked at random).
pub type Reaction {
  Reaction(min_ms: Int, max_ms: Int)
}

/// A human-like reaction: 0.5 to 0.8 s.
pub const human = Reaction(min_ms: 500, max_ms: 800)

pub type Brain {
  Brain(
    side: Side,
    reaction: Reaction,
    /// What it means to do (`Ok(#(slot, card))` or `Error(Nil)` = wait),
    /// as of the last change it noticed; `None` right after it played.
    intent: Option(Result(#(Int, String), Nil)),
    /// When it will act on `intent`.
    act_at: Int,
    seed: Seed,
  )
}

/// Energy this close to the cap would be wasted by waiting longer.
const nearly_full = 0.9

const finishing_blow = 10_000.0

pub fn new(side: Side, reaction reaction: Reaction, seed seed: Int) -> Brain {
  Brain(side:, reaction:, intent: None, act_at: 0, seed: rng.new(seed))
}

/// Call often (every frame or simulation step). Plays at most one card.
pub fn act(brain: Brain, state: Game, now: Int) -> #(Brain, Game) {
  case state.status {
    Running -> {
      let intent = intent(state, brain.side, now)
      case brain.intent == Some(intent), intent {
        // Something changed: react to it after a delay.
        False, _ -> {
          let #(delay, seed) = reaction_delay(brain)
          #(
            Brain(..brain, intent: Some(intent), act_at: now + delay, seed:),
            state,
          )
        }
        // Same plan as before, and the reaction time has passed.
        True, Ok(#(slot, _)) if now >= brain.act_at ->
          case game.update(state, PlayCard(brain.side, slot, now)) {
            Ok(state) -> #(Brain(..brain, intent: None), state)
            Error(_) -> #(Brain(..brain, intent: None), state)
          }
        True, _ -> #(brain, state)
      }
    }
    _ -> #(brain, state)
  }
}

/// The slot it would play now and which card is there, or `Error(Nil)`.
fn intent(state: Game, side: Side, now: Int) -> Result(#(Int, String), Nil) {
  case choose(state, side, now) {
    Ok(slot) ->
      case list.drop(game.combatant_of(state, side).table, slot) {
        [s, ..] -> Ok(#(slot, s.card.name))
        [] -> Error(Nil)
      }
    Error(Nil) -> Error(Nil)
  }
}

fn reaction_delay(brain: Brain) -> #(Int, Seed) {
  let Reaction(min_ms:, max_ms:) = brain.reaction
  let #(extra, seed) = rng.int_below(brain.seed, max_ms - min_ms + 1)
  #(min_ms + extra, seed)
}

type Choice {
  Choice(
    slot: Int,
    cost: Float,
    score: Float,
    affordable: Bool,
    /// A drone or another growing card (a Compress): never dead weight,
    /// even while it waits to grow.
    grows: Bool,
    /// Can never do anything in this match (e.g. a Parry against a robot
    /// with no melee attacks at all).
    hopeless: Bool,
    /// What playing it does to this robot (a Malfunction).
    self_damage: Float,
    /// It damages the opponent (an attack, or a drone launch).
    damage: Bool,
  )
}

/// The table slot to play now, or `Error(Nil)` to wait (save energy).
pub fn choose(state: Game, side: Side, now: Int) -> Result(Int, Nil) {
  // Read current values: drones have grown since they were placed.
  let state = game.settle(state, now)
  let me = game.combatant_of(state, side)
  let available = energy.at(me.energy, now)
  let options =
    me.table
    |> list.index_map(fn(s, slot) {
      Choice(
        slot:,
        cost: int.to_float(s.card.cost),
        score: score(state, side, s),
        affordable: amount.affords(available, s.card.cost),
        grows: table.is_drone(s) || card.growth(s.card) != Error(Nil),
        hopeless: hopeless(state, side, s.card),
        self_damage: case s.card.target {
          card.OwnHp -> int.to_float(s.value)
          _ -> 0.0
        },
        damage: case s.card.target {
          card.OpponentHp | card.Launch(_) -> True
          _ -> False
        },
      )
    })
    // A card costing more than the cap can never be paid for.
    |> list.filter(fn(o) { amount.at_least(me.energy.cap, o.cost) })
    // Never malfunction to death.
    |> list.filter(fn(o) { !{ o.self_damage >=. int.to_float(me.robot.hp) } })
    // Nor pay a life cost that destroys it, unless the card finishes the
    // opponent: taking it down too wins the game.
    |> list.filter(fn(o) {
      case list.drop(me.table, o.slot) {
        [s, ..] ->
          card.life_cost(s.card) < me.robot.hp
          || o.score >=. finishing_blow /. 2.0
        [] -> False
      }
    })
  let useful = list.filter(options, fn(o) { o.score >. 0.0 })
  let full = available >=. me.energy.cap *. nearly_full
  // Cards that do nothing now take table slots that fresh draws could use.
  // Clear one that can never matter, or one of several that can't now (one
  // is kept, in case the opponent plays something it answers) when there's
  // nothing to save for: clearing costs energy, and while saving up it
  // would keep delaying the card it saves for.
  let dead = list.filter(options, fn(o) { o.score <=. 0.0 && !o.grows })
  let clutter = case list.length(dead) >= 2 && useful == [] {
    True -> dead
    False -> list.filter(dead, fn(o) { o.hopeless })
  }
  // Malfunctions are cleared first: they never help and they hurt.
  let malfunction = fn(o: Choice) { o.self_damage >. 0.0 }
  let clear =
    cheapest(list.filter(clutter, fn(o) { o.affordable && malfunction(o) }))
    |> result.lazy_or(fn() {
      cheapest(list.filter(clutter, fn(o) { o.affordable }))
    })
  // Damage comes before cleaning: an affordable attack is played instead.
  let attack =
    useful
    |> list.filter(fn(o) { o.affordable && o.damage })
    |> most_efficient
    |> result.map(fn(o) { o.slot })
  case most_efficient(useful), full {
    // The best card is affordable: play it.
    Ok(best), _ if best.affordable -> Ok(best.slot)
    // While saving up (or with nothing useful) there's clutter to clear:
    // hit the opponent if possible, else clean.
    _, _ if clear != Error(Nil) -> result.or(attack, clear)
    // Energy is about to be wasted: spend it on the best thing we can afford,
    // or clear a dead slot.
    _, True ->
      case most_efficient(list.filter(useful, fn(o) { o.affordable })) {
        Ok(o) -> Ok(o.slot)
        // A growing card is never dead weight: let it keep growing.
        // Malfunctions go first.
        Error(Nil) ->
          cheapest(
            list.filter(options, fn(o) {
              o.affordable && !o.grows && malfunction(o)
            }),
          )
          |> result.lazy_or(fn() {
            cheapest(list.filter(options, fn(o) { o.affordable && !o.grows }))
          })
      }
    // Save up for the best card.
    _, False -> Error(Nil)
  }
}

fn efficiency(o: Choice) -> Float {
  case o.cost >. 0.0 {
    True -> o.score /. o.cost
    False -> o.score *. 10.0
  }
}

fn most_efficient(options: List(Choice)) -> Result(Choice, Nil) {
  list.max(options, fn(a, b) {
    case float.compare(efficiency(a), efficiency(b)) {
      order.Eq -> float.compare(a.score, b.score)
      other -> other
    }
  })
}

fn cheapest(options: List(Choice)) -> Result(Int, Nil) {
  case list.max(options, fn(a, b) { float.compare(b.cost, a.cost) }) {
    Ok(o) -> Ok(o.slot)
    Error(Nil) -> Error(Nil)
  }
}

/// Roughly "how much value this card delivers right now".
fn score(state: Game, side: Side, slot: Slot) -> Float {
  let me = game.combatant_of(state, side)
  let others = without(me.table, slot)
  // A pack card counts its partners; a combo card, what it raises.
  let slot = table.Slot(..slot, value: game.played_value(slot, others))
  let combo = case card.chain(slot.card) {
    Ok(#(_, _, bonus)) ->
      int.to_float(bonus * list.length(game.next_steps(others, slot.card)))
    Error(Nil) -> 0.0
  }
  // HP paid to play it counts against it: half a point per HP.
  let life = int.to_float(card.life_cost(slot.card)) *. life_weight
  effect_score(state, side, slot, others) +. combo -. life
}

/// How much a point of HP paid as a life cost weighs against a card's
/// effect.
const life_weight = 0.5

/// The table without one copy of `slot`.
fn without(table: List(Slot), slot: Slot) -> List(Slot) {
  case table {
    [] -> []
    [first, ..rest] if first == slot -> rest
    [first, ..rest] -> [first, ..without(rest, slot)]
  }
}

fn effect_score(
  state: Game,
  side: Side,
  slot: Slot,
  others: List(Slot),
) -> Float {
  let foe = game.combatant_of(state, game.other(side))
  let me = game.combatant_of(state, side)
  let foe_drones = list.filter(foe.table, table.is_drone)
  case slot.card.target {
    // Worth the copy it makes: an attack of theirs, for us.
    card.Copy(scope) ->
      case game.copy_target(foe.table, scope) {
        Ok(i) ->
          case list.drop(foe.table, i) {
            [target, ..] -> int.to_float(target.value)
            [] -> 0.0
          }
        Error(Nil) -> 0.0
      }
    // Worth the strike it readies.
    card.Ready(opening:, ..) ->
      int.to_float(slot.value * game.openings(foe.table, opening))
    // Worth what it does: its open effect, or its closed one.
    card.Opportunity(..) ->
      case game.opportunity(slot, foe.table) {
        Ok(effect) -> score(state, side, effect)
        Error(Nil) -> 0.0
      }
    // Worth its shot (and the card it fires adds its cost), minus what the
    // fired card would have done.
    card.Scrap ->
      case game.scrap_target(others) {
        Ok(i) ->
          case list.drop(others, i) {
            [loaded, ..] -> {
              // A buff or another Scrap is counted at its value: scoring it
              // would score this Scrap again (a buff is worth what it adds
              // to it), and never end.
              let lost = case loaded.card.target {
                card.Scrap | card.Self(_) -> int.to_float(loaded.value)
                _ -> score(state, side, loaded)
              }
              int.to_float(slot.value + loaded.card.cost) -. lost
            }
            [] -> int.to_float(slot.value)
          }
        Error(Nil) -> int.to_float(slot.value)
      }
    card.OpponentHp ->
      case still_growing(slot), foe_drones {
        // A growing card waits until fully grown: growth is what it's for
        // (a bigger strike, and a drone soaks more meanwhile). It's fired
        // early when it would win the match, or once it's worth its cost
        // when the opponent has a card on the table that would knock it
        // down (a Sweep, a Shoot down). One only somewhere in their deck
        // isn't a reason: firing at once gave up half of every drone.
        True, [] if slot.value >= foe.robot.hp -> finishing_blow
        True, _ ->
          case
            slot.value >= slot.card.cost
            && can_lower(foe.table, slot.card)
          {
            True -> int.to_float(slot.value)
            False -> 0.0
          }
        // Their drones soak up attacks: expect to hit one of them.
        False, [_, ..] ->
          scope_score(foe_drones, All([card.Drone]), fn(d) {
            int.to_float(int.min(d.value, slot.value))
          })
          /. int.to_float(list.length(foe_drones))
        False, [] if slot.value >= foe.robot.hp -> finishing_blow
        False, [] -> int.to_float(slot.value)
      }
    // Worth what the drone will grow into.
    card.Launch(drone) ->
      case card.growth(drone) {
        Ok(#(_, cap)) -> int.to_float(cap)
        Error(Nil) -> int.to_float(drone.value)
      }
    card.Opponent(scope) ->
      scope_score(foe.table, scope, fn(target) {
        int.to_float(
          target.value
          - game.lowered(target, slot.value, state.config.defence_floor),
        )
      })
    // Worth how much more the raised card would achieve now: raising a
    // defence that has nothing to lower is worth nothing.
    card.Self(scope) ->
      scope_score(me.table, scope, fn(target) {
        score(
          state,
          side,
          table.Slot(..target, value: target.value + slot.value),
        )
        -. score(state, side, target)
      })
    // Worth the card it destroys for the rest of the match.
    card.Burn(_) -> {
      let burnable =
        list.filter(foe.table, table.burnable)
        |> list.map(fn(s) { int.to_float(s.card.value) })
      case burnable {
        [] -> 0.0
        _ -> float.sum(burnable) /. int.to_float(list.length(burnable))
      }
    }
    card.NoEffect -> 0.0
    // Worth the energy it nets: a lone capacitor gives back less than it
    // costs, so it's only played to clear the slot.
    card.Recharge -> int.to_float(slot.value - slot.card.cost)
    // Only ever played to clear the slot.
    card.OwnHp -> 0.0
    // Worth what it takes off their cards, minus what it takes off ours.
    card.Both(scope) -> {
      let cut = fn(target: Slot) {
        int.to_float(
          target.value
          - game.lowered(target, slot.value, state.config.defence_floor),
        )
      }
      scope_score(foe.table, scope, cut) -. scope_score(me.table, scope, cut)
    }
  }
}

/// A card with no possible target in this match: a defence against cards
/// the opponent doesn't have, or a buff for cards this robot doesn't have.
fn hopeless(state: Game, side: Side, c: card.Card) -> Bool {
  let pool = fn(s: Side) {
    let cards = robot.deck(game.combatant_of(state, s).robot)
    // Drones are launched by cards, so they are possible targets too.
    let drones =
      list.filter_map(cards, fn(c) {
        case c.target {
          card.Launch(drone) -> Ok(drone)
          _ -> Error(Nil)
        }
      })
    list.append(cards, drones)
  }
  let none_match = fn(s: Side, scope: Scope) {
    let tags = case scope {
      All(tags) | One(tags) -> tags
    }
    !list.any(pool(s), fn(target) { card.matches(target, tags) })
  }
  case c.target {
    card.Opponent(scope) -> none_match(game.other(side), scope)
    card.Self(scope) -> none_match(side, scope)
    card.Both(scope) ->
      none_match(game.other(side), scope) && none_match(side, scope)
    // A Malfunction never helps: clear it as soon as it's cheap to.
    card.OwnHp -> True
    _ -> False
  }
}

/// Whether a card on `table` could lower `target`.
fn can_lower(table: List(Slot), target: card.Card) -> Bool {
  list.any(table, fn(s) {
    case s.card.target {
      card.Opponent(All(tags))
      | card.Opponent(One(tags))
      | card.Both(All(tags))
      | card.Both(One(tags)) -> card.matches(target, tags)
      _ -> False
    }
  })
}

/// A drone that hasn't reached its cap yet is better left to grow.
fn still_growing(slot: Slot) -> Bool {
  case card.growth(slot.card) {
    Ok(#(_, cap)) -> slot.value < cap
    Error(Nil) -> False
  }
}

/// Total effect for `All`, expected (average) effect for `One`.
fn scope_score(
  targets: List(Slot),
  scope: Scope,
  effect: fn(Slot) -> Float,
) -> Float {
  let gains = case scope {
    All(tags) | One(tags) ->
      targets
      |> list.filter(fn(s) { card.matches(s.card, tags) })
      |> list.map(effect)
      |> list.filter(fn(gain) { gain >. 0.0 })
  }
  let total = float.sum(gains)
  case scope, gains {
    One(_), [_, ..] -> total /. int.to_float(list.length(gains))
    _, _ -> total
  }
}
