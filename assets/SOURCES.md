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
