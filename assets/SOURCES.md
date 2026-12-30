# Asset sources

Where every image came from and how the shipped file was made. Add a row
for each new asset (docs/ART.md, Workflow step 4).

`assets/src/` holds lossless masters and references, stored with Git LFS
(see `.gitattributes`): install `git-lfs` before cloning, or those files
arrive as small pointer files. `assets/textures/` holds what the game
loads: WebP, plain git.

## Frame sprite pack

Generated with OpenAI image generation, following our Industrial Robot Art
Direction (style lock v1.0) and an approved sketch. The other model called
the chassis "Rook"; it is the Frame, and the reference images still show the
old name. The weapons were carried over from an earlier pack for consistent
mounting. No stock sprite sheets or other games' assets were used. Use is
subject to OpenAI's terms.

| Shipped texture | Master | How it was made |
|---|---|---|
| `frame/body.webp` | `src/frame/body.png` | WebP, quality 90 |
| `frame/turret.webp` | `src/frame/turret.png` | WebP, quality 90 |
| `frame/pod.webp` | `src/frame/pod.png` | the rear left pod cut from `src/frame/legs.png` (85, 263, 135×184), WebP quality 90; used for all four pods |
| `frame/glow.webp` | `src/frame/glow.png` | the status light cut from the pack's 512 px glow layer (260, 226, 20×12), lossless WebP |
| `weapons/laser.webp` | `src/weapons/laser.png` | WebP, quality 90 |
| `weapons/machine_gun.webp` | `src/weapons/machine_gun.png` | WebP, quality 90 |
| `icons/laser.webp` | `src/icons/laser.png` | WebP, quality 90 |
| `icons/machine_gun.webp` | `src/icons/machine_gun.png` | WebP, quality 90 |

Also in `src/frame/`: `legs.png` (the pack's four-pod layer, kept as the
source of the pod), `assembled.png` (legs, hull and turret flattened) and
`reference/` (the approved sketch, the sprite reference sheet, assembled
robots facing up, turned and as the enemy, and an animated preview).

## Sentinel sprite pack

A humanoid chassis seen from directly above, generated with OpenAI image
generation from the same art direction and an approved overhead sketch. The
pack's weapon and icon images are pixel-identical to the ones above, so they
are not duplicated. Use is subject to OpenAI's terms.

| Shipped texture | Master | How it was made |
|---|---|---|
| `sentinel/body.webp` | `src/sentinel/body.png` | WebP, quality 90 |
| `sentinel/head.webp` | `src/sentinel/head.png` | WebP, quality 90 |
| `sentinel/arm_left.webp` | `src/sentinel/arm_left.png` | WebP, quality 90 |
| `sentinel/arm_right.webp` | `src/sentinel/arm_right.png` | WebP, quality 90 |
| `sentinel/leg_left.webp` | `src/sentinel/leg_left.png` | WebP, quality 90 |
| `sentinel/leg_right.webp` | `src/sentinel/leg_right.png` | WebP, quality 90 |
| `sentinel/glow_body.webp` | `src/sentinel/glow_body.png` | the lights cut from the pack's 512 px layer (187, 209, 140×16), lossless WebP |
| `sentinel/glow_head.webp` | `src/sentinel/glow_head.png` | the visor light cut from the pack's 512 px layer (243, 231, 25×5), lossless WebP |

Also in `src/sentinel/`: `assembled.png` (the flattened robot) and
`reference/` (the approved sketch, the sprite reference sheet, the equipped
robot as player and enemy, a two-laser loadout and an animated preview).

## Hopper sprite pack

A frog-like jumping chassis seen from directly above, generated with OpenAI
image generation from the same art direction and an approved sketch. The
right leg pieces mirror the left ones. The pack's weapon and icon images are
pixel-identical to ours, so they are not duplicated. Use is subject to
OpenAI's terms.

| Shipped texture | Master | How it was made |
|---|---|---|
| `hopper/body.webp` | `src/hopper/body.png` | WebP, quality 90 |
| `hopper/turret.webp` | `src/hopper/turret.png` | WebP, quality 90 |
| `hopper/thigh_left.webp`, `thigh_right.webp` | `src/hopper/thigh_*.png` | WebP, quality 90 |
| `hopper/shin_left.webp`, `shin_right.webp` | `src/hopper/shin_*.png` | WebP, quality 90 |
| `hopper/foot_left.webp`, `foot_right.webp` | `src/hopper/foot_*.png` | WebP, quality 90 |
| `hopper/glow.webp` | `src/hopper/glow.png` | the status light cut from the pack's 512 px layer (247, 230, 19×7), lossless WebP |

Also in `src/hopper/`:

- `assembled.png`: the flattened robot.
- `jump_animation.json`: the pack's jump keyframes, the source of `keys` in `chassis/hopper.json`.
- `reference/`: the approved sketch, the sprite reference sheet, the leg rig sheet, the equipped robot as player, as enemy and turned, a mixed loadout and an animated preview.

