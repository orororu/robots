# Meta progression: between runs

Currencies: **scrap** is a run's money (loot, repairs, parts); **Data** is
earned at a run's end and spent between runs.

Status: **first slice built** (`core/src/robots/meta/`, the client's
hangar). Most runs end in defeat, so every run should still leave the player
a little stronger or with more options for the next one.

## Agreed

- **The carrier truck** carries the robots of a run: **2 at first**, later
  upgraded to 3 and maybe 4. It carries any number of parts and spare
  chassis. With a full truck, assembling or buying a robot fails
  (`state.TruckFull`); the chassis waits as a spare.
- **Blueprints:** a run **finds** them; between runs, **Data
  pays to research** them. **Each researched blueprint makes one part or
  chassis**: a second Laser needs a second Laser blueprint, so a better
  start has to be discovered in runs. Duplicates drop, and each is one
  more copy. A design, and all the fabricated designs together, use only
  the copies there are (`profile.NotEnoughCopies`).
- **Blueprints have a quality.** A part blueprint is a particular part:
  its Light or Overclocked modifiers and its card attributes. A Rapid
  Laser and a Precise Laser are different blueprints, each with its own
  copies, listed side by side in the hangar, and the fabricator makes the
  part exactly as its blueprint has it. Chassis blueprints are plain.
  (A blueprint copier was tried and removed: another copy has to be
  found.)
- **The fabricator** builds every design into a run's starting robots,
  one per robot the truck carries at most (`profile.TruckFull`). A second
  robot needs its own copies: a researched chassis and parts. The chassis
  blueprint is what unlocks it. (A fabricator upgrade, a boss blueprint
  that let it build one more robot, was removed: it only mattered with a
  second chassis, which already says the same. Old saves drop it.)
- Meta progression changes what a run starts with and what's possible, never
  card rules or enemy numbers (enemies stay symmetric).

## Data

Paid when a run is over (`state.data`, `profile.finish`):

| Source | Data |
|---|---|
| Battle won | 1 (strong enemy 3, boss 10) |
| Each level reached past the first | 5 |
| Scrap left | 1 per 20 |
| A level's boss beaten for the first time | +25, once per level |

The autopilot earns about **14 Data per run** and finds 0.5 blueprints (it buys none at shops).

## Blueprints

- **Drops** (`blueprint.roll`): a **boss always** drops one, a **strong
  enemy 15%** of the time. An **ambush** (a battle behind a "?") adds
  15% (`ambush_percent`): an ordinary ambusher 15%, a strong one 30%.
  An **archive** (10% of "?") holds one, and every **repair shop**
  sells one for scrap (see RUN.md). It's one of the level's parts (its loot chart),
  with the quality a shop's parts have (`loot.roll_shop`: the next
  level's odds for modifiers and attributes, a little better), or one of
  its chassis (what its bosses and strong enemies drop). It can be one the
  player already has: another copy.
- **Research cost** (`blueprint.research_cost`): half a part's price in
  scrap (its quality included), rounded to 5, at least 10: plain parts
  cost **10-35** (Point defence,
  Needle gun, Cell 10; Laser, Cannon, Drone bay 30; Big plasma cell 35).
  Chassis at a fifth of their price: **55-70**. So about one part per run,
  a chassis every three.
- **Selling** (`profile.sell_found`, `sell_researched`): a blueprint sells
  for a fifth of its research cost, at least 1 Data (a Laser 6). Found
  ones instead of researching them; components in the fabricator unless a
  design needs every one of them. The starting kit's parts are ordinary
  components and sell too; the saved design can't lose its parts, so
  there's always a robot to fabricate.
- **To start:** one copy of each of the Tinker's blueprints (Frame, Laser,
  Buckler, Big plasma cell, a Plating) and the Tinker design.

## The profile (`robots/meta/profile`)

- `Profile`: Data, researched and found blueprints, the truck's size,
  designs, the best level cleared, runs played.
- `research`, `copies`, `sell_found`, `sell_researched`, `fabricate` and
  `fabricate_all` (designs into robots, if there's a copy of every
  blueprint for each use and each build is legal), `set_design` and
  `set_designs` (all the designs fabricated together), `start`
  (a run with the fabricated robots and the truck), `earnings` and
  `finish`.
- Saved as text (`encode`, `decode`); a part blueprint is its name and
  quality ("p:Laser+light+0=Rapid", `blueprint.to_text`). The client keeps
  it in the browser's `localStorage`. Things no longer in the game are
  dropped on loading.

## The client

- **The start menu** opens the game: Continue (the run saved in the
  browser, if any) or New run (abandoning a saved run pays it out like a
  lost one), then the hangar.
- **The hangar** opens before every run, with tabs at the top, as in a
  run's garage: **Hangar** (open by default: the truck, every robot the
  fabricator builds and whether it can be fabricated, Start a run),
  **Research lab** (with the count of found blueprints: research or sell
  them), **a tab per robot**, and **+ New robot**.
  - A robot's tab is laid out like a run's: the robot (chassis, installed
    parts by kind), the FABRICATOR's spare components (one row per copy,
    no stacking, grouped by kind; what any design uses is off the list)
    and spare chassis. Install, remove, swap, sell a spare, or rebuild the
    robot on a spare chassis (`builder.fit`: the parts that fit stay, the
    rest go back to the spares).
  - A design can be **unfinished**: a chassis with what fits on it, no
    weapon or no battery yet. It's fabricated, rides in the truck (taking
    a slot) and sits battles out until the run finds the missing part
    (`state.fits`). At least one design must be able to fight
    (`profile.NoFighter`).
  - **+ New robot** builds another design from a spare chassis and
    components, while the truck has room for it.
  - Designs are saved when a run starts.
- **The run's end** shows the Data earned and blueprints found; "To the
  hangar" pays it out.
- The battle report notes a blueprint drop; the header shows the truck
  ("1 of 2 robots in the truck").

## Next

- Upgrades for Data: the truck (3rd robot, then 4th).
- Tune progress with the **autopilot campaign** (`gleam run -m campaign`:
  players keep a profile for 30 runs, research, redesign and buy shop
  blueprints; compared with players who keep the Tinker). Keeping the
  Tinker stays at ~15% of runs reaching level 2; researching and
  redesigning gives 18% / 30% / 33% over runs 1-10 / 11-20 / 21-30. The
  second robot comes with the second chassis blueprint: 21% of players
  field two robots by run 10, 65% by run 20, 87% by run 30.
- Maybe: a starting kit (scrap or a spare).

## Open questions

1. Should a run's earnings be kept if the page is closed on the end screen?
   Now they're paid out by "To the hangar".
2. Should runs ever be won outright (after level 3), and pay a big bonus?
