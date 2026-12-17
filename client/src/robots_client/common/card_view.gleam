//// A card drawn as a box: name, value, cost, what it does, tags. Its color
//// says its role: red attacks, blue defences, green buffs, grey specials.
//// Used on the battle table and in the garage.

import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import robots/rules/card.{type Card}
import robots/rules/scale.{type Scale}

/// The energy of whoever owns the card, for its charge bar: what they have
/// now, how fast it grows (per second) and the most they can hold.
pub type Charge {
  Charge(available: Float, rate: Float, cap: Float)
}

/// A card on the battle table: its owner's energy, for the charge bar, and
/// whether it would hit anything if played now. A card that wouldn't is
/// hatched and its bar says NO TARGET.
pub type OnTable {
  OnTable(charge: Charge, targeted: Bool)
}

pub type Role {
  Attack
  Defence
  Buff
  Special
}

/// What a card does, from its target (tags are descriptive only).
pub fn role(c: Card) -> Role {
  case c.target {
    card.OpponentHp | card.Launch(_) | card.Scrap | card.Ready(..) -> Attack
    card.Opponent(_) | card.Both(_) -> Defence
    card.Self(_) | card.Opportunity(..) | card.Recharge -> Buff
    card.Burn(_) | card.NoEffect | card.OwnHp | card.Copy(_) -> Special
  }
}

fn role_class(role: Role) -> String {
  case role {
    Attack -> "attack"
    Defence -> "defence"
    Buff -> "buff"
    Special -> "special"
  }
}

fn role_name(role: Role) -> String {
  case role {
    Attack -> "ATTACK"
    Defence -> "DEFENCE"
    Buff -> "BUFF"
    Special -> "SPECIAL"
  }
}

/// A card. `current` is its value now (on the table it may be raised or
/// lowered; elsewhere pass `c.value`). `key` labels it ("1" for the key
/// that plays it); `dim` greys it out (can't afford it); `on_click` makes
/// it a button. `table` (in battle) adds a bar that fills as the owner's
/// energy builds up toward the card's cost.
pub fn view(
  s: Scale,
  c: Card,
  current current: Int,
  key key: Option(String),
  dim dim: Bool,
  on_click on_click: Option(msg),
  table table: Option(OnTable),
) -> Element(msg) {
  let role = role(c)
  let classes =
    classes("cardbox " <> role_class(role), dim, on_click)
    <> case table {
      Some(OnTable(targeted: False, ..)) -> " notarget"
      _ -> ""
    }
  let extras =
    list.flatten([
      case card.has_trait(c, card.Once) {
        True -> ["once"]
        False -> []
      },
      case card.growth(c) {
        Ok(#(_, cap)) -> ["grows to " <> int.to_string(scale.value(s, cap))]
        Error(Nil) -> []
      },
      synergy_text(s, c),
    ])
  html.div([attribute.class(classes), ..events(on_click)], [
    html.div([attribute.class("cardhead")], [
      html.span([attribute.class("cardrole")], [
        element.text(case key {
          Some(k) -> "[" <> k <> "] " <> role_name(role)
          None -> role_name(role)
        }),
      ]),
      html.span([attribute.class("cardcost")], [
        element.text("⚡" <> int.to_string(scale.cost(s, c.cost))),
      ]),
    ]),
    html.div([attribute.class("cardname clamp2")], [element.text(c.name)]),
    html.div([attribute.class(value_class(c))], [
      element.text(value_line(s, c, current)),
    ]),
    html.div([attribute.class("cardtarget clamp2")], [
      element.text(target_text(c)),
    ]),
    html.div([attribute.class("cardtags")], [
      element.text(
        string.join(detail_tags(c), " · ")
        <> case extras {
          [] -> ""
          _ -> "\n" <> string.join(extras, " · ")
        },
      ),
    ]),
    ..case table {
      Some(t) -> [charge_bar(c.cost, t)]
      None -> []
    }
  ])
}

/// A small card for a narrow screen: its key, cost, name, value, what it
/// hits and the charge bar; its color gives its role, and tags are left out.
pub fn mini(
  s: Scale,
  c: Card,
  current current: Int,
  key key: String,
  dim dim: Bool,
  on_click on_click: Option(msg),
  table table: OnTable,
) -> Element(msg) {
  let classes =
    classes("cardbox mini " <> role_class(role(c)), dim, on_click)
    <> case table.targeted {
      True -> ""
      False -> " notarget"
    }
  html.div([attribute.class(classes), ..events(on_click)], [
    html.div([attribute.class("cardhead")], [
      html.span([attribute.class("cardrole")], [element.text(key)]),
      html.span([attribute.class("cardcost")], [
        element.text("⚡" <> int.to_string(scale.cost(s, c.cost))),
      ]),
    ]),
    html.div([attribute.class("cardname clamp2")], [element.text(c.name)]),
    html.div([attribute.class(value_class(c))], [
      element.text(value_line(s, c, current)),
    ]),
    html.div([attribute.class("cardtarget clamp2")], [
      // A pack or combo says what it adds: more useful than "hits the foe".
      element.text(case synergy_text(s, c) {
        [first, ..] -> first
        [] -> target_text(c)
      }),
    ]),
    charge_bar(c.cost, table),
  ])
}

/// A card with no number says what it does in words, in a smaller font that
/// can take two lines.
fn value_class(c: Card) -> String {
  case c.target {
    card.Launch(_) | card.Burn(_) | card.NoEffect | card.Copy(_) ->
      "cardvalue words"
    _ -> "cardvalue"
  }
}

/// The value now, with the printed one if it differs: "9 (8)"; or what the
/// card does if it has no value.
fn value_line(s: Scale, c: Card, current: Int) -> String {
  let shown = scale.value(s, current)
  let printed = scale.value(s, c.value)
  case c.target {
    card.Launch(drone) -> "launches a " <> string.lowercase(drone.name)
    card.Burn(_) -> "burns a card at 0"
    card.NoEffect -> "does nothing"
    card.Copy(_) -> "copies a card"
    // Energy, in the units costs are shown in: "⚡12 (⚡4)".
    card.Recharge -> {
      let now = scale.cost(s, current)
      let base = scale.cost(s, c.value)
      "⚡"
      <> int.to_string(now)
      <> case now == base {
        True -> ""
        False -> " (⚡" <> int.to_string(base) <> ")"
      }
    }
    _ if shown == printed -> int.to_string(shown)
    _ -> int.to_string(shown) <> " (" <> int.to_string(printed) <> ")"
  }
}

fn classes(base: String, dim: Bool, on_click: Option(msg)) -> String {
  base
  <> case dim {
    True -> " dim"
    False -> ""
  }
  <> case on_click {
    Some(_) -> " clickable"
    None -> ""
  }
}

fn events(on_click: Option(msg)) -> List(attribute.Attribute(msg)) {
  case on_click {
    Some(msg) -> [event.on_click(msg)]
    None -> []
  }
}

/// A bar filling toward the card's cost, and how long until it's full; or,
/// if the card would hit nothing now, NO TARGET over an empty bar.
fn charge_bar(cost: Int, table: OnTable) -> Element(msg) {
  let ch = table.charge
  let cost = int.to_float(cost)
  let fraction = case cost >. 0.0 {
    True -> float.min(1.0, ch.available /. cost)
    False -> 1.0
  }
  let ready = fraction >=. 1.0
  let label = case table.targeted, ready, cost >. ch.cap, ch.rate >. 0.0 {
    False, _, _, _ -> "NO TARGET"
    True, True, _, _ -> "ready"
    True, False, True, _ -> "can't hold enough"
    True, False, False, False -> "not charging"
    True, False, False, True -> {
      let tenths =
        float.ceiling({ cost -. ch.available } /. ch.rate *. 10.0)
        |> float.truncate
      int.to_string(tenths / 10) <> "." <> int.to_string(tenths % 10) <> "s"
    }
  }
  let percent = float.truncate(fraction *. 100.0)
  html.div([attribute.class("charge")], [
    html.div(
      [
        attribute.class(case ready {
          True -> "chargefill ready"
          False -> "chargefill"
        }),
        attribute.style("width", int.to_string(percent) <> "%"),
      ],
      [],
    ),
    html.span([attribute.class("chargelabel")], [element.text(label)]),
  ])
}

/// A card with a note under it, e.g. what its attribute does; `good`
/// colours it green, else red.
pub fn noted(card: Element(msg), note: String, good: Bool) -> Element(msg) {
  html.div([attribute.class("noted")], [
    card,
    html.div(
      [
        attribute.class(case good {
          True -> "cardnote good"
          False -> "cardnote bad"
        }),
      ],
      [element.text(note)],
    ),
  ])
}

/// What changed from card `from` to card `to`: "value 8 → 9 · ⚡8 → 6"
/// (only what changed; "no change" if nothing did).
pub fn change_text(s: Scale, from: Card, to: Card) -> String {
  let value = #(scale.value(s, from.value), scale.value(s, to.value))
  let cost = #(scale.cost(s, from.cost), scale.cost(s, to.cost))
  let shows_value = case from.target {
    card.Launch(_) | card.Burn(_) | card.NoEffect | card.Copy(_) -> False
    _ -> True
  }
  let parts =
    list.flatten([
      case shows_value && value.0 != value.1 {
        True -> [
          "value " <> int.to_string(value.0) <> " → " <> int.to_string(value.1),
        ]
        False -> []
      },
      case cost.0 != cost.1 {
        True -> ["⚡" <> int.to_string(cost.0) <> " → " <> int.to_string(cost.1)]
        False -> []
      },
    ])
  case parts {
    [] -> "no change"
    _ -> string.join(parts, " · ")
  }
}

/// A row of cards that wraps.
pub fn row(cards: List(Element(msg))) -> Element(msg) {
  html.div([attribute.class("cards")], cards)
}

/// "hits the foe", "lowers one foe attack (melee)", ...
pub fn target_text(c: Card) -> String {
  case c.target {
    card.OpponentHp -> "hits the foe"
    card.Opponent(scope) -> "lowers " <> scope_text(scope, "foe")
    card.Self(scope) -> "raises " <> scope_text(scope, "own")
    card.Both(scope) -> "lowers " <> scope_text(scope, "every")
    card.Burn(_) -> "foe card at 0 burns"
    card.NoEffect -> "takes a slot until played"
    card.Launch(_) -> "it strikes later"
    card.OwnHp -> "hits your own robot"
    card.Copy(scope) -> "copies " <> scope_text(scope, "foe")
    card.Ready(strike:, ..) ->
      "readies a " <> string.lowercase(strike.name) <> ", played once"
    card.Opportunity(open:, closed:, ..) ->
      target_text(open)
      <> case closed {
        Some(instead) ->
          "; else "
          <> same_verb_dropped(target_text(open), target_text(instead))
          <> " by "
          <> int.to_string(scale.value(scale.default(), instead.value))
        None -> ""
      }
    card.Scrap -> "fires one of your cards: + its cost"
    card.Recharge -> "gives you energy"
  }
}

/// "raises one own attack" after "raises all own attacks" reads as "one own
/// attack".
fn same_verb_dropped(first: String, second: String) -> String {
  case string.split_once(first, " "), string.split_once(second, " ") {
    Ok(#(verb, _)), Ok(#(other, rest)) if verb == other -> rest
    _, _ -> second
  }
}

/// What a card's opening, life cost, pack, count or combo adds: "4 per foe
/// melee attack", "+3 per other melee attack", "4 × own attacks",
/// "combo 1 · next step +3".
pub fn synergy_text(s: Scale, c: Card) -> List(String) {
  let pack = case card.pack(c) {
    Ok(#(tags, bonus)) -> [
      "+"
      <> int.to_string(scale.value(s, bonus))
      <> " per "
      <> string.drop_start(scope_text(card.One(tags), "other"), 4),
    ]
    Error(Nil) -> []
  }
  let chain = case card.chain(c) {
    Ok(#(_, step, bonus)) if bonus > 0 -> [
      "combo "
      <> int.to_string(step)
      <> " · next step +"
      <> int.to_string(scale.value(s, bonus)),
    ]
    Ok(#(_, step, _)) -> ["combo " <> int.to_string(step) <> " · finisher"]
    Error(Nil) -> []
  }
  // Berserk: "4 × own attacks"; a capacitor: "⚡4 × own capacitors".
  let per = case card.per(c) {
    Ok(tags) -> {
      let counted = case list.contains(tags, card.Attack) {
        True -> string.drop_start(scope_text(card.All(tags), "own"), 4)
        False ->
          "own " <> string.join(list.map(tags, card.tag_name), " ") <> "s"
      }
      case c.target {
        card.Recharge -> [
          "⚡" <> int.to_string(scale.cost(s, c.value)) <> " × " <> counted,
        ]
        _ -> [int.to_string(scale.value(s, c.value)) <> " × " <> counted]
      }
    }
    Error(Nil) -> []
  }
  // Core lance: "also costs 9 HP".
  let life = case card.life_cost(c) {
    0 -> []
    hp -> ["also costs " <> int.to_string(scale.value(s, hp)) <> " HP"]
  }
  // En garde: "4 per foe melee attack"; Scan: "16 if no foe shield card up".
  let opening = case c.target {
    card.Ready(opening:, ..) | card.Opportunity(opening:, ..) -> [
      int.to_string(scale.value(s, c.value)) <> opening_text(opening),
    ]
    _ -> []
  }
  list.flatten([opening, life, pack, per, chain])
}

/// "one foe melee attack", "all own attacks", "one foe drone".
/// " per foe melee attack", " if no foe shield card up"
fn opening_text(opening: card.Opening) -> String {
  case opening {
    card.Each(tags) ->
      " per " <> string.drop_start(scope_text(card.One(tags), "foe"), 4)
    card.NoneOf(tags) ->
      " if no "
      <> string.drop_start(scope_text(card.One(tags), "foe"), 4)
      <> " up"
  }
}

fn scope_text(scope: card.Scope, whose: String) -> String {
  let #(all, tags) = case scope {
    card.One(tags) -> #(False, tags)
    card.All(tags) -> #(True, tags)
  }
  let noun = case list.contains(tags, card.Attack), tags {
    True, _ -> "attack"
    False, [card.Drone] -> "drone"
    False, _ -> "card"
  }
  let qualifiers =
    tags
    |> list.filter(fn(t) {
      t != card.Attack && !{ noun == "drone" && t == card.Drone }
    })
    |> list.map(card.tag_name)
  let count = case all {
    True -> "all "
    False -> "one "
  }
  let plural = case all {
    True -> "s"
    False -> ""
  }
  count <> string.join([whose, ..qualifiers], " ") <> " " <> noun <> plural
}

/// Tags other than the role ones (the color shows the role).
fn detail_tags(c: Card) -> List(String) {
  c.tags
  |> list.filter(fn(t) {
    t != card.Attack && t != card.Defence && t != card.Buff
  })
  |> list.map(card.tag_name)
}
