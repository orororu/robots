# Art: sprite specs

What to generate or draw for robots, parts and drones, and how installed
parts show on a robot. The robots' general style is chosen; this file fixes
the technical side so every asset fits together. Animation and sound are
done in code (see the animation demo: placeholder SVG parts, Web Animations
API, Web Audio).

## One view, one scale

- **View: strict top-down, 90 degrees.** Orthographic, straight down: no
  perspective, no visible sides or fronts, no "height" drawn in. Every
  robot, part and drone is drawn this way.
- **Facing:** every sprite is drawn with its front pointing **up** (north).
  The player's robot is shown as drawn; the enemy is the same sprite turned
  180° in code. One sprite per thing, no other views.
- **Side colour:** the sensor glow and trim are a separate layer, tinted in
  code (teal for the player, red for enemies). One sprite set serves both.
- **Scale:** every part is drawn at its chassis' pixel scale, not filling
  its own canvas. A Laser must be laser-sized next to a Frame. Check this on
  every generated asset: generators get it wrong.
- **Light: no directional shading or cast shadows baked in.** Sprites turn
  (the enemy by 180°, weapons as they aim), so baked light would point the
  wrong way. Use flat or ambient shading (soft edges, panel lines, a little
  occlusion in creases); the ground shadow is added in code under the robot.
- **Read by silhouette:** from straight above tall details vanish, so parts
  must differ in outline and colour: barrel length, dish shape, blade, tank.
- **Line:** the same outline weight and palette everywhere.

## Sizes and format

| Asset | Source canvas | Shown at (phone) | Notes |
|---|---|---|---|
| Chassis | 512×512 | ~150–180 px | front up; the robot's centre at the canvas centre, which is the pivot when the whole sprite is turned |
| Weapon, module, battery | at chassis scale, cropped tight | – | anchor point; weapons also a muzzle point |
| Armor overlay | 512×512, same frame as its chassis | – | one per tier per chassis |
| Part icon (shop, cards, garage) | 256×256 | 48–96 px | the top-down sprite on a plain backing plate |
| Drone | 128×128 | ~40 px | Drone, Hive drone, Factory drone, Rush drone; rotors as separate discs |

- Source: transparent PNG. Ship WebP (or SVG if the style is flat vector).
- 512 px is about 3× the display size: sharp on high-density phone screens.
- Names: `chassis_frame_body.png`, `chassis_frame_legs.png`,
  `armor_frame_heavy.png`, `weapon_laser.png`, `module_deflector.png`,
  `battery_cell.png`, `icon_laser.png`, `drone_factory.png`.

## Layers for animation

A chassis is split into parts that move separately:

| Layer | Moves for |
|---|---|
| Treads, wheels or legs | treads scroll, wheels spin, legs step (legs need a short frame cycle, 4–6 frames) |
| Hull | hit flicker, recoil, a slight breathing scale for idle |
| Sensor head or turret | turns to look or aim |
| Sensor glow / trim | side tint |
| Drone rotors | spin (a blurred disc that turns) |

Each weapon is its own sprite, barrel pointing up, with an **anchor** (where
it bolts on: it turns to aim and recoils around this point) and a **muzzle**
(where shots start). Top-down makes aiming free: a weapon just rotates.

## Sockets: showing installed parts

Each chassis sprite has named sockets: small mount plates drawn on the hull,
seen from above, with their positions in a JSON file beside the sprite.
Coordinates are canvas pixels with the front up; `z` says whether the part
draws above the hull (weapons on shoulders) or under it (a pack partly
hidden by the hull):

```json
{
  "chassis": "Frame",
  "weapons": [
    { "id": "w1", "x": 380, "y": 220, "size": "M", "z": "above" },
    { "id": "w2", "x": 132, "y": 220, "size": "M", "z": "above" }
  ],
  "modules": [
    { "id": "m1", "x": 160, "y": 320, "z": "above" },
    { "id": "m2", "x": 352, "y": 320, "z": "above" },
    { "id": "m3", "x": 256, "y": 170, "z": "above" }
  ],
  "battery": { "x": 256, "y": 360, "z": "under" }
}
```

How each kind of part is shown:

| Kind | Shown as | Socket |
|---|---|---|
| Weapon | barrel or arm reaching forward from a shoulder | the chassis' weapon mounts |
| Defence (shields, smoke, buckler) | emitter ring, dish, smoke pods or a buckler at a side | module socket |
| Utility (hydraulics, computers) | pistons along the legs or treads, a sensor dome or box on top | module socket |
| Battery | a cell or pack at the rear of the hull | the battery socket |
| Armor (Plating, Heavy plating) | plates over the hull's outline, no sprite of its own | none |

Armor tiers: none, light (Plating), heavy (Heavy plating or two platings).

These match the game's rules (docs/BUILDER.md): weapons fill the chassis'
mounts; each Defence or Utility part takes a module socket (3 on most
chassis, 4 on the Tank and Juggernaut); a robot has one battery. So the
sprite always has a spot for every installed part.

## Weapon size classes

Mount limits are 2, 3, 4, 8 and 10. Weapons are drawn in three sizes so
what you see matches what fits. From above, size reads as length and width:
an S weapon stays within the hull's outline, an M one reaches a little past
the front, an L one well past it:

| Class | Weight | Weapons |
|---|---|---|
| S | up to 2 | Fist, Needle gun, Arc welder, Machine gun, Point defence, Duelist blade, Wolf claws |
| M | 2.5 to 4 | Scrap launcher, Laser, Saw arm, Flamethrower, Napalm tank, Missile rack, Gatling array, Combat servos, Pulse sequencer, Drone bay, Hive bay, Railgun |
| L | over 4 | Cannon, Wrecking ball |

| Chassis | Weapon mounts | Module sockets |
|---|---|---|
| Frame | M, M | 3 |
| Brute | M, S | 3 |
| Tank | L | 4 |
| Scout | S, S, S, S | 3 |
| Mosquito | S | 3 |
| Juggernaut | L | 4 |
| Carrier | M, M (drone bays only) | 3 |

## What to make

- 7 chassis, layered, with empty sockets visible; 2 armor tiers each.
- About 50 parts: 21 weapons, 8 defences, 8 utilities, 8 batteries, each with
  an icon.
- Boss-only weapons: Assembly line, Crusher plate, Hydra heads and the other
  bosses' parts.
- 4 drones.

On the small phone battle board, show weapons and the armor tier; the garage
shows every installed part.

## Workflow

1. A reference sheet per chassis, top-down, front up, with its empty sockets.
2. Parts generated with a fixed style prompt or a trained style model, on
   transparent backgrounds, in the same top-down view, front up. In prompts:
   "top-down orthographic view, 90 degrees, no perspective, no cast
   shadow, flat lighting, transparent background".
3. A manual pass: fix scale, mark anchors and muzzles, write the socket JSON.
4. Keep a list of where each asset came from and its licence.
