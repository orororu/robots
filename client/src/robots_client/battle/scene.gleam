//// What the battle board shows, worked out from the game: both fighters,
//// their cards with what each would hit if played now, and the log. Plain
//// data; the boards (`battle/board/wide`, `battle/board/narrow`) only draw
//// it, so they share every rule about what's shown.

import gleam/int
import gleam/list
import gleam/string
import robots/construction/part
import robots/rules/amount
import robots/rules/card.{type Card}
import robots/rules/energy
import robots/rules/game.{type Combatant, type Game}
import robots/rules/scale.{type Scale}
import robots_client/common/card_view.{
  type Charge, type OnTable, Charge, OnTable,
}

pub type Scene {
  /// `log` is newest first.
  Scene(foe: Fighter, you: Fighter, log: List(String))
}

pub type Fighter {
  Fighter(
    name: String,
    chassis: String,
    hp: Meter,
    energy: Meter,
    deck: Int,
    discard: Int,
    /// Its parts, the body left out.
    parts: List(String),
    /// The robots waiting to come in after it.
    next: List(String),
    cards: List(Slot),
  )
}

/// A bar: its value and maximum, raw (for the bar's length) and as shown.
pub type Meter {
  Meter(value: Float, max: Float, shown: Int, shown_max: Int)
}

/// A card on the table.
pub type Slot {
  Slot(
    card: Card,
    current: Int,
    /// "A", "B"... for the foe's cards, "1", "2"... (its key) for yours.
    label: String,
    affordable: Bool,
    /// The charge bar, and whether the card would hit anything now.
    table: OnTable,
    aims: Aims,
  )
}

/// What a card would hit if played now. The robots: the foe's or your own
/// (a Malfunction). `slots`: one dot per table slot, in order.
pub type Aims {
  Aims(
    foe_robot: Bool,
    own_robot: Bool,
    slots: List(Dot),
    launch: Bool,
    energy: Bool,
  )
}

/// One table slot: whether the card hits the foe's card there, yours, and
/// whether it's only a maybe (one of several picked at random).
pub type Dot {
  Dot(foe: Bool, own: Bool, random: Bool)
}

pub fn of(game: Game, s: Scale, now: Int) -> Scene {
  // Current values: drones grow between plays.
  let game = game.settle(game, now)
  Scene(
    foe: fighter(game, game.P2, s, now, letter),
    you: fighter(game, game.P1, s, now, fn(i) { int.to_string(i + 1) }),
    log: list.map(game.log, describe_event(game, s, _)),
  )
}

fn fighter(
  game: Game,
  side: game.Side,
  s: Scale,
  now: Int,
  label: fn(Int) -> String,
) -> Fighter {
  let c = game.combatant_of(game, side)
  let bot = c.robot
  let available = energy.at(c.energy, now)
  Fighter(
    name: bot.name,
    chassis: bot.chassis,
    hp: Meter(
      value: int.to_float(bot.hp),
      max: int.to_float(bot.max_hp),
      shown: scale.value(s, bot.hp),
      shown_max: scale.value(s, bot.max_hp),
    ),
    energy: Meter(
      value: available,
      max: c.energy.cap,
      shown: scale.energy(s, available),
      shown_max: scale.energy(s, c.energy.cap),
    ),
    deck: list.length(c.deck),
    discard: list.length(c.discard),
    parts: bot.components
      |> list.filter(fn(p) { p.kind != part.Body })
      |> list.map(part.display_name),
    next: list.map(c.reserve, fn(r) { r.name }),
    cards: list.index_map(c.table, fn(slot, index) {
      let aims = aims(game.aims(game, side, index, now), game.config.table_size)
      let others =
        list.append(list.take(c.table, index), list.drop(c.table, index + 1))
      Slot(
        card: slot.card,
        // A pack card shows what it'd hit for now, partners counted.
        current: game.played_value(slot, others),
        label: label(index),
        affordable: amount.affords(available, slot.card.cost),
        table: OnTable(charge: charge(c, now), targeted: targeted(aims)),
        aims:,
      )
    }),
  )
}

/// Enemy cards are lettered (A, B...), so your cards can say which they'd hit.
fn letter(index: Int) -> String {
  case string.to_utf_codepoints("ABCDEFGH") |> list.drop(index) {
    [c, ..] -> string.from_utf_codepoints([c])
    [] -> int.to_string(index + 1)
  }
}

fn aims(aims: List(game.Aim), size: Int) -> Aims {
  let hits = fn(side, i) {
    list.any(aims, fn(aim) {
      case aim {
        game.AimCards(s, slots, _) -> s == side && list.contains(slots, i)
        _ -> False
      }
    })
  }
  // A random pick among several candidates is only a maybe.
  let random = fn(i) {
    list.any(aims, fn(aim) {
      case aim {
        game.AimCards(_, [_, _, ..] as slots, False) -> list.contains(slots, i)
        _ -> False
      }
    })
  }
  Aims(
    foe_robot: list.contains(aims, game.AimRobot(game.P2)),
    own_robot: list.contains(aims, game.AimRobot(game.P1)),
    slots: list.repeat(Nil, size)
      |> list.index_map(fn(_, i) {
        Dot(foe: hits(game.P2, i), own: hits(game.P1, i), random: random(i))
      }),
    launch: list.contains(aims, game.AimLaunch),
    energy: list.contains(aims, game.AimEnergy),
  )
}

/// Whether a card would do anything if played now: hit a robot, a card,
/// launch a drone, or give energy. A defence with no matching foe card, a buff with nothing
/// to raise, a burn with nothing to burn would not.
fn targeted(aims: Aims) -> Bool {
  aims.foe_robot
  || aims.own_robot
  || aims.launch
  || aims.energy
  || list.any(aims.slots, fn(dot) { dot.foe || dot.own })
}

fn charge(c: Combatant, now: Int) -> Charge {
  Charge(
    available: energy.at(c.energy, now),
    rate: c.energy.rate,
    cap: c.energy.cap,
  )
}

// THE LOG ---------------------------------------------------------------------

fn describe_event(game: Game, s: Scale, event: game.Event) -> String {
  let name = fn(side) { game.combatant_of(game, side).robot.name }
  case event {
    game.Started -> "Fight!"
    game.Destroyed(side) -> name(side) <> " is destroyed!"
    game.Entered(side: _, robot:) -> robot.name <> " enters the battle!"
    game.DroneHit(side:, drone:, damage:, destroyed:) ->
      "  → hits "
      <> name(side)
      <> "'s "
      <> drone.name
      <> " for "
      <> int.to_string(scale.value(s, damage))
      <> case destroyed {
        True -> ": destroyed!"
        False -> ""
      }
    game.Burned(side:, card: c) ->
      "  → " <> name(side) <> "'s " <> c.name <> " burns up!"
    game.Scrapped(side: _, card: c) -> "  → fired its " <> c.name
    game.Copied(side: _, card: c) -> "  → copied " <> c.name
    game.Readied(side: _, card: c) ->
      "  → readied a "
      <> c.name
      <> " worth "
      <> int.to_string(scale.value(s, c.value))
    game.DroneDestroyed(side:, drone:) ->
      "  → " <> name(side) <> "'s " <> drone.name <> " is destroyed!"
    game.Played(side:, card: c, targets:, effect:, ..) -> {
      // The amount actually changed, so wasted extra value isn't shown.
      let shown = int.to_string(scale.value(s, effect))
      name(side)
      <> " plays "
      <> c.name
      <> case c.target, targets {
        card.OpponentHp, _ -> " for " <> shown <> " damage"
        card.Launch(drone), _ -> ": launches a " <> drone.name
        card.Copy(_), 0 -> ": nothing to copy"
        card.Copy(_), _ -> ""
        card.Ready(..), 0 -> ": no opening"
        card.Ready(..), _ -> ""
        card.Opportunity(..), 0 -> ": no target"
        card.Opportunity(..), n -> ": +" <> shown <> " on " <> cards(n)
        card.Scrap, _ -> " for " <> shown <> " damage"
        card.Recharge, _ ->
          ": +" <> int.to_string(scale.cost(s, effect)) <> " energy"
        card.NoEffect, _ -> ": does nothing"
        card.OwnHp, _ -> ": " <> shown <> " damage to itself"
        card.Burn(_), 0 -> ": nothing to burn"
        card.Burn(_), _ -> ": sets a card on fire"
        _, 0 -> ": no target"
        card.Opponent(_), n -> ": -" <> shown <> " on " <> cards(n)
        card.Self(_), n -> ": +" <> shown <> " on " <> cards(n)
        card.Both(_), n ->
          ": -" <> shown <> " on " <> cards(n) <> ", both sides"
      }
    }
  }
}

fn cards(n: Int) -> String {
  case n {
    1 -> "1 card"
    _ -> int.to_string(n) <> " cards"
  }
}
