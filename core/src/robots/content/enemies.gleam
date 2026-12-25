//// The enemy roster: named enemy types for each level (see docs/RUN.md).
////
//// Each roster entry is a build. When one is met in a run (`spawn`), its
//// cards get attributes by its **condition** (see `conditions`): early on,
//// enemies are rusty, every card Broken, Damaged or Weak, so fights cost
//// the player little HP; later they roll from the level's loot chart like
//// loot does. Its name is its roster name with its most impactful
//// attribute in front, e.g. "Broken rusty brawler". Builds come from the build
//// tournament, climbing its ranking level by level: level 1 enemies score
//// about 20-30% there, level 2 about 40-50%, level 3 about 60%. Each level's
//// strong enemies are a step above its normal ones; bosses another step.
//// `gleam run -m enemies` checks each against the starter robots.

import gleam/list
import gleam/string
import robots/construction/attribute
import robots/construction/builder.{type Chassis}
import robots/construction/part.{type Component}
import robots/construction/robot.{type Robot}
import robots/content/components as c
import robots/rules/rng.{type Seed}
import robots/run/loot

pub type Enemy {
  Enemy(
    name: String,
    /// What the player sees before the battle.
    description: String,
    chassis: Chassis,
    parts: List(Component),
  )
}

pub type Level {
  Level(level: Int, enemies: List(Enemy), strong: List(Enemy), boss: Enemy)
}

pub fn robot(enemy: Enemy) -> Robot {
  let assert Ok(bot) = builder.build(enemy.name, enemy.chassis, enemy.parts)
  bot
}

/// An enemy as met in a run: attributes rolled from the level's loot chart,
/// and named after its parts.
/// How worn down enemies are, from the most (step 0) up. At each step,
/// every card gets one of these attributes (weights). Steps past the list
/// roll attributes from the level's loot chart instead. The run's map picks
/// the step from the level and how strong the enemy is.
pub fn conditions() -> List(List(#(Int, attribute.Attribute))) {
  [
    [#(8, attribute.broken()), #(2, attribute.damaged())],
    [
      #(6, attribute.broken()),
      #(3, attribute.damaged()),
      #(1, attribute.weak()),
    ],
    [
      #(2, attribute.broken()),
      #(5, attribute.damaged()),
      #(3, attribute.weak()),
    ],
    [#(2, attribute.damaged()), #(4, attribute.weak()), #(4, attribute.worn())],
  ]
}

/// Meet an enemy: roll its card attributes for its condition `step` (see
/// `conditions`) on `level`, and name it after its parts.
pub fn spawn(
  enemy: Enemy,
  level: Int,
  step: Int,
  seed: Seed,
) -> #(Enemy, Seed) {
  let chart = loot.chart(level)
  let step = step + freshness(enemy)
  let condition = list.drop(conditions(), step) |> list.first
  let #(seed, parts) =
    list.map_fold(enemy.parts, seed, fn(seed, p) {
      let #(p, seed) = case condition {
        Ok(weights) -> loot.roll_card_attributes(p, 100, weights, seed)
        Error(Nil) -> loot.roll_attributes(chart, p, seed)
      }
      #(seed, p)
    })
  let spawned = Enemy(..enemy, parts:)
  #(Enemy(..spawned, name: name(spawned)), seed)
}

/// How many condition steps fresher than usual an enemy arrives. Level
/// monsters can't win anyway, so they come less worn, to bite harder.
pub const monster_freshness = 2

pub fn freshness(enemy: Enemy) -> Int {
  case list.contains(level_monsters(), enemy.name) {
    True -> monster_freshness
    False -> 0
  }
}

/// Weak robots that fill the levels: they never win, but take some HP.
pub fn level_monsters() -> List(String) {
  ["Junk fly", "Bottle fly", "Mutant mosquito", "Spark fly"]
}

/// "Broken rusty brawler": the most impactful card attribute across all
/// parts, then the roster name. (Call it on a roster entry, not on an
/// already spawned enemy.)
pub fn name(enemy: Enemy) -> String {
  let attributes =
    enemy.parts
    |> list.flat_map(part.attached)
    |> attribute.ranked
    |> list.take(1)
  case attributes {
    [] -> enemy.name
    [top] ->
      capitalise(string.lowercase(top) <> " " <> string.lowercase(enemy.name))
    _ -> enemy.name
  }
}

fn capitalise(text: String) -> String {
  case string.pop_grapheme(text) {
    Ok(#(first, rest)) -> string.uppercase(first) <> rest
    Error(Nil) -> text
  }
}

pub fn levels() -> List(Level) {
  [
    Level(
      level: 1,
      // The Dump: broken scrap robots, melee and rattling guns.
      enemies: [
        rusty_brawler(),
        scrap_gunner(),
        rust_bucket(),
        grinder(),
        junk_fly(),
        bottle_fly(),
        welder(),
        junk_hound(),
        scrap_boxer(),
      ],
      strong: [hubcap_knight(), incinerator(), foreman(), scrap_slinger()],
      boss: compactor(),
    ),
    Level(
      level: 2,
      // Toxic waste: fire, fumes and acid.
      enemies: [
        sludge_tank(),
        firebug(),
        fume_belcher(),
        mutant_mosquito(),
        sludge_crawler(),
        acid_spitter(),
        fume_crawler(),
      ],
      strong: [barrel_lobber(), acid_knight(), burner()],
      boss: acid_hydra(),
    ),
    Level(
      level: 3,
      // The Drone factory: drones, flyers, and robots that shoot drones down.
      enemies: [
        spark_fly(),
        gun_drone(),
        hive_keeper(),
        drone_tender(),
        inspector(),
      ],
      strong: [assembly_carrier(), swarm_mother(), gunship()],
      boss: foundry_queen(),
    ),
    Level(
      level: 4,
      // The Reactor: beams, arcs, plasma and reactors.
      enemies: [
        beam_knight(),
        twin_beam(),
        hot_core(),
        sequencer(),
        railgunner(),
        flare(),
        coolant_carrier(),
        arc_smith(),
      ],
      strong: [phantom(), mirror_knight(), bulwark()],
      boss: meltdown_core(),
    ),
    Level(
      level: 5,
      // The Arsenal: heavy military.
      enemies: [hailstorm(), pincushion(), rattler(), iron_grinder(), gunship()],
      strong: [hornet(), bastion(), copycat(), warhead(), wrecker()],
      boss: siege_tank(),
    ),
  ]
}

/// The roster for a level. Levels past the last use the last one.
pub fn level(n: Int) -> Level {
  let all = levels()
  let assert Ok(last) = list.last(all)
  case list.find(all, fn(l) { l.level == n }) {
    Ok(l) -> l
    Error(Nil) -> last
  }
}

// LEVEL 1 ---------------------------------------------------------------------

pub fn rusty_brawler() -> Enemy {
  Enemy(
    "Rusty brawler",
    "A small, quick scrapper that throws punches and parries yours.",
    c.scout(),
    [
      c.fist(),
      c.buckler(),
      c.hydraulics(),
      c.servo_pack(),
      c.heavy_plating(),
      c.plating(),
    ],
  )
}

pub fn scrap_gunner() -> Enemy {
  Enemy(
    "Scrap gunner",
    "Two rattling machine guns behind a pair of bucklers.",
    c.frame(),
    [
      c.buckler(),
      c.buckler(),
      c.machine_gun(),
      c.machine_gun(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

pub fn rust_bucket() -> Enemy {
  Enemy(
    "Rust bucket",
    "A slow, heavily plated tank. One fist, a lot of parrying.",
    c.tank(),
    [
      c.fist(),
      c.buckler(),
      c.buckler(),
      c.buckler(),
      c.cell(),
      c.heavy_plating(),
      c.heavy_plating(),
      c.plating(),
    ],
  )
}

pub fn grinder() -> Enemy {
  Enemy(
    "Grinder",
    "A saw arm on a tough frame, shielded against bullets and shells.",
    c.brute(),
    [
      c.saw_arm(),
      c.kinetic_shield(),
      c.kinetic_shield(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

/// Mosquitoes are level monsters, not duelists: they never win, but every
/// one takes a bite out of your HP.
pub fn junk_fly() -> Enemy {
  Enemy(
    "Junk fly",
    "A buzzing little flyer with a machine gun. Hard to hit, easy to break.",
    c.mosquito(),
    [
      c.machine_gun(),
      c.ballistic_computer(),
      c.gyroscope(),
      c.cell(),
      c.plating(),
    ],
  )
}

pub fn bottle_fly() -> Enemy {
  Enemy(
    "Bottle fly",
    "Darts in to punch, then hovers out of reach.",
    c.mosquito(),
    [c.fist(), c.hydraulics(), c.servo_pack(), c.plating()],
  )
}

/// The Dump's boss: a garbage compactor. Its Compresses grow slowly on the
/// table and hit very hard; shields against blows (Buckler, Kinetic shield)
/// keep knocking them back down. Its own shields stop bullets and beams.
pub fn compactor() -> Enemy {
  Enemy(
    "Compactor",
    "A garbage compactor. Its crusher plate closes slowly: knock it back with shields, or be flattened.",
    c.tank(),
    [
      c.crusher_plate(),
      c.kinetic_shield(),
      c.deflector(),
      c.battery(),
      c.heavy_plating(),
      c.plating(),
    ],
  )
}

/// Burns trash, and anything parried to nothing.
pub fn incinerator() -> Enemy {
  Enemy(
    "Incinerator",
    "Burns your parried cards, and punches the rest.",
    c.brute(),
    [
      c.flamethrower(),
      c.fist(),
      c.buckler(),
      c.deflector(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

/// A level 1 strong enemy (it was the boss before the Compactor).
pub fn foreman() -> Enemy {
  Enemy(
    "Foreman",
    "The dump's foreman: a saw arm, kinetic and energy shields, heavy plating.",
    c.frame(),
    [
      c.saw_arm(),
      c.kinetic_shield(),
      c.deflector(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

/// A scrapyard dog: pack claws, each stronger with every other blow on the
/// table.
pub fn junk_hound() -> Enemy {
  Enemy(
    "Junk hound",
    "A scrapyard dog: claws that bite harder with every other blow it holds.",
    c.scout(),
    [
      c.wolf_claws(),
      c.fist(),
      c.buckler(),
      c.servo_pack(),
      c.heavy_plating(),
      c.plating(),
    ],
  )
}

/// A combo fighter: jab, cross, uppercut.
pub fn scrap_boxer() -> Enemy {
  Enemy(
    "Scrap boxer",
    "Boxes in combos: each jab sets up a harder cross, each cross an uppercut.",
    c.frame(),
    [
      c.combat_servos(),
      c.buckler(),
      c.hydraulics(),
      c.servo_pack(),
      c.heavy_plating(),
    ],
  )
}

/// Fires its own junk at you.
pub fn scrap_slinger() -> Enemy {
  Enemy(
    "Scrap slinger",
    "Loads its own cheapest cards into a scrap launcher and fires them at you.",
    c.frame(),
    [
      c.scrap_launcher(),
      c.fist(),
      c.buckler(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

// LEVEL 2 ---------------------------------------------------------------------

/// Toxic waste: sticky burning sludge.
pub fn sludge_crawler() -> Enemy {
  Enemy(
    "Sludge crawler",
    "Sprays burning napalm over your attacks, and burns what's left at 0.",
    c.brute(),
    [
      c.napalm_tank(),
      c.fist(),
      c.buckler(),
      c.deflector(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

/// Guns firing together: every gun attack on the table makes the bursts
/// hit harder.
pub fn rattler() -> Enemy {
  Enemy(
    "Rattler",
    "A Gatling array and a machine gun: it holds its guns, then fires a burst.",
    c.frame(),
    [
      c.gatling_array(),
      c.machine_gun(),
      c.kinetic_shield(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

/// Spits acid at your shields, then saws.
pub fn acid_spitter() -> Enemy {
  Enemy(
    "Acid spitter",
    "Corrodes your shields with acid, then cuts through with a saw.",
    c.frame(),
    [c.saw_arm(), c.acid_sprayer(), c.buckler(), c.cell(), c.plating()],
  )
}

/// Crawls in under fumes, burning what it can't see.
pub fn fume_crawler() -> Enemy {
  Enemy(
    "Fume crawler",
    "Crawls in under toxic fumes with a flamethrower and a fist.",
    c.brute(),
    [
      c.flamethrower(),
      c.fist(),
      c.smoke_launcher(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

/// A tank of burning sludge.
pub fn sludge_tank() -> Enemy {
  Enemy(
    "Sludge tank",
    "A tank of burning sludge on legs: napalm over your attacks, a gun and fumes.",
    c.frame(),
    [
      c.napalm_tank(),
      c.machine_gun(),
      c.smoke_launcher(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

/// Acid on your shields, a saw and fist behind its own.
pub fn acid_knight() -> Enemy {
  Enemy(
    "Acid knight",
    "Dissolves your shields with acid, then saws and lobs toxic barrels.",
    c.frame(),
    [
      c.saw_arm(),
      c.missile_rack(),
      c.acid_sprayer(),
      c.battery(),
      c.plating(),
    ],
  )
}

/// Two flamethrowers, and Ignites to burn what's zeroed.
pub fn burner() -> Enemy {
  Enemy(
    "Burner",
    "Two flamethrowers: everything it zeroes, it burns.",
    c.frame(),
    [
      c.flamethrower(),
      c.flamethrower(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

/// The Toxic waste's boss: a many-headed hydra. Its heads bite harder for
/// every other head on the table; its acid dissolves your shields.
pub fn acid_hydra() -> Enemy {
  Enemy(
    "Acid hydra",
    "A many-headed hydra: every head bites harder with the others, and its acid melts your shields.",
    c.tank(),
    [
      c.hydra_heads(),
      c.acid_sprayer(),
      c.kinetic_shield(),
      c.battery(),
      c.heavy_plating(),
    ],
  )
}

/// Learns your blows and throws them back.
pub fn copycat() -> Enemy {
  Enemy(
    "Copycat",
    "A mimic arm copies your strongest blow and hits you with it; a saw does the rest.",
    c.brute(),
    [
      c.saw_arm(),
      c.fist(),
      c.mimic_arm(),
      c.buckler(),
      c.servo_pack(),
      c.heavy_plating(),
    ],
  )
}

pub fn barrel_lobber() -> Enemy {
  Enemy(
    "Barrel lobber",
    "Hides behind deflectors and a buckler, then lobs toxic barrels (missiles).",
    c.frame(),
    [
      c.deflector(),
      c.deflector(),
      c.buckler(),
      c.missile_rack(),
      c.battery(),
      c.heavy_plating(),
    ],
  )
}

pub fn firebug() -> Enemy {
  Enemy(
    "Firebug",
    "Sets your parried cards on fire, with a machine gun on the side.",
    c.brute(),
    [
      c.deflector(),
      c.buckler(),
      c.machine_gun(),
      c.flamethrower(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

pub fn beam_knight() -> Enemy {
  Enemy(
    "Beam knight",
    "A laser and plenty of shields against both bullets and beams.",
    c.brute(),
    [
      c.laser(),
      c.kinetic_shield(),
      c.deflector(),
      c.deflector(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

pub fn fume_belcher() -> Enemy {
  Enemy(
    "Fume belcher",
    "Belches toxic fumes (smoke), then closes in with an overcharged saw.",
    c.frame(),
    [
      c.saw_arm(),
      c.big_servo_pack(),
      c.smoke_launcher(),
      c.plating(),
    ],
  )
}

pub fn mutant_mosquito() -> Enemy {
  Enemy(
    "Mutant mosquito",
    "A mosquito mutated by the waste: an aimed machine gun and boosted dodges.",
    c.mosquito(),
    [
      c.machine_gun(),
      c.ballistic_computer(),
      c.gyroscope(),
      c.shield_booster(),
      c.cell(),
    ],
  )
}

/// Many guns, then a Salvo that raises them all.
pub fn hailstorm() -> Enemy {
  Enemy(
    "Hailstorm",
    "Two machine guns and two ballistic computers: a Salvo, then a hail of bullets.",
    c.scout(),
    [
      c.machine_gun(),
      c.machine_gun(),
      c.ballistic_computer(),
      c.ballistic_computer(),
      c.cell(),
      c.heavy_plating(),
    ],
  )
}

/// Boosted parries: blocks melee builds cold, then saws.
pub fn hubcap_knight() -> Enemy {
  Enemy(
    "Hubcap knight",
    "Two hubcap bucklers, boosted to stop any blow, behind a saw and a fist.",
    c.brute(),
    [
      c.fist(),
      c.saw_arm(),
      c.shield_booster(),
      c.buckler(),
      c.buckler(),
      c.servo_pack(),
      c.plating(),
    ],
  )
}

/// A missile carrier (it was level 2's boss).
pub fn warhead() -> Enemy {
  Enemy(
    "Warhead",
    "A shielded missile carrier. Its missiles hit very hard.",
    c.brute(),
    [
      c.kinetic_shield(),
      c.buckler(),
      c.missile_rack(),
      c.battery(),
      c.heavy_plating(),
    ],
  )
}

// LEVEL 3 ---------------------------------------------------------------------

pub fn iron_grinder() -> Enemy {
  Enemy(
    "Iron grinder",
    "A tank with a saw arm and double deflectors.",
    c.tank(),
    [
      c.saw_arm(),
      c.deflector(),
      c.deflector(),
      c.servo_pack(),
      c.heavy_plating(),
      c.heavy_plating(),
    ],
  )
}

pub fn welder() -> Enemy {
  Enemy(
    "Welder",
    "Two arc welders: sparks that bucklers and deflectors both stop.",
    c.frame(),
    [
      c.arc_welder(),
      c.arc_welder(),
      c.buckler(),
      c.hydraulics(),
      c.servo_pack(),
      c.plating(),
    ],
  )
}

pub fn pincushion() -> Enemy {
  Enemy(
    "Pincushion",
    "Two needle guns and a ballistic computer: a storm of tiny shots.",
    c.scout(),
    [
      c.needle_gun(),
      c.needle_gun(),
      c.ballistic_computer(),
      c.buckler(),
      c.cell(),
      c.plating(),
    ],
  )
}

pub fn railgunner() -> Enemy {
  Enemy(
    "Railgunner",
    "A railgun charging behind shields: the longer it waits, the harder it hits.",
    c.frame(),
    [
      c.railgun(),
      c.plasma_cell(),
      c.deflector(),
      c.kinetic_shield(),
      c.plating(),
    ],
  )
}

pub fn twin_beam() -> Enemy {
  Enemy(
    "Twin beam",
    "Two lasers firing in turns, shielded against everything.",
    c.frame(),
    [
      c.laser(),
      c.laser(),
      c.kinetic_shield(),
      c.deflector(),
      c.cell(),
      c.plating(),
    ],
  )
}

pub fn gunship() -> Enemy {
  Enemy(
    "Gunship",
    "Machine gun and missiles behind two kinetic shields.",
    c.frame(),
    [
      c.kinetic_shield(),
      c.kinetic_shield(),
      c.machine_gun(),
      c.missile_rack(),
      c.battery(),
    ],
  )
}

pub fn flare() -> Enemy {
  Enemy(
    "Flare",
    "Laser and flamethrower, smoke against projectiles, guns against drones.",
    c.frame(),
    [
      c.laser(),
      c.point_defence(),
      c.smoke_launcher(),
      c.flamethrower(),
      c.cell(),
    ],
  )
}

pub fn bulwark() -> Enemy {
  Enemy("Bulwark", "A plated tank with a laser, hiding in smoke.", c.tank(), [
    c.laser(),
    c.deflector(),
    c.smoke_launcher(),
    c.smoke_launcher(),
    c.battery(),
    c.heavy_plating(),
    c.plating(),
  ])
}

pub fn hornet() -> Enemy {
  Enemy("Hornet", "A quick scout with two fists and a machine gun.", c.scout(), [
    c.fist(),
    c.fist(),
    c.targeting_computer(),
    c.machine_gun(),
    c.cell(),
    c.heavy_plating(),
    c.plating(),
  ])
}

/// Boosted shields and an aimed cannon.
pub fn bastion() -> Enemy {
  Enemy(
    "Bastion",
    "A cannon aimed by a ballistic computer, behind a boosted kinetic shield.",
    c.tank(),
    [
      c.cannon(),
      c.ballistic_computer(),
      c.shield_booster(),
      c.kinetic_shield(),
      c.battery(),
      c.plating(),
      c.plating(),
    ],
  )
}

/// The reactor's overloaded robots: big energy boosts, and meltdowns.
pub fn hot_core() -> Enemy {
  Enemy(
    "Hot core",
    "Runs on an unstable reactor: overloaded beams, and meltdowns that hurt itself.",
    c.frame(),
    [
      c.laser(),
      c.arc_welder(),
      c.unstable_reactor(),
      c.deflector(),
      c.plating(),
    ],
  )
}

/// A beam combo: ping, trace, lance.
pub fn sequencer() -> Enemy {
  Enemy(
    "Sequencer",
    "Fires beams in sequence: each ping sets up a trace, each trace a lance.",
    c.frame(),
    [
      c.pulse_sequencer(),
      c.laser(),
      c.deflector(),
      c.plasma_cell(),
      c.plating(),
    ],
  )
}

/// Blinks out of the way of your attacks.
pub fn phantom() -> Enemy {
  Enemy(
    "Phantom",
    "A laser behind a phase cloak: your attacks pass through where it was.",
    c.frame(),
    [c.laser(), c.phase_cloak(), c.deflector(), c.battery(), c.heavy_plating()],
  )
}

/// Drones charged by plasma behind energy shields.
pub fn coolant_carrier() -> Enemy {
  Enemy(
    "Coolant carrier",
    "Carries the reactor's coolant drones: plasma-charged, behind deflectors.",
    c.carrier(),
    [c.drone_bay(), c.deflector(), c.deflector(), c.plasma_cell(), c.plating()],
  )
}

/// Welding arcs, charged up by plasma cells.
pub fn arc_smith() -> Enemy {
  Enemy(
    "Arc smith",
    "Two arc welders fed by a plasma cell: close-range energy, fast.",
    c.scout(),
    [
      c.arc_welder(),
      c.arc_welder(),
      c.plasma_cell(),
      c.deflector(),
      c.plating(),
    ],
  )
}

/// The Reactor's boss: a failing reactor on a Juggernaut. Its beams hit
/// very hard but burn its own HP, so it has a lot of HP to burn.
pub fn meltdown_core() -> Enemy {
  Enemy(
    "Meltdown core",
    "A failing reactor on a huge frame. Its beams hit very hard and burn its own HP: outlast them.",
    c.juggernaut(),
    [
      c.reactor_core(),
      c.heavy_plating(),
      c.battery(),
      c.plating(),
    ],
  )
}

/// Turns your beams back on you.
pub fn mirror_knight() -> Enemy {
  Enemy(
    "Mirror knight",
    "Mirror plating copies your strongest beam and fires it back.",
    c.brute(),
    [
      c.laser(),
      c.arc_welder(),
      c.mirror_plating(),
      c.deflector(),
      c.plasma_cell(),
      c.plating(),
    ],
  )
}

// LEVEL 3: DRONE FACTORY ----------------------------------------------------------
// Drones and flyers. Shields and parries can't touch drones, so a robot
// needs point defence, or attacks to spare, to bring them down.

/// A level monster: a welding fly off the assembly line.
pub fn spark_fly() -> Enemy {
  Enemy(
    "Spark fly",
    "A welding fly off the assembly line: sparks, and dodges.",
    c.mosquito(),
    [c.arc_welder(), c.gyroscope(), c.cell(), c.plating()],
  )
}

/// A flying gun: hard to hit, aimed needles.
pub fn gun_drone() -> Enemy {
  Enemy(
    "Gun drone",
    "A flying needle gun with a ballistic computer. Hard to hit.",
    c.mosquito(),
    [c.needle_gun(), c.ballistic_computer(), c.cell(), c.plating()],
  )
}

pub fn hive_keeper() -> Enemy {
  Enemy(
    "Hive keeper",
    "A hive bay and a laser: a drone swarm that strikes harder together.",
    c.frame(),
    // No plating: with it, no starter robot beat it.
    [c.hive_bay(), c.laser(), c.deflector(), c.cell()],
  )
}

/// Launches drones and shoots yours down.
pub fn drone_tender() -> Enemy {
  Enemy(
    "Drone tender",
    "A drone bay and point defence: its drones fly, yours fall.",
    c.brute(),
    // No plating: with it, no starter robot beat it.
    [c.drone_bay(), c.point_defence(), c.cell()],
  )
}

/// Quality control: shoots down drones, then lasers what's left.
pub fn inspector() -> Enemy {
  Enemy(
    "Inspector",
    "Quality control: point defence for drones, a laser and a machine gun for the rest.",
    c.frame(),
    [
      c.laser(),
      c.machine_gun(),
      c.point_defence(),
      c.deflector(),
      c.battery(),
      c.plating(),
    ],
  )
}

/// Two bays of drones.
pub fn assembly_carrier() -> Enemy {
  Enemy(
    "Assembly carrier",
    "A carrier with a drone bay, behind deflectors.",
    c.carrier(),
    [c.drone_bay(), c.deflector(), c.deflector(), c.cell(), c.plating()],
  )
}

/// A swarm: hive drones, every one stronger for the others.
pub fn swarm_mother() -> Enemy {
  Enemy(
    "Swarm mother",
    "A carrier with a hive bay: a swarm that hits harder the bigger it grows.",
    c.carrier(),
    [c.hive_bay(), c.buckler(), c.cell(), c.plating()],
  )
}

/// The Drone factory's boss: an assembly line on a carrier. Heavy factory
/// drones grow slowly into huge hits; rush drones strike at once. Point
/// defence, or attacks to spare, bring them down.
pub fn foundry_queen() -> Enemy {
  Enemy(
    "Foundry queen",
    "The factory's queen: an assembly line of heavy drones. Shoot them down, or be swarmed.",
    c.carrier(),
    [
      c.assembly_line(),
      c.deflector(),
      c.kinetic_shield(),
      c.battery(),
      c.heavy_plating(),
    ],
  )
}

/// Slow and huge: one wrecking ball.
pub fn wrecker() -> Enemy {
  Enemy(
    "Wrecker",
    "A juggernaut swinging a wrecking ball: slow, and every hit is huge.",
    c.juggernaut(),
    [
      c.wrecking_ball(),
      c.big_battery(),
    ],
  )
}

/// The Arsenal's boss (level 5).
pub fn siege_tank() -> Enemy {
  Enemy(
    "Siege tank",
    "One huge cannon, aimed by a targeting computer. Shoots down drones.",
    c.tank(),
    [
      c.targeting_computer(),
      c.cannon(),
      c.point_defence(),
      c.battery(),
      c.heavy_plating(),
    ],
  )
}
