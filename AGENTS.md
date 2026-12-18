# Working on Pintsize GP

Pintsize GP is a Godot 4.7.2 top-down racer for Windows x64 and desktop browsers. Start with the [README](README.md) for what players see, the [roadmap](ROADMAP.md) for outstanding work and the [development guide](docs/development.md) for build and circuit details.

## Before changing anything

- Check `git status --short --branch`. Keep existing edits and work on the requested feature only. The roadmap describes proposed work, not permission to start the next milestone.
- The Godot project is `game\project.godot`, not the repository root. There is one scene, `game\main.tscn`. Tracks are data, not individual scenes.
- Work from `main`. The `single-prompt` tag, `v1.0.0` tag and original release downloads preserve the experiment. Do not move them, replace their assets or push a build to `gh-pages`.

## Game conventions

- Keep physics, collisions and AI in `game\race.gd`. The player and rivals share the driving rules. Use simulation time for moving obstacles, not wall time or the rendering clock. Time Trial hazards follow elapsed lap time.
- `game\main.gd` handles navigation and saves. `game\controls.gd` reads the assigned input device. Keep keyboard, mouse and joypad paths working, including back navigation and disconnect recovery.
- `game\screen.gd` draws the menus and HUD. `game\world.gd` draws the track, vehicles and ghost. Check changes at the native 640 x 360 resolution. Use the existing pixel font and keep control prompts short.
- Keep circuit IDs stable. Edit `game\data\circuits.json` and the relevant generator, not `game\data\tracks\*.json`. Include the generated images, layouts and audio with their source changes. Track `.import` files for assets and `.gd.uid` files for scripts.
- Preserve existing records in `user://pintsize.cfg`. Give tests a separate `save_path` before adding the game node to the scene tree. Never write test laps to a player's profile.

## Before handing over

- Run the [relevant headless tests](docs/development.md#automated-checks). For a complete build use `.\build.ps1` from the repository root. If the Windows game is open, leave it running and report the lock rather than creating another launcher.
- Check input and rendering changes in the native game and web export. Distinguish simulated controller checks from physical playtesting.
- Update the README for player-facing changes, the development guide for changes to tools or data, and the roadmap for work actually completed. Keep the quoted original brief intact.
- Do not commit `build\`, `game\.godot\`, test profiles or temporary captures. Pushing game or build changes to `main` updates the [latest web build](https://code.benco.io/pintsize-gp/latest/) via Pages. Only [create a tagged release](README.md#publish-a-new-version) when requested.
