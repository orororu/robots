# Game rules: table, tags and values

Status: **draft**. Agreed ideas are in "Rules". Undecided points are in "Open questions".

## Rules

### The table

- Each side has a **table with 4 slots**.
- **There is no hidden hand.** The table replaces it completely:
  deck → table → play → discard pile.
- **The table is always full.** As soon as a card leaves the table, a new card is
  drawn from the deck into the free slot. When the deck is empty, the discard
  pile is shuffled to form a new deck.
- There is no draw timer. **Energy is the only limit** on how fast you play.
- The table is **visible to both sides**. You can always see which cards your
  opponent is able to play next.
- You **play cards from your table**. Playing a card costs energy (as today).
- Energy comes in at the same rate for everyone, but the **batteries decide
  how much it can hold** (Cell ⚡16, Battery ⚡25, Big battery ⚡40). Energy
  over the cap is lost, and a card costing more than the cap can never be
  played: a Cannon (⚡25) needs a Battery, a Wrecking ball a Big battery.
  A bigger battery lets you bank for two big cards in a row.
- **Every played card resolves once and goes to the discard pile.** Nothing
  stays in play after it resolves.

### Card values

- Every card has a **value**, a number that says how strong it is (e.g. Laser 10).
- **While a card waits on the table, its value can change:** opponent defence
  lowers it, and your own buffs raise it. A value never goes below 0.
- When a card is played, its **current** value is used.
- A card's value **resets to its printed value** when it goes to the discard pile.
- Every card also has an **energy cost**. Costlier cards have higher values.

### Points

- Amounts are **whole points** (integers): every card value and cost, pack
  and combo bonus, growth cap, robot and armor HP, wear and battery
  capacity. The numbers are the ones players see: Laser costs 10 and hits
  for 10. Adding, subtracting and multiplying by a count keeps them whole,
  so what's shown is exactly what the rules use: a hit of 16 on a robot
  with 16 HP destroys it.
- Only multipliers round, once, to the nearest point: attributes (×1.2),
  Overclocked, toughness and the defence floor. Growing cards gain a whole
  point at a time.
- **Energy** flows continuously (fractional points, ~1.7 per second); a card
  is affordable once energy reaches its cost.
- **Life cost** (`card.LifeCost`): a few cards also cost their owner HP when
  played (the Meltdown core's Core flare and Core lance). It's paid with
  the energy, and it can destroy the robot: the card still fires, then the
  robot is lost. If that shot destroys the opponent's last robot too, the
  side that fired wins (it took the other down with it). The AI pays a
  life cost that destroys it only for such a finishing blow, and counts
  each HP as half a point against the card's effect.
- A **display scale** (`rules/scale.gleam`, default 1) can still multiply
  the shown numbers; it never changes the balance.
- Balance formulas (efficiency goals, prices) are written for **relative**
  amounts: 10 points = 1.0 (`efficiency.relative`).

### Tags

- Every card has **one or more tags** describing what it is,
  e.g. Laser = `[attack, beam, energy]`, Deflect = `[defence, energy]`.
- Tags are **not necessarily visible** to players. Some may be hidden, to be
  decided later.
- Tags only **describe** cards. They don't decide what a card does; its
  **target** does (below). Tags matter because targets select cards by tag.

### Target and scope

Every card has a **target**. It either damages the opponent's HP, or affects
table cards: on the `opponent` side it **lowers** them by the card's current
value, and on the `self` side it **raises** them by it. A table **scope** says
which cards:

  - `one(tags)`: one random table card that has all these tags.
  - `all(tags)`: every table card that has all these tags. Should have a lower value.

| Target | Effect | Example |
|---|---|---|
| `opponent(hp)` | damage the opponent | Laser, Punch |
| `opponent(one(tags))` | lower one opponent card | Parry `one[attack,melee]`, Kinetic shield `one[attack,kinetic]` |
| `opponent(all(tags))` | lower all matching opponent cards | Jump `all[attack,melee]` |
| `self(one(tags))` | raise one of your cards | Lock on `one[attack,range]` |
| `self(all(tags))` | raise all your matching cards | Full charge `all[attack,energy]` |
| `both(scope)` | lower matching cards on **both** tables, yours too | Smoke `all[attack,range]` |
| `burn(fire)` | burn one opponent card at 0: it leaves the match, Fire takes its slot | Ignite |

The `attack`, `defence` and `buff` tags are just names for common kinds of
cards. A card tagged `defence` usually targets `opponent(one(...))`, but the
target is what counts.

### Synergies

Some cards depend on the rest of their owner's table:

- **Pack** (Gatling array, Wolf claws, Hive bay): played, the card is worth a
  bonus more **for each other card on its table** with the pack's tags
  (other kinetic attacks, other melee attacks, other drones). The card shows
  its value with partners counted.
- **Count** (Rage core, Capacitor bank): played, the card's value is
  **multiplied by the number of matching cards on its table** (itself
  included if it matches). Berserk, value 4 × own attacks, raises every
  attack on its table: with 1 attack it gives +4, with 2 each gets +8, with
  3 each gets +12. Worth it only with several weapons. Capacitor, ⚡4 × own
  capacitors, **gives energy**: ⚡4 alone (a little less than its ⚡5 cost),
  ⚡8 with another capacitor on the table, ⚡12 with two. Energy never goes
  above the cap.
- **Combo** (Combat servos, Pulse sequencer): steps 1 → 2 → 3. Each step does
  its own effect, then **raises the next step's cards on the table** by its
  bonus. Play them in order.
- **Copy** (Reflect on Mirror plating, Mimic on Mimic arm): copies the
  opponent's strongest energy (or melee) attack **at its current value** into
  the slot it frees. The copy is played once; the opponent keeps its card.
- **Ready** (En garde on the Duelist blade): readies a Riposte in the slot
  it frees, worth En garde's value **for each melee attack** on the
  opponent's table (parries don't count). The Riposte is played once. With
  no melee attack there, the slot refills as usual.
- **Opportunity** (Scan on the Battle computer): if the opponent has **no
  working shield card** on the table, it raises **every attack on your
  table** by its value. A shield card is a defence card from a defence part
  (Buckler, Kinetic shield, Deflector, Phase cloak, Smoke launcher, ...);
  armor's Block and chassis cards like Dodge don't count, nor a shield worn
  to 0. With a shield up, Scan raises one of your attacks instead.
- **Scrap** (Scrap launcher): fires another card of its own table at the
  opponent: **clutter first** (Dead weight, Phase lag, Meltdown, Fire),
  otherwise the cheapest card. It goes to the discard pile unplayed, and the
  shot adds its cost to the damage.

### Defence is played before the attack

- Defence can't react to an attack that has already been played; by then the
  damage is done.
- Instead, you **watch the opponent's table** and weaken their attack cards
  **before** they play them. This is the core real-time tension: do I spend energy
  now to weaken their Laser, or save it for my own attack?

### No discarding

- There is **no discard action**. You can't throw cards away to dig through
  your deck for a better one.
- To clear a slot you must **play the card**, paying its full energy cost, even
  if its value is 0 and it does nothing. This makes clearing a slot expensive
  on purpose.
- So lowering an enemy card to 0 hurts twice: its attack is gone, and the
  opponent must waste energy to get rid of it.

### Targeting

- Targets are chosen **automatically**. The player never picks one.
- Which cards a defence affects depends on its **type and tags** compared with
  the cards on the opponent's table.
- When a card affects only one card and several match, the target is picked
  **at random**. The seeded RNG in the game state makes the pick reproducible
  for tests and replays.
- A card with **no matching target can still be played**. It simply does nothing
  (e.g. Parry when the opponent has no `melee` cards). Its energy is spent and
  it goes to the discard pile as usual.

Every defence has a value. **Defences that affect several cards have a lower
value** than single-target ones:

| Defence | Targets on the opponent's table | Value (example) |
|---|---|---|
| **Parry** | **One** random `melee` attack card | high, e.g. 8 |
| **Jump** | **All** `melee` attack cards | low, e.g. 3 |
| **Kinetic shield** | One random `kinetic` attack card | e.g. 13 |

**Each defence part blocks one kind of damage**, so every weapon has a
counter and no defence stops everything:

| Defence part | Blocks | Weapons it counters |
|---|---|---|
| Kinetic shield | `kinetic` attacks | Cannon, Machine gun, Fist, Kick, Ram |
| Deflector | `energy` attacks | Laser |
| Buckler | `melee` attacks | Saw arm, Fist, Kick, Ram |
| Smoke launcher | `range` attacks, both tables | Cannon, Machine gun, Missiles |
| Point defence | drones | Drone bay (Machine gun's Sweep, weaker) |

Missiles have no counter but Smoke. Making the Kinetic shield kinetic-only
(it used to block any attack) cut tournament stalemates from ~4% to ~3%.

`range` means projectiles. The Laser is a `beam`, not `range`: Smoke doesn't
block it and a Targeting computer (`[attack, range]`) doesn't aim it. That
gives it an edge over kinetic weapons; only the Deflector stops it.

### Example

> The opponent's table shows **Laser** `[attack, beam, energy]`, value **10**.
> Before they can play it, I play **Deflect** `[defence, energy]`, value **9**.
> The Laser on their table drops to **1** (10 − 9), and my Deflect goes to my
> discard pile, freeing a slot that is immediately refilled from my deck.
> If they play the Laser now, it deals only 1 damage.

### Defaults for now

These are placeholders so the game can be built and played. Each can change
after playtesting:

- **Extra value is wasted.** Turn aside 13 against Laser 10 leaves the Laser
  at 0, and the extra 3 does nothing.
- **Defensive stalls (known, not fixed yet):** two decks that are mostly
  defence wear each other's attacks to 0, and ~10% of build-tournament matches
  hit the 15-minute limit. Revisit once there are more card types and rules.
  Options: AI opponents avoid too-defensive builds (players may still use
  them), or a **defence floor** (`Config.defence_floor`, 0 = off): defence
  can't lower a card below a share of its printed value. A 25% floor cut
  stalls to ~2% and kept the starters at 49%.
- **Defence lowers whatever its scope's tags select.** Targeting is by tags
  only; the engine has no attack-only rule. Most defences select `attack`
  cards, Shoot down selects `drone` cards, and a defence selecting
  `defence` cards (an acid that corrodes shields, see docs/LEVELS.md) would
  work too.
- **Buffs raise one random matching card** on your own table. No maximum value.
- **All tags are visible** for now.
- The old robot **Shield, Repair and Charge effects are removed**. Robot HP stays.
- **No healing during a match.** Robots are repaired only between matches.
  Repair cards made matches stall: they out-healed cheap attacks, and 22% of
  build-tournament matches hit the 15-minute limit (3% without them).
- A deck with fewer than 4 cards leaves table slots empty (robots need 16).
- **Traits** are special rules on a card. `Once`: playable once per match;
  afterwards the card leaves the game instead of going to the discard pile.
  Example: **Missile** (Missile rack: 2 Missiles, cost 18, 40 damage, plus 2
  ordinary Micro rockets). Once cards are rated ×1.6 above their role's goal.
  At 15/30 the rack lost to a Laser in the same builds (58% vs 69%): two
  early shots, then only weak rockets for the rest of the match.
- **Drones.** A Drone bay (weapon) has 4 `Launch drone` cards (each once
  per match) and nothing else. A robot whose only weapon is a Drone bay runs
  out of attacks and may stall; that's allowed: not every build has to be
  able to beat every enemy. Launching puts a **Drone** card into the same table slot. It
  **grows** while it waits (15 → 30 over 15 s) and you play it to **strike**
  for its current value; then it's gone. Launch costs 14, the strike only 1:
  the drone is paid for at launch.
  - Launches are outside the efficiency band (a drone also soaks attacks);
    their cost is tuned by the tournament. The meta flips sharply between
    13 and 14: at 13 or less drone builds fill the whole top 9 (Frame:
    Hydraulics, Drone bay ×2 wins ~100%); at 14 Tank + Cannon leads (90%),
    drone builds follow (82–83%), and most top builds carry Point defence.
  - Tagging drones `melee` so a Buckler could parry them was tried and
    rolled back: it had unexpected consequences, and Parry (9) barely
    delays a drone that regrows to 30.
  - While you have drones, **the opponent's attacks hit a random drone
    instead of your robot**; damage beyond the drone's value is lost. A drone
    at 0 is destroyed and its slot refills from the deck.
  - Drones are tagged `drone`, not `attack`: shields and attack buffs don't
    affect them. Buffs or defences targeting `[drone]` can.
  - **Point defence** (a defence part: weight 2, no weapon mount): 4 Shoot
    down, each destroying one drone, even fully grown (lowers it by 30, cost 3).
  - It's a **specialist part**: dead cards against builds without drones,
    the right pick against builds with them. `gleam run -m counter_check`
    swaps a Kinetic shield for it in 60 builds: against drone builds ~18% →
    51–62% (better in 50–55 of 60), against other builds ~48% → 34–38%.
  - **Narrow counters** (cards that only affect drones) are outside the
    efficiency band; they're balanced by matchups. At cost 5–10, or with 2
    Intercepts against Missiles instead of Shoot downs, Point defence was no
    better than a Kinetic shield even against drones: its dead cards clogged
    the table, and Missiles are fired before they can be intercepted.
  - It replaced a Flak gun weapon: no one gave up a weapon mount for it, and
    against drones it was no better than a Laser.
- **Combos: the Flamethrower** (weapon, weight 3): Scorch 6/5, Flame ×2 8/7,
  Blaze 13/15 (all tagged `fire`) and 2 **Ignite** (cost 4).
  - Ignite burns one opponent card that a defence has lowered to 0: the card
    **leaves the match**, and a **Fire** card takes its slot. Fire does
    nothing, costs as much to clear as the burnt card (at least 5), and
    leaves the match when played. Without a zeroed card, Ignite does nothing.
  - So the combo is: zero an attack with a defence, then burn it. Burning
    destroys the card without making its dead slot cheaper to clear.
  - Tuning (tournament lift, 1 = average): 3 attacks + 2 Ignites at cost 8
    with a 5-cost Fire: 0.1–0.2. Fire costing as much as the burnt card,
    a 4th attack (Blaze), Ignite at cost 4: 0.9. Removing Scorch (5 cards
    instead of 6): 0.6.
  - No defence blocks `fire` yet, except the chassis' general cards.
- **Smoke.** A Smoke launcher (defence part, weight 2) has 4 Smoke cards
  (cost 6, value 16): each lowers **every range attack on both tables**,
  yours too. A specialist part for melee builds against range builds, and
  the answer to Tank + Cannon.
  - Against the top 3 Tank + Cannon builds, the best melee builds win 4–8%
    without Smoke; with it, 42–50% at value 13 and 100% at value 20.
  - `counter_check`, melee builds swapping a Kinetic shield for it: against
    range-only builds 56–66% → 66–71%; against other builds 55–62% → 40–50%.
  - Smoke doesn't touch drones, so stronger Smoke pushes the meta from Tank +
    Cannon toward drone builds: at value 20 no Cannon build made the top 9.
  - Smoke is outside the efficiency band (it hurts both sides; its worth
    depends on the matchup). The AI scores it as what it takes off the
    opponent's cards minus what it takes off its own.
  - Values are timed like energy: a slot remembers when its value was last
    set, and the game settles growth at each play (`game.settle`).
  - The AI waits until a drone is fully grown before striking (unless the
    strike would win the match). A slower drone (start 5, +0.5/s) was almost
    always shot down before striking. If the opponent carries cards that can
    lower it (a Compress against shields and dodges), it strikes as soon as
    it's worth its cost instead: waiting, it kept being knocked back down.
  - The AI clears cards that can't do anything now (several dead cards)
    only when it isn't saving up for a card: the Compactor used to spend all
    its energy clearing idle shields and never afforded its Compress.

## Balance principles

- **Pace:** about **one move every 4 seconds** per player. Humans can't play
  several moves per second, so energy income, not reaction speed, limits play.
  Rule of thumb: energy rate × 4 s ≈ average card cost.
- **Match length:** about **2 minutes** (~30 moves per player).
- **Bigger cards are more efficient**, in every role. Big cards are riskier:
  they wait longer on the table, attract defence, and cost more to clear once
  zeroed. Without a reward nobody would play them.
- **Defence and buffs beat attacks of the same cost**, by a margin that
  **grows with cost**. Cheap ones get no margin, so fast small defences can't
  stall the round. Big ones always outclass attacks of the same cost, so no
  attack is ever big enough to beat defence, and builds aren't glass cannons.
- Target value per cost (`robots/balance/efficiency.gleam`):
  `1.0 + 0.5 × (cost − 1) + bonus × max(0, cost − 0.5)`, with bonus 0 for
  damage, 0.6 for weaken (defence) and 0.4 for strengthen (buffs). Cards hitting
  `all(...)` are rated as if they hit 2 cards. A test checks every component card
  against its goal (±0.1). Costs here are relative (10 points = 1.0).

  | Cost (shown) | 5 | 6 | 8 | 10 | 16 |
  |---|---|---|---|---|---|
  | Damage | 0.75 | 0.80 | 0.90 | 1.00 | 1.30 |
  | Weaken | 0.75 | 0.86 | 1.08 | 1.30 | 1.96 |
  | Strengthen | 0.75 | 0.84 | 1.02 | 1.20 | 1.74 |

- **Robots should play differently.** Variety of builds, robots assembled from
  components that each add several cards, is the main attraction (to be designed).
- **Measure with the balance report:** `cd core && gleam run -m balance` plays
  AI-vs-AI matches (both seatings) and shows win rates, match length, seconds
  per move, and what each card actually achieves per cost.
- Small numbers matter: changing one robot's HP from 100 to 110 moved its win
  rate from 31% to 62%. Change one thing at a time and rerun the report.

## Open questions

1. **Hidden tags:** which tags are hidden, and can they be revealed (e.g. a
   scanner card)?
2. **Multi-target buffs:** should they exist, with a lower value like Jump?
3. **Counters:** players will own several robots and pick one before a
   fight, so a build only needs to be good against some opponents. The
   tournament plays random opponents, so it undervalues counters; check a
   counter against its targets instead (`counter_check`). Design rule: the
   best all-round build should lose to some specialized build. Counters so
   far: Point defence (drones), Smoke (range, including Tank + Cannon).
   Drone builds now top the tournament (Frame: Hydraulics, Drone bay ×2,
   92%); their counter is Point defence.
4. **Missile counter:** Intercept didn't work, since the AI fires a Missile as
   soon as it can afford it. A counter would need to act on launch (e.g. a
   passive part) or on the rack's other cards.

## Implementation

These rules are implemented in `core/src/robots/`:

- `rules/card.gleam`: tags, `Target` (side) and `Scope` (hp / one / all), `cost` and `value` in points.
- `rules/table.gleam`: table slots with current values, and automatic `one`/`all` targeting (`affect`).
- `rules/game.gleam`: playing a card, resolving it, discarding it, and refilling the slot.
- `rules/scale.gleam`: the display scale (default 1: points as they are).
- `content/cards.gleam`: every card; `content/components.gleam`: every part and chassis, built from those cards; `content/starters.gleam`: the starter robots.
- `balance/efficiency.gleam`: card roles and their value-per-cost bands.
- `balance/simulation.gleam` and `core/dev/balance.gleam`: AI-vs-AI matches and the balance report.

`core/test/simulation_test.gleam` fails on stalemates and prints a warning when
match length, pace or win rate drift from the targets.
