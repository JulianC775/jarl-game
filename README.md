# Jarl

A Godot 4 first-person prototype.

## Running

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build, no C# needed).
2. Open the Godot project manager, click **Import**, and select this folder's `project.godot`.
3. Press **F5** to run.

## Controls

| Input | Action |
| --- | --- |
| `W` `A` `S` `D` | Move |
| Mouse | Look |
| `Space` | Jump |
| `Shift` | Sprint |
| `Esc` | Release mouse cursor (click to recapture) |

## Layout

- `scenes/main.tscn` — world: floor, lighting, sky, a few landmark blocks, player instance.
- `scenes/player.tscn` — `CharacterBody3D` with capsule collider, head pivot, and camera.
- `scripts/player.gd` — movement, mouse look, gravity, jump.

Input actions (`move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `sprint`) are
defined in `project.godot` under `[input]` and remappable via **Project > Project Settings > Input Map**.
