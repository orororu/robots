//// Every part and chassis: which cards each brings (from
//// `robots/content/cards`), its weight, HP and energy. Plain data, so
//// balancing is just editing numbers.

import robots/construction/builder.{
  type Chassis, AnyWeapon, Chassis, DroneBaysOnly,
}
import robots/construction/part.{type Component}
import robots/content/cards

/// Every component, for tests, the balance report, loot and the builder.
pub fn all() -> List(Component) {
  [
    laser(),
    saw_arm(),
    fist(),
    kinetic_shield(),
    deflector(),
    buckler(),
    phase_cloak(),
    acid_sprayer(),
    mirror_plating(),
    mimic_arm(),
    targeting_computer(),
    battle_computer(),
    rage_core(),
    capacitor_bank(),
    hydraulics(),
    ballistic_computer(),
    shield_booster(),
    gyroscope(),
    cannon(),
    machine_gun(),
    missile_rack(),
    drone_bay(),
    point_defence(),
    smoke_launcher(),
    flamethrower(),
    napalm_tank(),
    wrecking_ball(),
    gatling_array(),
    wolf_claws(),
    duelist_blade(),
    hive_bay(),
    scrap_launcher(),
    combat_servos(),
    pulse_sequencer(),
    railgun(),
    arc_welder(),
    needle_gun(),
    cell(),
    battery(),
    big_battery(),
    plasma_cell(),
    big_plasma_cell(),
    unstable_reactor(),
    servo_pack(),
    big_servo_pack(),
    plating(),
    heavy_plating(),
  ]
}

pub fn chassis() -> List(Chassis) {
  [
    frame(),
    brute(),
    tank(),
    scout(),
    mosquito(),
    juggernaut(),
    carrier(),
    hopper(),
  ]
}

// DAMAGE ----------------------------------------------------------------------
// Every part has several variants of its base card: cheaper and weaker,
// pricier and stronger. That gives decks of 16-20 cards, so a robot can't
// just repeat its single best combo.

pub fn laser() -> Component {
  part.new("Laser", part.Weapon, 3.0, [
    cards.pulse(),
    cards.laser(),
    cards.laser(),
    cards.focused_beam(),
    cards.overcharge(),
  ])
}

pub fn saw_arm() -> Component {
  part.new("Saw arm", part.Weapon, 3.0, [
    cards.nick(),
    cards.grind(),
    cards.grind(),
    cards.rip(),
    cards.shred(),
  ])
}

pub fn fist() -> Component {
  part.new("Fist", part.Weapon, 1.0, [
    cards.jab(),
    cards.punch(),
    cards.punch(),
    cards.haymaker(),
  ])
}

/// An energy cannon for a Frame's mount: two Rail shots that charge on the
/// table, and two Pulses to keep firing meanwhile.
pub fn railgun() -> Component {
  part.new("Railgun", part.Weapon, 4.0, [
    cards.pulse(),
    cards.pulse(),
    cards.rail_shot(),
    cards.rail_shot(),
  ])
}

/// Light melee that's also energy: every melee and energy buff raises it.
pub fn arc_welder() -> Component {
  part.new("Arc welder", part.Weapon, 1.5, [
    cards.spark(),
    cards.arc(),
    cards.arc(),
    cards.weld(),
  ])
}

/// The lightest gun: many cheap shots for gun buffs to land on.
pub fn needle_gun() -> Component {
  part.new("Needle gun", part.Weapon, 1.5, [
    cards.needle(),
    cards.needle(),
    cards.needle(),
    cards.volley(),
  ])
}

/// Heavy: needs a big mount (Tank) and a battery that holds 25.
pub fn cannon() -> Component {
  part.new("Cannon", part.Weapon, 6.0, [
    cards.quick_shot(),
    cards.cannon_shot(),
    cards.cannon_shot(),
    cards.heavy_shell(),
  ])
}

/// Light: fits small mounts, many cheap cards (Scout), and a Sweep against
/// drones.
pub fn machine_gun() -> Component {
  part.new("Machine gun", part.Weapon, 2.0, [
    cards.burst(),
    cards.burst(),
    cards.burst(),
    cards.long_burst(),
    cards.sweep(),
  ])
}

/// Two Missiles, each playable once per match, plus two ordinary rockets
/// for the rest of the match.
pub fn missile_rack() -> Component {
  part.new("Missile rack", part.Weapon, 3.0, [
    cards.missile(),
    cards.missile(),
    cards.micro_rocket(),
    cards.micro_rocket(),
  ])
}

/// Four drones, each launched once per match.
pub fn drone_bay() -> Component {
  let launch = cards.launch_drone()
  part.new("Drone bay", part.Weapon, 3.0, [launch, launch, launch, launch])
}

/// Flames, and Ignite to burn zeroed cards. Six cards, one more than usual:
/// with 2 Ignites (often dead) and 3 attacks it was rarely picked
/// (tournament lift 0.1-0.2).
pub fn flamethrower() -> Component {
  part.new("Flamethrower", part.Weapon, 3.0, [
    cards.scorch(),
    cards.flame(),
    cards.flame(),
    cards.blaze(),
    cards.ignite(),
    cards.ignite(),
  ])
}

/// Sticky fire for combo builds: Napalm splashes lower every enemy attack a
/// little, which leaves cards at 0 for its Ignites to burn, and a Sticky
/// gel burns hotter the longer it waits. Fewer straight attacks than a
/// Flamethrower.
pub fn napalm_tank() -> Component {
  part.new("Napalm tank", part.Weapon, 3.0, [
    cards.napalm_splash(),
    cards.napalm_splash(),
    cards.sticky_gel(),
    cards.flame(),
    cards.ignite(),
    cards.ignite(),
  ])
}

/// The Juggernaut's huge weapon: only its mount holds one. A few slow,
/// enormous blows.
pub fn wrecking_ball() -> Component {
  part.new("Wrecking ball", part.Weapon, 9.0, [
    cards.swing(),
    cards.swing(),
    cards.wrecking_blow(),
    cards.wrecking_blow(),
    cards.demolish(),
  ])
}

/// Pack guns: each burst hits harder for every other gun attack waiting on
/// the table (another Gatling's, a Machine gun's, a Kick...).
pub fn gatling_array() -> Component {
  part.new("Gatling array", part.Weapon, 3.0, [
    cards.gatling_burst(),
    cards.gatling_burst(),
    cards.gatling_burst(),
    cards.gatling_storm(),
  ])
}

/// Light pack claws: stronger with every other melee attack on the table,
/// a Brute's Rams and a Frame's Kick included. Fits a Scout's mount.
pub fn wolf_claws() -> Component {
  part.new("Wolf claws", part.Weapon, 2.0, [
    cards.claw(),
    cards.claw(),
    cards.claw(),
    cards.pounce(),
  ])
}

/// A fencer's blade: En garde readies a Riposte, stronger for every melee
/// attack on the opponent's table. Strong against brawlers, weak against guns.
pub fn duelist_blade() -> Component {
  part.new("Duelist blade", part.Weapon, 2.0, [
    cards.en_garde(),
    cards.en_garde(),
    cards.thrust(),
    cards.thrust(),
    cards.lunge(),
  ])
}

/// A swarm: smaller drones than a Drone bay's, each striking harder for
/// every other drone in the air. A Carrier's mounts take it.
pub fn hive_bay() -> Component {
  let launch = cards.launch_hive_drone()
  part.new("Hive bay", part.Weapon, 3.0, [launch, launch, launch, launch])
}

/// Fires your own table's cards: clears clutter (Dead weight, Phase lag,
/// Meltdown) for damage, or turns a cheap card into a shot.
pub fn scrap_launcher() -> Component {
  part.new("Scrap launcher", part.Weapon, 2.5, [
    cards.scrap_shot(),
    cards.scrap_shot(),
    cards.scrap_shot(),
    cards.scrap_volley(),
  ])
}

/// A boxing combo: Lead jab raises the Crosses on the table, a Cross the
/// Uppercut. Each step hits on its own too.
pub fn combat_servos() -> Component {
  part.new("Combat servos", part.Weapon, 3.0, [
    cards.lead_jab(),
    cards.lead_jab(),
    cards.cross(),
    cards.cross(),
    cards.uppercut(),
  ])
}

/// A beam combo: Target ping raises the Trace beams on the table, a Trace
/// beam the Lance.
pub fn pulse_sequencer() -> Component {
  part.new("Pulse sequencer", part.Weapon, 3.0, [
    cards.target_ping(),
    cards.target_ping(),
    cards.trace_beam(),
    cards.trace_beam(),
    cards.lance(),
  ])
}

/// The Foundry queen's weapon (boss only: it never drops): an assembly line
/// of heavy factory drones and quick rush drones. Fits a Carrier's mount.
pub fn assembly_line() -> Component {
  part.new("Assembly line", part.Weapon, 3.0, [
    cards.assemble_drone(),
    cards.assemble_drone(),
    cards.rush_order(),
    cards.rush_order(),
  ])
}

/// The Acid hydra's weapon (boss only: it never drops): five heads, each
/// biting harder for every other head on the table.
pub fn hydra_heads() -> Component {
  part.new("Hydra heads", part.Weapon, 6.0, [
    cards.hydra_bite(),
    cards.hydra_bite(),
    cards.hydra_bite(),
    cards.hydra_lunge(),
    cards.hydra_lunge(),
  ])
}

/// The Meltdown core's weapon (boss only: not in `all`, so it never drops
/// and the tournament doesn't build with it): beams fired straight from a
/// failing reactor. They hit hard for their energy, but every shot also
/// burns the robot's own HP (`card.LifeCost`), so only a very tough robot
/// can keep firing. Heavy: needs a Juggernaut's mount.
pub fn reactor_core() -> Component {
  part.new("Reactor core", part.Weapon, 6.0, [
    cards.core_flare(),
    cards.core_flare(),
    cards.core_lance(),
    cards.core_lance(),
  ])
}

/// The Compactor's weapon (boss only: not in `all`, so it never drops and
/// the tournament doesn't build with it). Two slowly growing Compresses and
/// two Shoves to keep the table moving. Heavy: needs a Tank's mount.
pub fn crusher_plate() -> Component {
  part.new("Crusher plate", part.Weapon, 5.0, [
    cards.compress(),
    cards.compress(),
    cards.shove(),
    cards.shove(),
  ])
}

/// A specialist part for melee builds fighting range builds: Smoke blinds
/// both sides' range attacks.
pub fn smoke_launcher() -> Component {
  let smoke = cards.smoke()
  part.new("Smoke launcher", part.Defence, 2.0, [smoke, smoke, smoke, smoke])
}

/// Anti-drone, as a weapon: it takes a weapon mount, so a robot gives up
/// a second gun for it. A specialist part: dead cards against builds
/// without drones, the right pick against builds that rely on them.
/// (As a defence part with Shoot downs at 30 it was free to add and
/// decided every drone fight: the Foundry queen was 0% without it.)
pub fn point_defence() -> Component {
  let shoot_down = cards.shoot_down()
  part.new("Point defence", part.Weapon, 2.0, [
    shoot_down,
    shoot_down,
    shoot_down,
    shoot_down,
  ])
}

// WEAKEN (opponent's table) ---------------------------------------------------

/// Stops projectiles and blows: lowers kinetic attacks only. Lasers pass
/// through; a Deflector stops those.
pub fn kinetic_shield() -> Component {
  part.new("Kinetic shield", part.Defence, 2.0, [
    cards.kinetic_flicker(),
    cards.kinetic_shield(),
    cards.kinetic_shield(),
    cards.kinetic_bubble(),
  ])
}

/// Bends energy beams away. A light specialist, like the Buckler for melee;
/// the Kinetic shield is the general, heavier defence.
pub fn deflector() -> Component {
  part.new("Deflector", part.Defence, 1.0, [
    cards.glance(),
    cards.deflect(),
    cards.deflect(),
    cards.turn_aside(),
  ])
}

/// Dodges every kind of attack, with the biggest dodges in the game, from a
/// light part. But two Phase lags clog the table until they're played.
pub fn phase_cloak() -> Component {
  part.new("Phase cloak", part.Defence, 1.5, [
    cards.blink(),
    cards.phase_shift(),
    cards.phase_shift(),
    cards.phase_out(),
    cards.phase_lag(),
    cards.phase_lag(),
  ])
}

/// Corrodes the opponent's shields: Corrode lowers one defence card, Acid
/// bath every one a little, and Dissolve melts a card lowered to 0 into
/// Sludge.
pub fn acid_sprayer() -> Component {
  part.new("Acid sprayer", part.Defence, 2.0, [
    cards.corrode(),
    cards.corrode(),
    cards.acid_bath(),
    cards.dissolve(),
  ])
}

/// Turns beams back: each Reflect copies the opponent's strongest energy
/// attack onto your table, at its value now, to fire once. Deflects too.
pub fn mirror_plating() -> Component {
  part.new("Mirror plating", part.Defence, 1.5, [
    cards.reflect(),
    cards.reflect(),
    cards.deflect(),
    cards.deflect(),
  ])
}

/// Learns blows: each Mimic copies the opponent's strongest melee attack
/// onto your table, at its value now, to strike once. Parries too.
pub fn mimic_arm() -> Component {
  part.new("Mimic arm", part.Defence, 1.5, [
    cards.mimic(),
    cards.mimic(),
    cards.parry(),
    cards.parry(),
  ])
}

/// A small hand shield: parries melee attacks only, so it's cheap and light
/// but useless against range builds.
pub fn buckler() -> Component {
  part.new("Buckler", part.Defence, 1.0, [
    cards.quick_parry(),
    cards.parry(),
    cards.parry(),
    cards.full_parry(),
  ])
}

/// A battle computer: Scan readies a Vulnerability exploit, a big one-shot
/// strike, whenever the opponent has no working defence card up. Otherwise
/// it makes one of your attacks a little stronger.
pub fn battle_computer() -> Component {
  part.new("Battle computer", part.Utility, 1.0, [
    cards.scan(),
    cards.scan(),
    cards.scan(),
  ])
}

/// A rage core: Berserk raises every attack on your table, the more
/// attacks there, the more each gets. Best with many weapons.
pub fn rage_core() -> Component {
  part.new("Rage core", part.Utility, 1.0, [
    cards.berserk(),
    cards.berserk(),
    cards.berserk(),
  ])
}

/// A capacitor bank: each Capacitor gives back energy, more for every
/// other capacitor on the table. Alone, a little less than it costs.
pub fn capacitor_bank() -> Component {
  part.new("Capacitor bank", part.Utility, 1.0, [
    cards.capacitor(),
    cards.capacitor(),
    cards.capacitor(),
    cards.capacitor(),
  ])
}

// STRENGTHEN (own table) ------------------------------------------------------

pub fn targeting_computer() -> Component {
  part.new("Targeting computer", part.Utility, 1.0, [
    cards.quick_lock(),
    cards.lock_on(),
    cards.lock_on(),
    cards.full_lock(),
  ])
}

/// For gun builds: raises machine gun and cannon attacks. Narrower than
/// the Targeting computer (no missiles), but its Salvo raises every gun.
pub fn ballistic_computer() -> Component {
  part.new("Ballistic computer", part.Utility, 1.0, [
    cards.quick_sight(),
    cards.sight(),
    cards.sight(),
    cards.salvo(),
  ])
}

pub fn hydraulics() -> Component {
  part.new("Hydraulics", part.Utility, 1.0, [
    cards.twitch(),
    cards.pump(),
    cards.pump(),
    cards.surge(),
  ])
}

/// Raises your own defence cards: any of them.
pub fn shield_booster() -> Component {
  part.new("Shield booster", part.Utility, 1.0, [
    cards.quick_boost(),
    cards.boost(),
    cards.boost(),
    cards.full_boost(),
  ])
}

/// Raises your own movement defences: the chassis' dodges (and Smoke).
/// Dead weight on a chassis without them (Brute, Tank).
pub fn gyroscope() -> Component {
  part.new("Gyroscope", part.Utility, 1.0, [
    cards.balance(),
    cards.steady(),
    cards.steady(),
    cards.gyro_lock(),
  ])
}

// BATTERIES (energy storage, some with buffs) -------------------------------------------------

pub fn cell() -> Component {
  part.battery("Cell", 1.0, 16, [])
}

pub fn battery() -> Component {
  part.battery("Battery", 2.0, 25, [])
}

pub fn big_battery() -> Component {
  part.battery("Big battery", 4.0, 40, [])
}

/// Energy batteries: store as much as a Battery, and raise energy attacks
/// (Laser, Drone). A little heavier for their cards.
pub fn plasma_cell() -> Component {
  part.battery("Plasma cell", 1.5, 25, [cards.quick_charge(), cards.charge()])
}

pub fn big_plasma_cell() -> Component {
  part.battery("Big plasma cell", 3.0, 40, [
    cards.quick_charge(),
    cards.charge(),
    cards.charge(),
    cards.full_charge(),
  ])
}

/// Holds more than a Big battery at less weight, and pours it into energy
/// attacks (Laser, Rail shot, Arc welder, drones). But it leaks: two
/// Meltdowns that take a table slot until played, and hurt your own robot
/// when they are.
pub fn unstable_reactor() -> Component {
  part.battery("Unstable reactor", 2.5, 50, [
    cards.overload(),
    cards.overload(),
    cards.reactor_surge(),
    cards.meltdown(),
    cards.meltdown(),
  ])
}

/// Melee batteries: raise melee attacks.
pub fn servo_pack() -> Component {
  part.battery("Servo pack", 1.5, 25, [cards.quick_torque(), cards.torque()])
}

pub fn big_servo_pack() -> Component {
  part.battery("Big servo pack", 3.0, 40, [
    cards.quick_torque(),
    cards.torque(),
    cards.torque(),
    cards.full_torque(),
  ])
}

// ARMOR (HP) ----
// HP was halved for everyone (chassis and armor) to make battles about
// twice as quick; card values stayed.--------------------------------------------------------------
// Armor adds HP and a weak Block card per 2 weight. Defence parts must beat
// armor per weight.

pub fn plating() -> Component {
  part.armor("Plating", 2.0, 20, [cards.block()])
}

pub fn heavy_plating() -> Component {
  part.armor("Heavy plating", 4.0, 40, [cards.block(), cards.block()])
}

// CHASSIS ---------------------------------------------------------------------
// Each chassis brings its own cards: mobility and identity. Most of a robot's
// HP comes from armor (Plating 20 for 2 weight): a chassis alone is fragile,
// so stripping armor for weapons is a risk.

/// All-rounder: two medium weapons, a sidestep and a kick.
pub fn frame() -> Chassis {
  Chassis(
    "Frame",
    hp: 30,
    capacity: 12.0,
    weapon_mounts: [4.0, 4.0],
    cards: [cards.sidestep(), cards.kick()],
    module_sockets: 3,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// Tough, with one medium and one small weapon. Rams rather than dodges.
pub fn brute() -> Chassis {
  Chassis(
    "Brute",
    hp: 20,
    capacity: 12.0,
    weapon_mounts: [4.0, 2.0],
    cards: [cards.ram(), cards.ram()],
    module_sockets: 3,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// One big gun and plenty of capacity. Slow: almost no mobility.
pub fn tank() -> Chassis {
  Chassis(
    "Tank",
    hp: 30,
    capacity: 16.0,
    weapon_mounts: [8.0],
    cards: [cards.brace()],
    module_sockets: 4,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// Fragile and light, four small weapons, and the best mobility: hard to hit.
pub fn scout() -> Chassis {
  Chassis(
    "Scout",
    hp: 25,
    capacity: 12.0,
    weapon_mounts: [2.0, 2.0, 2.0, 2.0],
    cards: [cards.jump(), cards.jump(), cards.dodge(), cards.dodge()],
    module_sockets: 3,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// A tiny flyer: one small weapon, very little HP and capacity, and a
/// different dodge for every kind of attack. Lasers are its weakness: only
/// Dodge works against them.
pub fn mosquito() -> Chassis {
  Chassis(
    "Mosquito",
    hp: 15,
    capacity: 7.0,
    weapon_mounts: [2.0],
    cards: [
      cards.hover(),
      cards.barrel_roll(),
      cards.barrel_roll(),
      cards.zigzag(),
      cards.dodge(),
      cards.dodge(),
    ],
    module_sockets: 3,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// Huge and slow: the toughest chassis, the most capacity, and one mount
/// big enough for a Wrecking ball. It can't get out of the way: two Dead
/// weights that do nothing but take a slot, and a feeble Stagger.
pub fn juggernaut() -> Chassis {
  Chassis(
    "Juggernaut",
    hp: 45,
    capacity: 20.0,
    weapon_mounts: [10.0],
    cards: [cards.dead_weight(), cards.dead_weight(), cards.stagger()],
    module_sockets: 4,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}

/// A drone carrier: launches drones of its own, and its two mounts only
/// take drone bays. Its drones soak the attacks it can't dodge.
pub fn carrier() -> Chassis {
  Chassis(
    "Carrier",
    hp: 25,
    capacity: 12.0,
    weapon_mounts: [3.0, 3.0],
    cards: [cards.launch_drone(), cards.launch_drone(), cards.brace()],
    module_sockets: 3,
    wear: 0,
    mounts_take: DroneBaysOnly,
  )
}

/// A spring-legged jumper: two medium mounts, and jumps that make it hard
/// to pin down. Leaps lower every attack on the table, so it closes in on
/// gunners (with Smoke, better still) and fights up close.
pub fn hopper() -> Chassis {
  Chassis(
    "Hopper",
    hp: 25,
    capacity: 12.0,
    weapon_mounts: [4.0, 4.0],
    cards: [cards.leap(), cards.leap(), cards.hop(), cards.stomp()],
    module_sockets: 3,
    wear: 0,
    mounts_take: AnyWeapon,
  )
}
