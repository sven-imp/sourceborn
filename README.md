# Sourceborn

Sourceborn is a compact first-person movement and combat arena built with
[Godot 4](https://godotengine.org/). It combines fast, momentum-focused
movement with a gravity gun, explosives, physics props, targets, and
respawning arena bots.

## Features

- First-person movement with sprinting, crouching, jumping, and air acceleration
- Hold and launch physics props or enemies with the gravity gun
- Fire a hitscan weapon and throw explosive barrels
- Arena targets, physics crates and barrels, enemies, and respawning encounters
- Intro sequence, main menu, pause menu, HUD, and synthesized sound effects
- Custom shaders for the arena, weapons, and menu presentation

## Controls

| Action | Control |
|---|---|
| Move | `W` `A` `S` `D` |
| Look | Mouse |
| Sprint | `Shift` |
| Crouch | `Ctrl` |
| Hop / lift held object | `Space` |
| Fire | Left mouse button |
| Gravity gun | `Q` |
| Throw explosive | `G` |
| Pause | `Esc` |

Use the gravity gun to pick up and carry props or enemies. Jump while carrying
an object to spend lift fuel and rise upward.

## Running from source

Requirements:

- Godot 4.7 or a compatible Godot 4 release

Open the `source_fps` directory in Godot, or run the project from the command
line:

```sh
godot --path source_fps
```

The project entry scene is `source_fps/Intro.tscn`.

## Running the bundled Linux build

A prebuilt Linux binary and PCK are included:

```sh
cd source_fps
./Sourceborn.sh
```

The project can also be exported for Linux, Windows, and macOS from Godot using
the presets in `source_fps/export_presets.cfg`.

## License

Sourceborn is licensed under the [GNU General Public License v2](LICENSE).
