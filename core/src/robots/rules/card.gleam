//// Cards. Costs and values are whole points, the numbers players see: a
//// Laser costs 10 and hits for 10. Integers, so nothing ever rounds.
////
//// What a card does is decided by its `target` alone: damage the opponent's
//// HP, lower the opponent's table cards (weaken), raise your own (buff), or
//// lower both tables (Smoke), always by the card's current value. Tags only describe cards, so that
//// scopes like `One([Attack, Melee])` can select them.
////
//// There is no healing during a match: no target can raise HP. Robots are
//// repaired between matches (`robot.repair`).

import gleam/list
import gleam/option.{type Option}
import gleam/result
import gleam/string

pub type Tag {
  Attack
  Defence
  Buff
  Melee
  Range
  Beam
  Energy
  Kinetic
  Mobility
  Explosive
  /// Drones are not attacks: shields and attack buffs don't affect them.
  Drone
  Fire
  /// A defence card from a defence part (a shield, a cloak, Smoke): not
  /// armor's Block or a chassis' Dodge. Added by `part.new`.
  Shield
  /// A Capacitor card: it gives back more energy with others beside it.
  Capacitor
}

/// What a card affects.
pub type Target {
  /// Damage the opponent's robot.
  OpponentHp
  /// Lower cards on the opponent's table.
  Opponent(scope: Scope)
  /// Raise cards on your own table.
  Self(scope: Scope)
  /// Lower cards on both tables, yours too (Smoke blocks everyone's view).
  Both(scope: Scope)
  /// Put this drone card into the played card's table slot.
  Launch(drone: Card)
  /// Burn one opponent card that was lowered to 0: it leaves the match and
  /// this `fire` card takes its slot.
  Burn(fire: Card)
  /// Does nothing (a Fire card: it only takes up a slot).
  NoEffect
  /// Damage your own robot (a Malfunction: a deck too small to run well).
  OwnHp
  /// Copy the opponent's strongest table card matching the scope, at its
  /// current value, into the played card's slot. The copy is played once
  /// (it leaves the match after), at its own cost.
  Copy(scope: Scope)
  /// Fire another card of your own table at the opponent: it goes to the
  /// discard pile unplayed, and this card hits for its value plus that
  /// card's cost. Clutter goes first (cards that do nothing or hurt you),
  /// otherwise the cheapest card.
  Scrap
  /// Read the opponent's table and ready `strike` in the played card's
  /// slot, worth this card's value as many times as the `opening` gives
  /// (see `Opening`). The strike is played once. With no opening the slot
  /// refills as usual.
  Ready(strike: Card, opening: Opening)
  /// Read the opponent's table: with an `opening`, `open`'s effect happens
  /// at this card's value (times the openings); without one, `closed`'s
  /// effect at its own value, if there is one.
  Opportunity(opening: Opening, open: Card, closed: Option(Card))
  /// Give its owner energy: this card's value, up to the energy cap.
  Recharge
}

/// What a `Ready` card looks for on the opponent's table.
pub type Opening {
  /// Each card with all these tags: the strike is worth the value once per
  /// card (En garde: each melee attack).
  Each(matching: List(Tag))
  /// No working card (value above 0) with all these tags: the strike is
  /// worth the value once (Scan: no defence up; a shield worn to 0 doesn't
  /// count).
  NoneOf(matching: List(Tag))
}

/// Which table cards are affected.
pub type Scope {
  /// One random table card having all these tags.
  One(matching: List(Tag))
  /// Every table card having all these tags. Should have a lower value.
  All(matching: List(Tag))
}

pub type Card {
  Card(
    name: String,
    tags: List(Tag),
    cost: Int,
    value: Int,
    target: Target,
    /// Special rules, usually none.
    traits: List(Trait),
  )
}

/// Special rules a card can have.
pub type Trait {
  /// Played once per match: afterwards the card leaves the game instead of
  /// going to the discard pile. Rated above normal efficiency to make up
  /// for it.
  Once
  /// The card's value grows by `per_second` while it waits on the table, up
  /// to `cap` (drones).
  /// `per_second` is in points (1.1 = a point every 0.9 s).
  Grows(per_second: Float, cap: Int)
  /// Played, it's worth `bonus` more for each other card on its owner's
  /// table that has all the `matching` tags (guns firing together).
  Pack(matching: List(Tag), bonus: Int)
  /// Played, it's worth its value times the number of cards on its owner's
  /// table that have all the `matching` tags, itself included if it has
  /// them (Berserk: 4 for each attack; a capacitor: 4 for each capacitor).
  Per(matching: List(Tag))
  /// A step of a combo: after its own effect, it raises every card on its
  /// owner's table that is the next step (`step + 1`) of the same `chain`,
  /// by `bonus`.
  Chain(chain: String, step: Int, bonus: Int)
  /// Playing it also costs its owner this much HP (a reactor burning its
  /// own frame). It can't be played if that would destroy the robot.
  LifeCost(hp: Int)
}

/// A drone's growth, if the card has any.
pub fn growth(card: Card) -> Result(#(Float, Int), Nil) {
  list.find_map(card.traits, fn(t) {
    case t {
      Grows(per_second:, cap:) -> Ok(#(per_second, cap))
      _ -> Error(Nil)
    }
  })
}

/// A pack card's tags and bonus per partner, if it is one.
pub fn pack(card: Card) -> Result(#(List(Tag), Int), Nil) {
  list.find_map(card.traits, fn(t) {
    case t {
      Pack(matching:, bonus:) -> Ok(#(matching, bonus))
      _ -> Error(Nil)
    }
  })
}

/// The tags a card's value is multiplied by the count of, if it has any.
pub fn per(card: Card) -> Result(List(Tag), Nil) {
  list.find_map(card.traits, fn(t) {
    case t {
      Per(matching:) -> Ok(matching)
      _ -> Error(Nil)
    }
  })
}

/// A combo card's chain, step and bonus for the next step, if it is one.
pub fn chain(card: Card) -> Result(#(String, Int, Int), Nil) {
  list.find_map(card.traits, fn(t) {
    case t {
      Chain(chain:, step:, bonus:) -> Ok(#(chain, step, bonus))
      _ -> Error(Nil)
    }
  })
}

/// The HP it costs to play, besides its energy (0 for most cards).
pub fn life_cost(card: Card) -> Int {
  list.find_map(card.traits, fn(t) {
    case t {
      LifeCost(hp:) -> Ok(hp)
      _ -> Error(Nil)
    }
  })
  |> result.unwrap(0)
}

pub fn has_trait(card: Card, trait: Trait) -> Bool {
  list.contains(card.traits, trait)
}

pub fn has(card: Card, tag: Tag) -> Bool {
  list.contains(card.tags, tag)
}

pub fn matches(card: Card, required: List(Tag)) -> Bool {
  list.all(required, has(card, _))
}

pub fn tag_name(tag: Tag) -> String {
  case tag {
    Attack -> "attack"
    Defence -> "defence"
    Buff -> "buff"
    Melee -> "melee"
    Range -> "range"
    Beam -> "beam"
    Energy -> "energy"
    Kinetic -> "kinetic"
    Mobility -> "mobility"
    Explosive -> "explosive"
    Drone -> "drone"
    Fire -> "fire"
    Shield -> "shield"
    Capacitor -> "capacitor"
  }
}

pub fn tags_text(tags: List(Tag)) -> String {
  "[" <> tags |> list.map(tag_name) |> string.join(",") <> "]"
}
