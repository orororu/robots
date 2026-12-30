//// Every card in the game, one function each. Components
//// (`robots/content/components`) and chassis are built from these, so a new
//// weapon can be a new combination of existing cards.
////
//// Costs and values are whole points, as players see them (Laser: cost 10,
//// value 10). Every card must fit its efficiency band in
//// `robots/balance/efficiency` (bigger cards more efficient; defence and
//// buffs ahead of attacks of the same cost), unless noted. Values follow the
//// bands, so a variant 20% cheaper is about 30% weaker. A test checks every
//// card of `components.all()`; `gleam run -m balance` shows each card's goal.

import gleam/option.{Some}
import robots/rules/card.{
  type Card, type Scope, type Tag, All, Attack, Beam, Buff, Card, Defence, Drone,
  Energy, Explosive, Fire, Kinetic, Melee, Mobility, One, Opponent, OpponentHp,
  Range, Self, Shield,
}

// SHORTHANDS ------------------------------------------------------------------
// The tags `attack`, `defence` and `buff` are descriptive only: what a card
// does comes from its target.

/// Damages the opponent's HP.
pub fn attack(name: String, tags: List(Tag), cost: Int, value: Int) -> Card {
  Card(
    name:,
    tags: [Attack, ..tags],
    cost:,
    value:,
    target: OpponentHp,
    traits: [],
  )
}

/// Lowers cards on the opponent's table.
pub fn defence(
  name: String,
  tags: List(Tag),
  cost: Int,
  value: Int,
  scope: Scope,
) -> Card {
  Card(
    name:,
    tags: [Defence, ..tags],
    cost:,
    value:,
    target: Opponent(scope),
    traits: [],
  )
}

/// Raises cards on your own table.
pub fn buff(
  name: String,
  tags: List(Tag),
  cost: Int,
  value: Int,
  scope: Scope,
) -> Card {
  Card(
    name:,
    tags: [Buff, ..tags],
    cost:,
    value:,
    target: Self(scope),
    traits: [],
  )
}

// BEAM (Laser) ----------------------------------------------------------------
// Energy attacks: a Deflector counters them. Beams, not range (projectile)
// attacks, so Smoke doesn't block them and a Targeting computer doesn't aim
// them.

pub fn pulse() -> Card {
  attack("Pulse", [Beam, Energy], 8, 7)
}

pub fn laser() -> Card {
  attack("Laser", [Beam, Energy], 10, 10)
}

pub fn focused_beam() -> Card {
  attack("Focused beam", [Beam, Energy], 13, 15)
}

pub fn overcharge() -> Card {
  attack("Overcharge", [Beam, Energy], 16, 21)
}

// RAILGUN --------------------------------------------------------------------

/// An energy cannon shot that charges on the table: 12 when drawn, growing
/// to 30 over 15 s (display scale). Rated by its full value, like a drone:
/// at 30 it's a Cannon shot, from a lighter part that fits a Frame's mount.
/// Lowered by a Deflector, it keeps growing from there.
pub fn rail_shot() -> Card {
  Card(..attack("Rail shot", [Beam, Energy], 20, 12), traits: [
    card.Grows(per_second: 1.2, cap: 30),
  ])
}

// ARC WELDER (melee and energy) ----------------------------------------------
// Both melee and energy: raised by Servo packs and Hydraulics as well as
// Plasma cells, and lowered by Bucklers as well as Deflectors.

pub fn spark() -> Card {
  attack("Spark", [Melee, Energy], 5, 4)
}

pub fn arc() -> Card {
  attack("Arc", [Melee, Energy], 7, 6)
}

pub fn weld() -> Card {
  attack("Weld", [Melee, Energy], 10, 10)
}

// NEEDLE GUN (light, many cheap shots) ----------------------------------------
// Cheap gun cards: Targeting and Ballistic computers have a target on the
// table more often, and a Salvo raises several at once.

pub fn needle() -> Card {
  attack("Needle", [Range, Kinetic], 4, 3)
}

pub fn volley() -> Card {
  attack("Volley", [Range, Kinetic], 7, 6)
}

// MELEE (Saw arm, Fist) -------------------------------------------------------

pub fn nick() -> Card {
  attack("Nick", [Melee], 6, 5)
}

pub fn grind() -> Card {
  attack("Grind", [Melee], 8, 7)
}

pub fn rip() -> Card {
  attack("Rip", [Melee], 11, 12)
}

pub fn shred() -> Card {
  attack("Shred", [Melee], 15, 19)
}

pub fn jab() -> Card {
  attack("Jab", [Melee, Kinetic], 5, 4)
}

pub fn punch() -> Card {
  attack("Punch", [Melee, Kinetic], 6, 5)
}

pub fn haymaker() -> Card {
  attack("Haymaker", [Melee, Kinetic], 9, 9)
}

// DUELIST BLADE -----------------------------------------------------------------
// A fencer's answer to brawlers: En garde readies a Riposte worth its value
// for every melee attack on the opponent's table (their parries don't
// count). Against a gunner it does nothing but free its slot.

pub fn en_garde() -> Card {
  Card(
    name: "En garde",
    tags: [Melee],
    cost: 4,
    value: 4,
    target: card.Ready(strike: riposte(), opening: card.Each([Attack, Melee])),
    traits: [],
  )
}

/// En garde's strike. Its value is set when it's readied.
pub fn riposte() -> Card {
  attack("Riposte", [Melee], 5, 0)
}

pub fn thrust() -> Card {
  attack("Thrust", [Melee], 6, 5)
}

pub fn lunge() -> Card {
  attack("Lunge", [Melee], 11, 12)
}

// BATTLE COMPUTER -------------------------------------------------------------
// Scan reads the opponent's table: with no working shield card up (a card
// of a defence part; armor and chassis cards don't count, nor one worn to
// 0), it powers up every attack on your table. Otherwise it calibrates:
// one attack, by more.

pub fn scan() -> Card {
  Card(
    name: "Scan",
    tags: [Buff],
    cost: 4,
    value: 16,
    target: card.Opportunity(
      opening: card.NoneOf([Shield]),
      open: exploit(),
      closed: Some(calibrate()),
    ),
    traits: [],
  )
}

/// Scan's open effect: every attack on your table, by Scan's value.
pub fn exploit() -> Card {
  buff("Exploit", [], 0, 0, All([Attack]))
}

/// What Scan does with no opening.
pub fn calibrate() -> Card {
  buff("Calibrate", [], 0, 7, One([Attack]))
}

// BERSERK (Rage core) ------------------------------------------------------------
// Raises every attack on your table, more for each attack there: with one
// attack it's small, with three each gets three times as much.

pub fn berserk() -> Card {
  Card(..buff("Berserk", [], 5, 4, All([Attack])), traits: [
    card.Per(matching: [Attack]),
  ])
}

// CAPACITOR (Capacitor bank) -------------------------------------------------------
// Gives energy back: a lone one a little less than it costs, but each
// capacitor beside it adds as much again (two give back twice, three three
// times).

pub fn capacitor() -> Card {
  Card(
    name: "Capacitor",
    tags: [card.Capacitor],
    cost: 5,
    value: 4,
    target: card.Recharge,
    traits: [card.Per(matching: [card.Capacitor])],
  )
}

// RANGE (Cannon, Machine gun, Missile rack) -----------------------------------

pub fn quick_shot() -> Card {
  attack("Quick shot", [Range, Kinetic], 15, 19)
}

pub fn cannon_shot() -> Card {
  attack("Cannon shot", [Range, Kinetic], 20, 30)
}

pub fn heavy_shell() -> Card {
  attack("Heavy shell", [Range, Kinetic], 25, 44)
}

pub fn burst() -> Card {
  attack("Burst", [Range, Kinetic], 5, 4)
}

pub fn long_burst() -> Card {
  attack("Long burst", [Range, Kinetic], 8, 7)
}

/// Sprays the air: destroys a drone, even fully grown (a Shoot down only
/// knocks one down by 15). Outside the band (a counter). It used to only halve a
/// grown drone (15).
pub fn sweep() -> Card {
  defence("Sweep", [Range, Kinetic], 5, 30, One([Drone]))
}

/// Playable once per match and much stronger than a normal attack. At 15/30
/// the rack lost to a Laser in the same builds (58% vs 69%): two early
/// shots, then only weak rockets.
pub fn missile() -> Card {
  Card(..attack("Missile", [Range, Explosive], 18, 40), traits: [card.Once])
}

pub fn micro_rocket() -> Card {
  attack("Micro rocket", [Range, Explosive], 7, 6)
}

// DRONES (Drone bay) ----------------------------------------------------------

/// The drone a Drone bay launches. It grows while it waits on the table
/// (15 to 30 over 15 s). Play it to strike for its
/// current value. Meanwhile the opponent's attacks hit it instead of your
/// robot. A slower start (5, +0.5/s) got drones shot down before they
/// could strike.
pub fn drone() -> Card {
  Card(
    name: "Drone",
    tags: [Drone, Energy],
    // Nearly free to strike: the drone was paid for at launch.
    cost: 1,
    value: 15,
    target: OpponentHp,
    traits: [card.Once, card.Grows(per_second: 1.0, cap: 30)],
  )
}

pub fn launch_drone() -> Card {
  Card(
    name: "Launch drone",
    // Not tagged Drone: only a launched drone soaks attacks.
    tags: [],
    cost: 14,
    value: 0,
    target: card.Launch(drone()),
    traits: [card.Once],
  )
}

// ASSEMBLY LINE (the Foundry queen's weapon, boss only) --------------------------
// Unlike a Drone bay's launches, the line's orders aren't Once: they go to
// the discard pile and come back, so the factory keeps producing all match.
// With Once launches, shooting down her 6 drones left the queen harmless.

/// A heavy factory drone: slow to build up, then it hits very hard (20 to
/// 45 over about 20 s).
pub fn factory_drone() -> Card {
  Card(
    name: "Factory drone",
    tags: [Drone, Energy],
    cost: 1,
    value: 20,
    target: OpponentHp,
    traits: [card.Once, card.Grows(per_second: 1.2, cap: 45)],
  )
}

pub fn assemble_drone() -> Card {
  Card(
    name: "Assemble drone",
    tags: [],
    cost: 18,
    value: 0,
    target: card.Launch(factory_drone()),
    traits: [],
  )
}

/// A cheap, quick drone off the line: it strikes small, but at once.
pub fn rush_drone() -> Card {
  Card(
    name: "Rush drone",
    tags: [Drone, Energy],
    cost: 1,
    value: 10,
    target: OpponentHp,
    traits: [card.Once, card.Grows(per_second: 1.0, cap: 15)],
  )
}

pub fn rush_order() -> Card {
  Card(
    name: "Rush order",
    tags: [],
    cost: 8,
    value: 0,
    target: card.Launch(rush_drone()),
    traits: [],
  )
}

// CRUSHER PLATE (the Compactor's weapon, boss only) ----------------------------

/// The Compactor's slow, devastating blow. It grows while it waits on the
/// table (5 to 50 over about 40 s, at display scale), like a drone, but it's
/// an ordinary melee attack: Bucklers, Kinetic shields and Jumps lower it.
/// Lowered, it keeps growing from there, so the fight is a timer the
/// opponent must keep resetting. Rated by its full value, above the damage
/// band: it's exposed to defence the whole time it grows.
pub fn compress() -> Card {
  Card(..attack("Compress", [Melee, Kinetic], 20, 5), traits: [
    card.Grows(per_second: 1.1, cap: 50),
  ])
}

pub fn shove() -> Card {
  attack("Shove", [Melee, Kinetic], 7, 6)
}

// FIRE (Flamethrower) ---------------------------------------------------------

pub fn scorch() -> Card {
  attack("Scorch", [Fire], 6, 5)
}

pub fn flame() -> Card {
  attack("Flame", [Fire], 8, 7)
}

pub fn blaze() -> Card {
  attack("Blaze", [Fire], 13, 15)
}

/// A combo card. Once a defence has lowered an enemy card to 0, Ignite burns
/// it: the card leaves the match and Fire takes its slot. Without a zeroed
/// card on their table, Ignite does nothing.
pub fn ignite() -> Card {
  Card(
    name: "Ignite",
    tags: [Fire],
    cost: 4,
    value: 0,
    target: card.Burn(fire()),
    traits: [],
  )
}

/// What a burnt card leaves behind: it does nothing, costs as much to clear
/// as the burnt card (at least 5), and then leaves the match.
pub fn fire() -> Card {
  Card(
    name: "Fire",
    tags: [Fire],
    cost: 5,
    value: 0,
    target: card.NoEffect,
    traits: [card.Once],
  )
}

// ACID SPRAYER -------------------------------------------------------------------
// Corrodes defence cards: a shield lowered to 0 stops nothing, and Dissolve
// melts it into Sludge.

pub fn corrode() -> Card {
  defence("Corrode", [Range], 8, 9, One([Defence]))
}

pub fn acid_bath() -> Card {
  defence("Acid bath", [Range], 10, 7, All([Defence]))
}

/// Melts one opponent card that was lowered to 0: it leaves the match and
/// Sludge takes its slot (as Ignite and Fire).
pub fn dissolve() -> Card {
  Card(
    name: "Dissolve",
    tags: [Range],
    cost: 4,
    value: 0,
    target: card.Burn(sludge()),
    traits: [],
  )
}

/// What a dissolved card leaves behind: it does nothing, costs as much to
/// clear as the card was (at least 5), then leaves the match.
pub fn sludge() -> Card {
  Card(
    name: "Sludge",
    tags: [],
    cost: 5,
    value: 0,
    target: card.NoEffect,
    traits: [card.Once],
  )
}

// HYDRA HEADS (the Acid hydra's weapon, boss only) -------------------------------
// Many heads: each bite is stronger for every other head (or blow) waiting
// on the table.

pub fn hydra_bite() -> Card {
  Card(..attack("Hydra bite", [Melee, Kinetic], 8, 7), traits: [
    card.Pack(matching: [Attack, Melee], bonus: 3),
  ])
}

pub fn hydra_lunge() -> Card {
  Card(..attack("Hydra lunge", [Melee, Kinetic], 13, 15), traits: [
    card.Pack(matching: [Attack, Melee], bonus: 4),
  ])
}

// NAPALM TANK ------------------------------------------------------------------
// Sticky fire: splashes lower every enemy attack a little, so Ignite finds
// zeroed cards to burn; and a gel that burns hotter the longer it waits.

/// Lowers every attack on the enemy's table a little.
pub fn napalm_splash() -> Card {
  defence("Napalm splash", [Fire], 8, 4, All([Attack]))
}

/// Burning gel: 4 when drawn, growing to 17 over about 20 s (display
/// scale). Rated by its full value, like a Rail shot.
pub fn sticky_gel() -> Card {
  Card(..attack("Sticky gel", [Fire], 14, 4), traits: [
    card.Grows(per_second: 0.65, cap: 17),
  ])
}

// UNSTABLE REACTOR ---------------------------------------------------------------
// A light battery that holds a lot and pours it into energy attacks, but
// it leaks: each Meltdown sits on the table taking a slot until it's
// played, and playing it hurts your own robot.

/// A big raise for one energy attack.
pub fn overload() -> Card {
  buff("Overload", [Energy], 10, 12, One([Attack, Energy]))
}

/// Raises every energy attack on the table.
pub fn reactor_surge() -> Card {
  buff("Reactor surge", [Energy], 12, 8, All([Attack, Energy]))
}

/// The Reactor core's beams (boss only): a lot of damage for their energy,
/// paid for in the robot's own HP as well.
pub fn core_flare() -> Card {
  Card(..attack("Core flare", [Beam, Energy], 8, 11), traits: [
    card.LifeCost(hp: 5),
  ])
}

pub fn core_lance() -> Card {
  Card(..attack("Core lance", [Beam, Energy], 12, 18), traits: [
    card.LifeCost(hp: 9),
  ])
}

/// The reactor flares up: 10 damage to your own robot. Cheap, so clearing
/// the slot is quick; leaving it there costs a card slot.
pub fn meltdown() -> Card {
  Card(
    name: "Meltdown",
    tags: [Energy],
    cost: 2,
    value: 10,
    target: card.OwnHp,
    traits: [],
  )
}

// PHASE CLOAK --------------------------------------------------------------------
// Slips out of phase: dodges every kind of attack (blows, shots, beams),
// with big ones a shield can't match against everything at once. But the
// cloak lags: Phase lags do nothing and take a table slot until played.

pub fn blink() -> Card {
  defence("Blink", [Energy], 8, 9, One([Attack]))
}

pub fn phase_shift() -> Card {
  defence("Phase shift", [Energy], 10, 12, One([Attack]))
}

pub fn phase_out() -> Card {
  defence("Phase out", [Energy], 12, 18, One([Attack]))
}

/// The cloak flickers: does nothing, and takes a table slot until played.
pub fn phase_lag() -> Card {
  Card(
    name: "Phase lag",
    tags: [Energy],
    cost: 4,
    value: 0,
    target: card.NoEffect,
    traits: [],
  )
}

// WRECKING BALL (the Juggernaut's weapon) -------------------------------------------
// Huge, slow melee blows: only a Juggernaut's mount holds it. Big cards are
// the most efficient, and a flat parry barely dents them.

pub fn swing() -> Card {
  attack("Swing", [Melee, Kinetic], 16, 21)
}

pub fn wrecking_blow() -> Card {
  attack("Wrecking blow", [Melee, Kinetic], 24, 41)
}

pub fn demolish() -> Card {
  attack("Demolish", [Melee, Kinetic], 30, 60)
}

// PACKS ----------------------------------------------------------------------------
// Pack cards hit harder for each partner waiting on the table with them:
// hold several, then fire. Holding takes slots, and a shield or Smoke can
// lower the whole pack.

/// A Gatling array's burst: +2 for each other gun attack (kinetic) on the
/// table.
pub fn gatling_burst() -> Card {
  Card(..attack("Gatling burst", [Range, Kinetic], 7, 4), traits: [
    card.Pack(matching: [Attack, Kinetic], bonus: 2),
  ])
}

pub fn gatling_storm() -> Card {
  Card(..attack("Gatling storm", [Range, Kinetic], 12, 10), traits: [
    card.Pack(matching: [Attack, Kinetic], bonus: 3),
  ])
}

/// Wolf claws: +2 for each other melee attack on the table (Kicks and
/// Rams count).
pub fn claw() -> Card {
  Card(..attack("Claw", [Melee], 6, 3), traits: [
    card.Pack(matching: [Attack, Melee], bonus: 2),
  ])
}

pub fn pounce() -> Card {
  Card(..attack("Pounce", [Melee], 10, 8), traits: [
    card.Pack(matching: [Attack, Melee], bonus: 2),
  ])
}

/// A Hive bay's drone: smaller than a Drone bay's, but it strikes harder
/// for each other drone in the air (10 to 20 over 10 s, +5 per drone).
pub fn hive_drone() -> Card {
  Card(
    name: "Hive drone",
    tags: [Drone, Energy],
    cost: 1,
    value: 10,
    target: OpponentHp,
    traits: [
      card.Once,
      card.Grows(per_second: 1.0, cap: 20),
      card.Pack(matching: [Drone], bonus: 5),
    ],
  )
}

pub fn launch_hive_drone() -> Card {
  Card(
    name: "Launch hive drone",
    tags: [],
    cost: 10,
    value: 0,
    target: card.Launch(hive_drone()),
    traits: [card.Once],
  )
}

// SCRAP LAUNCHER -------------------------------------------------------------------
// Fires another card from your own table: clutter first (Dead weight,
// Phase lag, Meltdown, Fire), else your cheapest card. The shot adds that
// card's cost; the card goes to the discard pile unplayed.

pub fn scrap_shot() -> Card {
  Card(..attack("Scrap shot", [Range, Kinetic], 8, 1), target: card.Scrap)
}

pub fn scrap_volley() -> Card {
  Card(..attack("Scrap volley", [Range, Kinetic], 14, 11), target: card.Scrap)
}

// REFLECTORS -------------------------------------------------------------------------
// Copy the opponent's strongest matching attack, at its value right now,
// into your table. The copy is played once, at its own cost.

pub fn reflect() -> Card {
  Card(
    name: "Reflect",
    tags: [Energy],
    cost: 6,
    value: 0,
    target: card.Copy(One([Attack, Energy])),
    traits: [],
  )
}

pub fn mimic() -> Card {
  Card(
    name: "Mimic",
    tags: [Melee],
    cost: 6,
    value: 0,
    target: card.Copy(One([Attack, Melee])),
    traits: [],
  )
}

// COMBOS ----------------------------------------------------------------------------
// Each step does its own damage, then raises the next step of its combo if
// that's on the table: play them in order.

/// Combat servos: Lead jab → Cross (+3) → Uppercut (+4).
pub fn lead_jab() -> Card {
  Card(..attack("Lead jab", [Melee, Kinetic], 6, 3), traits: [
    card.Chain(chain: "boxing", step: 1, bonus: 3),
  ])
}

pub fn cross() -> Card {
  Card(..attack("Cross", [Melee, Kinetic], 9, 7), traits: [
    card.Chain(chain: "boxing", step: 2, bonus: 4),
  ])
}

pub fn uppercut() -> Card {
  Card(..attack("Uppercut", [Melee, Kinetic], 13, 15), traits: [
    card.Chain(chain: "boxing", step: 3, bonus: 0),
  ])
}

/// Pulse sequencer: Target ping → Trace beam (+3) → Lance (+4).
pub fn target_ping() -> Card {
  Card(..attack("Target ping", [Beam, Energy], 6, 3), traits: [
    card.Chain(chain: "sequence", step: 1, bonus: 3),
  ])
}

pub fn trace_beam() -> Card {
  Card(..attack("Trace beam", [Beam, Energy], 9, 7), traits: [
    card.Chain(chain: "sequence", step: 2, bonus: 4),
  ])
}

pub fn lance() -> Card {
  Card(..attack("Lance", [Beam, Energy], 13, 15), traits: [
    card.Chain(chain: "sequence", step: 3, bonus: 0),
  ])
}

// COUNTERS (Smoke launcher, Point defence) ------------------------------------
// Outside the efficiency band; balanced by matchups (`counter_check`).

/// Lowers every range attack on *both* tables: it blinds you too.
pub fn smoke() -> Card {
  Card(
    name: "Smoke",
    tags: [Defence, Mobility],
    cost: 6,
    value: 16,
    target: card.Both(All([Attack, Range])),
    traits: [],
  )
}

/// Knocks a drone down by 15: a fresh drone falls, a grown one only
/// shrinks. Cheap (cost 3) so a dead card is cheap to clear. At 30 it
/// destroyed any drone and decided every drone fight.
pub fn shoot_down() -> Card {
  defence("Shoot down", [Range], 3, 15, One([Drone]))
}

// WEAKEN (opponent's table) ---------------------------------------------------

/// Kinetic shield cards lower kinetic attacks only (Cannon, Machine gun,
/// Fist, Kick, Ram). Lasers pass through.
pub fn kinetic_flicker() -> Card {
  defence("Kinetic flicker", [Energy], 7, 7, One([Attack, Kinetic]))
}

pub fn kinetic_shield() -> Card {
  defence("Kinetic shield", [Energy], 10, 13, One([Attack, Kinetic]))
}

pub fn kinetic_bubble() -> Card {
  defence("Kinetic bubble", [Energy], 12, 9, All([Attack, Kinetic]))
}

/// Deflector cards lower energy attacks only (the Laser).
pub fn glance() -> Card {
  defence("Glance", [Energy], 6, 5, One([Attack, Energy]))
}

pub fn deflect() -> Card {
  defence("Deflect", [Energy], 8, 9, One([Attack, Energy]))
}

pub fn turn_aside() -> Card {
  defence("Turn aside", [Energy], 10, 13, One([Attack, Energy]))
}

/// Buckler cards parry melee attacks only.
pub fn quick_parry() -> Card {
  defence("Quick parry", [Melee], 6, 5, One([Attack, Melee]))
}

pub fn parry() -> Card {
  defence("Parry", [Melee], 8, 9, One([Attack, Melee]))
}

pub fn full_parry() -> Card {
  defence("Full parry", [Melee], 10, 13, One([Attack, Melee]))
}

/// Armor's card. Below the weaken band on purpose: armor-heavy decks fill up
/// with weak cards, so armor isn't free.
pub fn block() -> Card {
  defence("Block", [Kinetic], 5, 3, One([Attack]))
}

// STRENGTHEN (own table) ------------------------------------------------------

/// Targeting computer: aims range attacks.
pub fn quick_lock() -> Card {
  buff("Quick lock", [Range], 5, 4, One([Attack, Range]))
}

pub fn lock_on() -> Card {
  buff("Lock on", [Range], 6, 5, One([Attack, Range]))
}

pub fn full_lock() -> Card {
  buff("Full lock", [Range], 10, 12, One([Attack, Range]))
}

/// Hydraulics: strengthen melee attacks.
/// Ballistic computer: guns only (machine gun, cannon; not missiles or
/// lasers), with a Salvo that raises every gun on the table at once.
pub fn quick_sight() -> Card {
  buff("Quick sight", [Range], 5, 4, One([Attack, Range, Kinetic]))
}

pub fn sight() -> Card {
  buff("Sight", [Range], 6, 5, One([Attack, Range, Kinetic]))
}

/// Raises every gun attack: best with several machine guns.
pub fn salvo() -> Card {
  buff("Salvo", [Range], 9, 5, All([Attack, Range, Kinetic]))
}

pub fn twitch() -> Card {
  buff("Twitch", [Kinetic], 5, 4, One([Attack, Melee]))
}

pub fn pump() -> Card {
  buff("Pump", [Kinetic], 6, 5, One([Attack, Melee]))
}

pub fn surge() -> Card {
  buff("Surge", [Kinetic], 10, 12, One([Attack, Melee]))
}

// BATTERY CARDS ---------------------------------------------------------------
// Batteries store energy and some also bring buffs: plasma cells for energy
// attacks (Laser, Drone), servo packs for melee.

/// Plasma cells: raise energy attacks.
pub fn quick_charge() -> Card {
  buff("Quick charge", [Energy], 5, 4, One([Attack, Energy]))
}

pub fn charge() -> Card {
  buff("Charge", [Energy], 6, 5, One([Attack, Energy]))
}

/// Raises every energy attack, so its value per card is low.
pub fn full_charge() -> Card {
  buff("Full charge", [Energy], 9, 5, All([Attack, Energy]))
}

/// Servo packs: raise melee attacks.
pub fn quick_torque() -> Card {
  buff("Quick torque", [Kinetic], 5, 4, One([Attack, Melee]))
}

pub fn torque() -> Card {
  buff("Torque", [Kinetic], 6, 5, One([Attack, Melee]))
}

pub fn full_torque() -> Card {
  buff("Full torque", [Kinetic], 9, 5, All([Attack, Melee]))
}

// DEFENSIVE BUFFS -------------------------------------------------------------
// Raise your own defence cards, so they lower more when played.

/// Shield booster: any defence.
pub fn quick_boost() -> Card {
  buff("Quick boost", [Energy], 5, 4, One([Defence]))
}

pub fn boost() -> Card {
  buff("Boost", [Energy], 6, 5, One([Defence]))
}

pub fn full_boost() -> Card {
  buff("Full boost", [Energy], 10, 12, One([Defence]))
}

/// Gyroscope: movement defences (Sidestep, Dodge, Jump, Smoke).
pub fn balance() -> Card {
  buff("Balance", [Mobility], 5, 4, One([Defence, Mobility]))
}

pub fn steady() -> Card {
  buff("Steady", [Mobility], 6, 5, One([Defence, Mobility]))
}

pub fn gyro_lock() -> Card {
  buff("Gyro lock", [Mobility], 10, 12, One([Defence, Mobility]))
}

// CHASSIS ---------------------------------------------------------------------
// Mobility and identity. They come from no part, and can be strong: the
// chassis' price pays for them.

pub fn sidestep() -> Card {
  defence("Sidestep", [Mobility], 7, 7, One([Attack]))
}

pub fn kick() -> Card {
  attack("Kick", [Melee, Kinetic], 6, 5)
}

pub fn ram() -> Card {
  attack("Ram", [Melee, Kinetic], 8, 7)
}

pub fn brace() -> Card {
  defence("Brace", [Kinetic], 6, 5, One([Attack]))
}

pub fn jump() -> Card {
  defence("Jump", [Mobility], 9, 5, All([Attack, Melee]))
}

/// Hopper moves: a spring-legged jumper. A Leap clears every attack on the
/// table, ranged and melee alike; a Hop dodges one; a Stomp lands on the
/// enemy.
pub fn leap() -> Card {
  defence("Leap", [Mobility], 11, 8, All([Attack]))
}

pub fn hop() -> Card {
  defence("Hop", [Mobility], 6, 5, One([Attack]))
}

pub fn stomp() -> Card {
  attack("Stomp", [Melee, Kinetic], 9, 9)
}

/// Mosquito moves: a flyer is hard to hit, each move against a different
/// kind of attack.
/// Rises out of reach of a melee blow.
pub fn hover() -> Card {
  defence("Hover", [Mobility], 5, 4, One([Attack, Melee]))
}

/// Rolls out of a shot's way.
pub fn barrel_roll() -> Card {
  defence("Barrel roll", [Mobility], 6, 5, One([Attack, Range]))
}

/// Weaves through every shot on the table, a little each.
pub fn zigzag() -> Card {
  defence("Zigzag", [Mobility], 8, 4, All([Attack, Range]))
}

/// Juggernaut moves: it's too slow to get out of the way.
/// The Juggernaut's bulk: does nothing, but takes a table slot until it's
/// played (cheap to clear).
pub fn dead_weight() -> Card {
  Card(
    name: "Dead weight",
    tags: [Mobility],
    cost: 3,
    value: 0,
    target: card.NoEffect,
    traits: [],
  )
}

/// A slow half-step aside: a very weak dodge.
pub fn stagger() -> Card {
  defence("Stagger", [Mobility], 4, 3, One([Attack]))
}

pub fn dodge() -> Card {
  defence("Dodge", [Mobility], 7, 7, One([Attack]))
}
