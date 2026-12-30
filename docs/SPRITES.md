# Sprite descriptions

How robots, weapons and components are described for drawing: which
textures they use, where parts attach, what turns and what rolls. The files
are JSON in `assets/`; code reads them and never hard-codes a sprite's
geometry. docs/ART.md says what to draw; this file says how it is described
once drawn.

```
assets/
  chassis/<id>.json      one per chassis sprite set (frame.json)
  weapons/<id>.json      one per weapon (laser.json)
  components/<id>.json   modules, batteries, armor (deflector.json)
  textures/...           the images, WebP
  textures.json          texture names → images (generated)
  tools/textures.mjs     writes textures.json
  tools/check.mjs        checks every description; run after any change
```

```
node assets/tools/textures.mjs   # after adding or changing images
node assets/tools/check.mjs      # prints problems, exits 1 if any
```

## Shared rules

- **Coordinates** are source-canvas pixels: origin top-left, x right, y down,
  front pointing up. A chassis uses its 512×512 canvas; a weapon or
  component uses its own image's pixels.
- **Points** are `[x, y]`, **rectangles** `[x, y, w, h]`, **angles** degrees
  clockwise from up, **speeds** canvas px or degrees per second.
- **Textures are named, never pathed**: `"frame/body"`, `"weapons/laser"`.
  The name is the image's path under `textures/` without `.webp`.
  `textures.json` maps names to images, so packing textures into atlases
  later changes that one file and nothing else (see Batching).
- `"texture": null` means not drawn yet: the renderer skips it (or draws a
  stand-in) and the part still works.
- `"tint": "side"` marks a layer drawn in the side colour: teal for the
  player, red for the enemy (one sprite set for both).
- Every file has `"schema"` with a version (`robots/chassis@1`). A change
  that breaks old files bumps the version.
- Ids are snake_case and match the file name. `part` / `chassis` give the
  game's name for the thing, as in core/src/robots/content.

## Chassis

```json
{
  "schema": "robots/chassis@1",
  "id": "frame",
  "name": "Frame",
  "chassis": "Frame",
  "canvas": [512, 512],
  "origin": [256, 256],
  "shadow": { "rect": [96, 80, 320, 360], "radius": 90 },
  "locomotion": { "kind": "tracks", "drive": 160, "turn": 90, "gauge": 204, "z": 0,
                  "pod": { "texture": "frame/pod", "tread": { ... } }, "pods": [ ... ] },
  "joints": [ { "id": "turret", "parent": "hull", "pivot": [256, 222],
                "turn_rate": 160, "arc": null, "aims": true, "z": 3 } ],
  "layers": [ { "id": "body", "parent": "hull", "texture": "frame/body", "z": 2 }, ... ],
  "mounts": [ { "id": "w1", "parent": "turret", "at": [355, 225], "size": "M", "z": 2 }, ... ],
  "sockets": [ { "id": "m1", "parent": "hull", "at": [203, 385], "z": 4 }, ... ],
  "battery": { "parent": "hull", "at": [256, 310], "z": -1, "visible": false },
  "armor": { "light": null, "heavy": null }
}
```

| Field | Meaning |
|---|---|
| `chassis` | the game chassis this sprite set draws. Several sprite sets may draw one chassis (skins); the game picks one |
| `origin` | the robot's centre: its position on the board and the point the whole robot turns around |
| `shadow` | a soft rounded rectangle drawn under the robot, blurred, with no direction |
| `joints` | parts that turn: a turret, a sensor head, a swivel arm. `parent` is `hull` or another joint, so joints can stack. `arc: null` turns all the way round; `[-60, 60]` limits it. The joint with `aims: true` points the guns |
| `layers` | images, drawn into the hull or a joint. A full-canvas texture needs no `at`; a small one gives `at`, where its top-left goes |
| `mounts` | weapon mounts, in the order of the game chassis' `weapon_mounts`. `size` is the largest weapon class it shows (S, M, L; see ART.md). A mount on a joint turns with it |
| `sockets` | module sockets (Defence and Utility parts); one per game `module_sockets` |
| `battery` | where the battery sits; `visible: false` if it is hidden under the hull |
| `armor` | overlay textures for the two armor tiers, drawn over the hull in its frame |

**Draw order.** The hull and each joint are groups. Inside a group, layers,
mounts, sockets, the tread overlay and child joints are drawn by `z`, low
first. A joint's whole group sits at the joint's `z` in its parent.

**Locomotion** says how the robot moves and what animates:

| `kind` | Fields | Animation |
|---|---|---|
| `tracks` | `drive`, `turn`, `gauge` (distance between the left and right tracks), `pod`, `pods` | treads roll |
| `wheels` | `drive`, `turn`, `wheels: [{ "id", "texture", "at", "radius" }]` | wheels spin |
| `legs` | `drive`, `turn`, `gauge` (for stepping while turning on the spot), `stride`, `feet` | feet slide back and forth in a walk cycle |
| `hop` | `drive`, `turn`, `gauge`, `stride`, `hop`, `legs`, `keys`, `air` | jumps: legs fold and kick, the body rises off its shadow |
| `hover` | `drive`, `turn`, `bob` (px) | slow bob of the shadow distance |
| `rotors` | `drive`, `turn`, `rotors: [{ "id", "texture", "at" }]` | rotor discs spin |

`tracks` (the Frame), `legs` (the Sentinel) and `hop` (the Hopper) are implemented so far.

Legs are **one texture per foot**, slid along its `travel` and back once per
walk cycle; `stride` is how far the robot moves in one cycle (canvas px).
Turning on the spot steps too: an angle θ counts as `gauge / 2 × θ` of travel.
A robot that stops settles into the nearer of the two end stances.

```json
"locomotion": { "kind": "legs", "drive": 200, "turn": 180, "gauge": 160, "z": 0, "stride": 364,
  "feet": [
    { "id": "left", "texture": "sentinel/leg_left", "travel": [0, 182] },
    { "id": "right", "texture": "sentinel/leg_right", "travel": [0, -184] }
  ] }
```

A foot is drawn at its `at` (default `[0, 0]`) plus `travel × (1 − cos φ) / 2`,
where φ goes once round per `stride`.

Hop legs are **jointed**: each leg is a thigh, a shin and a foot, with hip,
knee and ankle points in the neutral canvas. They are not `joints`, because
the parts sit at different depths: the Hopper's shins and feet tuck under the
body (`z` 1 and 0) while the thighs lie over it (`z` 3). Each part has its own
`z` in the hull.

```json
"locomotion": { "kind": "hop", "drive": 240, "turn": 200, "gauge": 160, "z": 0, "stride": 240,
  "hop": { "duration": 560, "height": 0.08 },
  "legs": [{ "id": "left", "hip": [168, 303], "knee": [62, 316], "ankle": [119, 371], "mirror": false,
             "thigh": { "texture": "hopper/thigh_left", "z": 3 },
             "shin": { "texture": "hopper/shin_left", "z": 1 },
             "foot": { "texture": "hopper/foot_left", "z": 0 } }, ...],
  "keys": [{ "t": 0, "hip": 0, "shin": 0, "shift": 0 }, ..., { "t": 1, "hip": 0, "shin": 0, "shift": 0 }],
  "air": [0.3, 0.85] }
```

- **`keys`:** one jump, from t 0 to t 1, smoothstepped between keys.
  - `hip` turns the thigh about the hip.
  - `shin` is the shin's angle relative to its neutral sprite, not to the thigh.
  - `shift` moves the body along y.
  - A `mirror` leg uses the negated angles.
  - The foot follows the ankle and keeps facing forward.
- **`air`:** the part of the jump spent off the ground. All ground travel happens in it.
- **The jump's peak** draws the body `1 + height` times bigger, nearer the camera, while the shadow shrinks and fades. `hop.height` is for ordinary hops; a move can ask for a higher jump, such as a leap to dodge.
- **Moving:** a hopper jumps straight to where it is going without turning first.
- **Turning on the spot:** it shuffles in small hops, with an angle θ counting as `gauge / 2 × θ` of travel per `stride`.

Tracks are **one pod texture placed several times**, which saves space when
the pods look alike (the Frame's four do):

```json
"pod": {
  "texture": "frame/pod",
  "tread": { "rect": [33, 7, 72, 168], "cell": 55, "pitch": 28 }
},
"pods": [
  { "id": "tl", "side": "left", "at": [85, 74] },
  { "id": "tr", "side": "right", "at": [293, 74], "flip": true }
]
```

- `pod.tread` is in the pod texture's own pixels: `rect` is the part of the
  track that rolls, `cell` the y where one whole link starts, `pitch` the
  link's height.
- Each pod gives `at`, where the pod texture's top-left goes on the chassis
  canvas, its `side`, and `flip: true` to mirror it left to right within its
  own box (use it for the right-hand pods so rails and rust stay
  symmetrical).
- The renderer repeats the one link into a strip, clips it to `rect` and
  slides it by how far that side's track has moved: forward and back when
  driving, in opposite directions when turning on the spot (each side moves
  `gauge / 2 × angle`). No extra images are needed.

## Weapons

```json
{
  "schema": "robots/weapon@1",
  "id": "laser",
  "part": "Laser",
  "size": "M",
  "texture": "weapons/laser",
  "icon": "icons/laser",
  "anchor": [61, 155],
  "muzzles": [[61, 14]],
  "recoil": 10,
  "fire": { "kind": "beam", "colour": "side", "duration": 380 }
}
```

| Field | Meaning |
|---|---|
| `size` | S, M or L, from the game weight (ART.md). It must fit the mount |
| `anchor` | the point that sits on the mount's `at`. The weapon is drawn barrel up; it turns with its mount's joint |
| `muzzles` | where shots start, in the weapon's pixels. Several for multi-barrel guns (fired in turn) |
| `recoil` | how far (canvas px) the weapon kicks back along its barrel per shot |
| `fire` | how a shot looks; the numbers are milliseconds and px/s |

`fire.kind`: `beam` (`colour`, `duration`), `tracer` (`rounds`, `interval`,
`speed`), `shell` (`speed`, `blast`), `missile` (`rounds`, `speed`),
`flame` (`length`), `melee` (`reach`), `launch` (drones: `drone`). The fire
look is not the rules: damage and timing come from the game's cards.

When aiming, the aiming joint turns so the firing weapon's line passes
through the target. Weapons sit off the pivot, so this differs a little from
pointing the turret's centre at it.

## Components

```json
{
  "schema": "robots/component@1",
  "id": "deflector",
  "part": "Deflector",
  "kind": "module",
  "texture": null,
  "icon": null,
  "anchor": [0, 0],
  "effect": { "kind": "shield", "colour": "side" }
}
```

`kind` is `module` (goes in a socket), `battery` (the battery spot) or
`armor`. Armor has no sprite of its own: the chassis' `armor` overlays show
the tier. `anchor` is the point that sits on the socket. `effect` is how the
part shows when it acts (`shield`, `smoke`, `sparks`) or `null`.

## Batching

Today every texture is its own file, and `textures.json` has one page per
texture. The format is already the atlas one, so packing won't change any
description or drawing code:

```json
{
  "schema": "robots/textures@1",
  "pages": [{ "file": "textures/frame/body.webp", "size": [512, 512] }],
  "frames": {
    "frame/body": { "page": 0, "rect": [0, 0, 512, 512], "offset": [0, 0], "size": [512, 512] }
  }
}
```

A frame is `rect` (where it is on the page), `offset` (where that rectangle
sits in the original canvas, after transparent edges are trimmed) and
`size` (the original canvas). Code draws a frame by placing `rect` at
`offset`, so a trimmed, packed texture lands exactly where the full one did.
