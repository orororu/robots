# Levels: themes, robots and bosses

Status: levels 1-5 are **built** (`core/src/robots/content/enemies.gleam`):
the Dump, Toxic waste, the Drone factory, the Reactor and the Arsenal.
Runs past level 5 keep meeting the Arsenal. Each level of a run has a theme:
its robots look and fight alike, and its boss has a weapon of its own. Themes
follow the loot charts (`run/loot.gleam`), which already drop simple parts on
level 1, specialists on level 2 and heavy weapons on level 3, so what a level
drops fits what fights there.

Levels are 12 rows long, then the boss (`run/map.gleam`). The first maps had
6 rows, short enough for a **tutorial level** later.

## 1. Dump (built)

Junk and broken robots: rusty melee and rattling guns. Level 1 enemies
arrive worn down (mostly Broken cards, see RUN.md "Enemies"), which suits a
dump: everything here is falling apart.

| Robot | Build | |
|---|---|---|
| Rusty brawler, Scrap gunner, Rust bucket, Grinder | as before | already scrap-themed |
| Junk fly, Bottle fly | Mosquitoes (level monsters) | were Gnat and Horsefly |
| **strong** Hubcap knight | two boosted bucklers, saw and fist | was Shieldwall |
| **strong** Incinerator | flamethrower, fist, buckler, deflector | new: burns parried cards |
| **strong** Foreman | saw arm, kinetic shield, deflector | was the boss |
| **BOSS Compactor** | Tank: Crusher plate, kinetic shield, deflector | new |

**The Compactor's Crusher plate** (weight 5, boss only: it never drops):
2 **Compress** and 2 **Shove**.

- **Compress** `[attack, melee, kinetic]`, cost 20, grows while it waits
  on the table from 5 to 50 over about 40 s (the drones' `Grows` trait). It
  is an ordinary melee attack, so Bucklers, Kinetic shields, Brace and Jump
  all lower it, but **it keeps growing back**: the fight is a timer you
  keep resetting with defence energy. Left alone, one blow takes most of a
  starter's HP.
- The AI waits for it to grow fully (as with drones), so the threat is
  visible on the table the whole time.
- Measured (`gleam run -m enemies`): at full strength the Tinker beats it
  13% of the time and the Scrapper 10%; as met in a run (worn down) the
  Tinker wins 88% and loses about half its HP (the Foreman cost 41%).

Engine changes it needed: a card drawn from the deck now starts growing
when it's drawn (before, only launched drones grew, and a drawn growing card
would have counted from the start of the match). Attributes scale a growing
card's growth with its value (a Broken Compress grows to 10, not 50). The AI
never throws a growing card away as clutter.

## 2. Toxic waste (built)

Fire, fumes and acid. Loot leans on flamethrowers, napalm tanks, acid
sprayers, smoke launchers and missiles (toxic barrels).

**Acid sprayer** (defence, weight 2, loot from level 2): 2 **Corrode**
(lowers one defence card), **Acid bath** (lowers every defence card a
little) and **Dissolve** (melts a card lowered to 0 into Sludge, as Ignite
burns one into Fire).

| Robot | Build |
|---|---|
| Sludge tank | Frame: napalm tank, machine gun, smoke |
| Firebug | flamethrower and machine gun |
| Fume belcher | saw under smoke (was Smoke ripper) |
| Mutant mosquito | Mosquito with an aimed machine gun (level monster, was Wasp) |
| Sludge crawler | napalm tank and fist |
| Acid spitter | acid sprayer and saw |
| Fume crawler | flamethrower and fist under smoke |
| **strong** Barrel lobber | missiles behind deflectors (was Rocket turtle) |
| **strong** Acid knight | acid sprayer, saw and missiles |
| **strong** Burner | two flamethrowers |
| **BOSS Acid hydra** | Tank: Hydra heads, acid sprayer, kinetic shield |

**The Acid hydra's Hydra heads** (weight 6, boss only): 3 **Hydra bite**
and 2 **Hydra lunge**, pack melee attacks: each is worth more for every
other melee attack on the hydra's table. Its acid strips your shields
while the heads gather.

Measured, as met: the Tinker beats every regular enemy (losing 10-34% of
its HP), the strong ones 88-100% (39-77% HP), and the Acid hydra 50%.

The old level 2 robots that didn't fit (Beam knight, Hailstorm,
Pincushion, Rattler, Copycat) moved to levels 4 and 5.

## 3. Drone factory (built)

Drones and flyers. Shields and parries can't touch drones: a robot needs
point defence, or attacks to spare. Loot: drone bays, hive bays, point
defence, gyroscopes; Carrier and Mosquito chassis.

| Robot | Build |
|---|---|
| Spark fly | Mosquito with an arc welder (level monster) |
| Gun drone | Mosquito with a needle gun and a ballistic computer |
| Hive keeper | Frame: hive bay and laser |
| Drone tender | Brute: drone bay and point defence |
| Inspector | Frame: point defence, laser and machine gun (shoots your drones) |
| **strong** Assembly carrier | Carrier: drone bay, two deflectors |
| **strong** Swarm mother | Carrier: hive bay |
| **strong** Gunship | machine gun and missiles |
| **BOSS Foundry queen** | Carrier: Assembly line, deflector, kinetic shield |

**The Foundry queen's Assembly line** (weight 3, boss only): 2 **Assemble
drone** (a Factory drone: 20 growing to 45) and 2 **Rush order** (a Rush
drone: 10 growing to 15, strikes at once).

Measured, as met: the Tinker (no point defence) loses to every drone robot.
A Frame with laser, machine gun and point defence wins 100% against the
flyers and the Inspector, 52% against the Hive keeper, 32% against the
Drone tender, 22-32% against the strong ones and 30% against the boss.
Two bays on a Carrier (which launches drones of its own) won every time.

## 4. Reactor (built)

Energy weapons. Loot leans on lasers, arc welders, pulse sequencers, phase
cloaks, mirror plating, deflectors, plasma cells and reactors.

| Robot | Build |
|---|---|
| Beam knight | Brute: laser, kinetic shield, two deflectors |
| Twin beam | Frame: two lasers, shields |
| Hot core | Frame: laser, arc welder, unstable reactor |
| Sequencer | Frame: pulse sequencer and laser |
| Railgunner | Frame: railgun behind shields |
| Flare | Frame: laser, flamethrower, smoke, point defence |
| Coolant carrier | Carrier: drone bay, two deflectors, plasma cell |
| Arc smith | Scout: two arc welders, plasma cell |
| **strong** Phantom | Frame: laser behind a phase cloak |
| **strong** Mirror knight | Brute: mirror plating fires your beams back |
| **strong** Bulwark | laser, deflector, two smoke launchers |
| **BOSS Meltdown core** | Juggernaut: Reactor core, heavy plating, plating, battery (105 HP) |

**The Meltdown core's Reactor core** (weapon, weight 6, boss only): 2
**Core flare** (11 damage for ⚡8 and 5 of its own HP) and 2 **Core
lance** (18 for ⚡12 and 9 HP). Beams that hit hard for their energy but
burn the robot's own HP (a new rule, **life cost**: see RULES.md), so it
sits on the toughest chassis with a lot of HP to burn. Outlast it, dodge
it, or out-hit it.

Measured at full strength, against level 4 and 5 robots: a Phantom
(dodging behind its cloak) wins 70%, an Iron grinder (heavy melee) 100%,
beam and gun builds 0%. In those fights it burns 24-28 of its own HP. The
Tinker wins 0%. (An earlier idea, an energy income that rises during the
match, was dropped: not obvious, not fun, and too like the Compactor's
growing Compress.)

## 5. Arsenal (built)

Heavy military. Loot leans on cannons, missile racks, railguns, gatling
arrays, drone bays and heavy plating.

| Robot | Build |
|---|---|
| Hailstorm, Pincushion, Rattler, Iron grinder, Gunship | guns, missiles, a tank's saw |
| **strong** Hornet, Bastion, Copycat, Warhead, Wrecker | |
| **BOSS Siege tank** | Tank: cannon, targeting computer, point defence |

## More theme ideas

- **Mine:** drills (saws), rams, and a Once dynamite charge.
- **Foundry:** molten fire and heavy plating.
- **Docks:** cranes, and anchors that hit very hard.

## Decisions

1. **Order:** levels stay in this order. Later, the map will have
   shortcuts to later levels.
2. **Boss weapons stay boss-only** for now (no Crusher plate drops).
3. **Themed loot:** yes, each level's loot chart leans toward its theme
   (`run/loot.gleam`).
