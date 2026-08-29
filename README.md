# Jarl

An endless third-person jump game. The ground is lava; float-hop between
disappearing platforms and survive as long as you can.

## Running

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, no C# needed).
2. Open the Godot project manager, click **Import**, and select this folder's `project.godot`.
3. Press **F5** to run.

## Controls

| Input | Action |
| --- | --- |
| `W` `A` `S` `D` | Move |
| Mouse | Orbit camera |
| `Space` | Jump |
| `Shift` | Sprint |
| `Esc` | Release mouse cursor (click to recapture) |
| `Space` | Restart, once dead |

## Bunny hopping

Jump again within `bhop_window` (0.18s) of landing to chain a hop. Each link adds
`speed_per_hop` (9%) to your movement speed, up to `max_bhop_streak` (15) for a
2.35x top speed. Linger on the ground past the window and the chain breaks
instantly, dropping you back to base speed.

`jump_buffer` (0.15s) means a jump pressed slightly *before* touchdown still fires on
landing, which is what makes chaining land consistently rather than by luck.

Momentum never threatens the reachability guarantee: the spawner sizes gaps against
`walk_speed`, so extra speed only ever buys more reach than the level demands.

## The reachability guarantee

`spawner.gd` derives the player's real jump reach from the exported `jump_velocity`,
`walk_speed` and project gravity, accounting for the height difference to each
candidate platform. It then keeps at least `min_escape_routes` (2) platforms that are
both reachable from where the player stands and will outlive the jump, re-checked
every physics frame.

Height variation stays gentle for the first `height_calm_seconds` (70s), then opens up
over the next minute. Climbing is capped by physics rather than taste: above roughly
+0.94m no gap wide enough to fit a platform is still reachable, so the spread grows
mostly downward, with a pull back toward mid-band so drops cannot ratchet the level
into the lava.

Retuning the player retunes the level automatically -- the spawner reads the
character's own values rather than hardcoding distances.

## Layout

- `scenes/main.tscn` — the level: lava plane, lighting, HUD, spawner, player instance.
- `scenes/platform.tscn` / `scripts/platform.gd` — one platform: counts down, flashes
  faster as it runs out, then vanishes.
- `scripts/spawner.gd` — spawns platforms and enforces the core guarantee (below).
- `scripts/game.gd` — survival timer, lava death, high score in `user://highscore.save`.
- `scenes/player.tscn` — `CharacterBody3D` with capsule collider, the `jarl.glb` model, and a
  `CameraPivot` → `SpringArm3D` → `Camera3D` chain for the orbiting third-person camera.
- `scripts/player.gd` — camera-relative movement, camera orbit, gravity, jump, model turning,
  and walk-animation playback.
- `jarl.glb` — character model. Its `Walk` clip is set to loop via `jarl.glb.import`.

If the character appears to walk backwards, set `model_yaw_offset_degrees` to 180 on the
Player node in the Inspector — the model's authored facing direction is the only thing that
decides this.

Input actions (`move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `sprint`) are
defined in `project.godot` under `[input]` and remappable via **Project > Project Settings > Input Map**.
