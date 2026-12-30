# Frame, Sentinel and Hopper battle demo

A throwaway prototype of the sprite battle view. It is not wired to `core`; it has its own toy rules.

It shows:

- **The Frame built from its description:** the robot is put together at load time from `assets/chassis/frame.json`, the weapon descriptions and `assets/textures.json` (see `docs/SPRITES.md`).
- **Three ways to attach weapons:**
  - a full turret, which fires on the move;
  - a swivel with a ±30° arc;
  - fixed guns, where the robot stops and turns its hull to aim.

  `variants/frame_swivel.json` and `variants/frame_fixed.json` are the same Frame with only the attachment changed.
- **The Hopper,** from `assets/chassis/hopper.json`: it leaps instead of driving, and does so without turning, so it always faces the enemy. Its legs fold and kick in three parts, and its body rises off the shadow. Dodge is a high leap and Ram a pounce.
- **The Sentinel,** a walking robot from `assets/chassis/sentinel.json`: two feet in a walk cycle, two arms that each aim one gun within ±15°, and a head that follows the target.
- **Movement driven by cards:** robots stand facing the enemy. Dodge and Zigzag dart aside, and Ram drives in and back.
- **Instant rules with a queue of animations:**
  - a card takes effect the moment it is played;
  - each robot plays its animations in order, both robots at once;
  - a backlog speeds up (up to 2.5×), skips the driving from 3 waiting, and plays as an instant flash past 1.5 s.

The page loads JSON with `fetch`, so serve it over HTTP rather than opening the file:

```sh
cd serve && gleam run   # then open http://localhost:8000
```

`assets` is a symlink to the repo's `assets/`.
