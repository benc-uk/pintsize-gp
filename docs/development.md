# Developing Pintsize GP

[Play and controls](../README.md) | [Roadmap](../ROADMAP.md) | [Repository guidance](../AGENTS.md)

## Start from a checkout

Open `game\project.godot` in Godot 4.7.2 and press **F5**. The editor shows `4.7` because the project records the engine series, not the patch version. The generated assets are checked in. Python is only needed to regenerate them or run the local web launcher.

Commands below use PowerShell from the repository root. For a Windows and web build, use the matching Godot export templates and run:

```powershell
.\build.ps1
```

The script finds `godot` on `PATH`, then looks for a Godot 4 console executable in `C:\Apps\godot`. To select a particular installation:

```powershell
.\build.ps1 -Godot 'C:\Apps\godot\Godot_v4.7.2-stable_win64_console.exe'
```

It imports the project, runs the three suites below and exports both targets. Close `build\Pintsize GP.exe` before rebuilding it. For a browser-only build, `.\build.ps1 -WebOnly` runs the same tests without touching the Windows executable or ZIP.

| Output | Use |
| --- | --- |
| `build\Pintsize GP.exe` | Standalone Windows game with an embedded game pack. |
| `build\web` | Run `& '.\Play Web.cmd'` to serve this folder at `http://127.0.0.1:8173/`. Close the server window to stop it. |
| `build\Pintsize-GP-Windows-x64.zip` and `build\Pintsize-GP-Web.zip` | The two [release assets](../README.md#publish-a-new-version). Keep their names stable. |

For other web hosts, serve the extracted web ZIP over HTTP or HTTPS with `.wasm` mapped to `application/wasm`. Opening `index.html` from disk won't work. The [web shell](../game/shell.html) uses relative paths so the same files work at both Pages addresses.

## Web publication

The [Pages workflow](../.github/workflows/pages.yml) runs when `game/`, `build.ps1` or the workflow changes on `main`. It uses `-WebOnly` with the official Godot Linux editor and single-threaded web template. When changing Godot versions, update the version, cache key inputs and archive checksums together.

The workflow assembles the verified v1.0.0 release at the root and the fresh export under `/latest/`. It rejects identical game packs. [commit.txt](https://code.benco.io/pintsize-gp/latest/commit.txt) identifies the source revision of the live game, which can predate documentation-only commits. To redeploy, run **Publish both editions to Pages** from `main`. No new GitHub release is needed.

## Where to make changes

| Area | Source |
| --- | --- |
| Scene, menu flow and settings | [main.tscn](../game/main.tscn) starts [main.gd](../game/main.gd), which extends [screen.gd](../game/screen.gd). Match mouse hit areas to drawn controls. |
| Driving | [controls.gd](../game/controls.gd) supplies steering and signed pedal strength. [race.gd](../game/race.gd) runs physics, AI, hazards and recovery at each physics tick. |
| Rendering and sound | [world.gd](../game/world.gd) follows the player and draws sprites, ghosts and effects. [sound.gd](../game/sound.gd) mixes music, motors and race cues. |
| Circuits | [circuit.gd](../game/circuit.gd) loads the catalogue and projects each racer onto nearby segments of the racing line. Distance continues across laps; reversing over the line doesn't award a lap. |
| Time Trial | [time_trial.gd](../game/time_trial.gd) interpolates gate crossings and records the best valid lap. Its replay is drawn separately from the racers, so it can't collide. |

## Editing circuits

The [catalogue](../game/data/circuits.json) sets the order of the circuit picker. The game and the [course generator](../tools/courses.py) both read it.

![Time Trial circuit picker with the three maps and separate personal bests](circuit-select.png)

| Change | Where to edit | Regenerate |
| --- | --- | --- |
| Menu order, title, vehicle, music or poster choice | Catalogue entry. `poster` and `music` are filename stems. | No, if the assets already exist. |
| Route, surface, width, kerbs, boosts or slicks | Catalogue entry. | `tools\courses.py` |
| Props and solid obstacles | Placement in `tools\courses.py`; drawings in [props.py](../tools/props.py). | `tools\courses.py` and any [posters](../tools/posters.py) that use changed props. |
| Rolling orange position and timing | `rolling_oranges` in the catalogue. Motion and collision response live in `race.gd`. | No. The oranges move at runtime. |
| Vehicle and orange sprites, pixel font or title art | [pixels.py](../tools/pixels.py) | `tools\pixels.py` |
| Tunes and effects | [sound.py](../tools/sound.py) | `tools\sound.py` |

`route` is a list of `[x, y]` points on a 2304 x 1536 surface. The generator joins the last point to the first. Start with a straight heading right through the first point. Leave room behind it for the grid and the 144-pixel Time Trial run-up. `width` is the distance from the centre line to **one** edge. The track PNG adds a margin of 384 pixels horizontally and 256 vertically on each side. Don't include that margin in the route coordinates.

`boosts` and `slicks` use `[fraction of lap, sideways offset in pixels]`. Positive offsets go to the driver's right. For example, `[0.205, -18]` places a boost about a fifth of the way round, 18 pixels left of centre.

The second orange on Toast Rack Twist is defined as:

```json
{"at": 0.874, "period": 3.2, "tilt_degrees": 23, "extent": 80}
```

It crosses the track 87.4% of the way round. It takes 3.2 seconds to roll out and back, travelling 80 pixels either side of centre on a line tilted 23 degrees from perpendicular. The first orange uses the default perpendicular path. Both bounce the player and rivals. Only the player's collisions make a sound. There is no warning tone.

For a new circuit, choose a unique `id`, add the catalogue entry and register its scenery function in `Course.bake()`. A non-zero radius passed to `Course.obstacle()` creates a collision circle; zero is decorative. The generator writes two matching files per circuit: `game\art\<id>.png` and `game\data\tracks\<id>.json`. Commit them together. Both [export presets](../game/export_presets.cfg) must include the catalogue and layout JSON.

To regenerate everything, use Python 3.11 with Pillow and NumPy. Run only the relevant commands for a smaller change:

```powershell
py -3.11 .\tools\pixels.py
py -3.11 .\tools\posters.py
py -3.11 .\tools\courses.py
py -3.11 .\tools\sound.py
```

## Records and ghosts

Godot stores settings and records in `user://pintsize.cfg`. Quick Race uses `quick/<id>` and falls back to the original title-based records. Time Trial uses `trial/<id>/<revision>`. The revision is the first 16 hex digits of the SHA-256 hash of the generated layout text after trimming its ends. Reformatting the JSON can therefore hide a previous ghost. Changing only a menu title or a runtime orange setting does not change the revision.

The ghost stores timed positions and headings, not input events. The first forward crossing starts the clock. Both intermediate splits are cumulative from that crossing. A rescue invalidates the lap but leaves the previous best intact. Retry resets the run-up without clearing records.

## Automated checks

On a fresh checkout, import first. With the Godot executable on `PATH`, run the relevant suites:

```powershell
godot --headless --path game --import
godot --headless --path game --script res://tests/race_test.gd
godot --headless --path game --script res://tests/time_trial_test.gd
godot --headless --path game --script res://tests/controls_test.gd
```

- [Race](../game/tests/race_test.gd): complete three laps on each circuit, check finishing order, steering, pedals, recovery, obstacles and orange impact sounds.
- [Time Trial](../game/tests/time_trial_test.gd): check start and split timing, beat a ghost, void a lap and reload records on every circuit.
- [Controls](../game/tests/controls_test.gd): exercise menu navigation, keyboard and simulated pad events, dead zones, disconnect recovery and legacy records.

## Playtest checklist

Run on Windows and in a desktop browser. Use a spare profile if you don't want to replace personal bests.

1. Use a physical pad from the main menu onwards. Check the live meters in **Controls**, adjust the dead zone, restart and confirm the setting persists.
2. Drive the 4x4 and boat. Try partial throttle, braking, reverse, steering and rescue. Disconnect the active pad and check the game stays paused until you resume. Try a second pad and keyboard fallback.
3. Finish a Quick Race, choose **Next Course** and check that the last circuit wraps to the first. On Toast Rack Twist, try hitting an orange directly and clipping its side.
4. In Time Trial, wait before crossing the line, set a lap and beat it. Pause, hide and restore the ghost, then retry. Reopen the game and confirm the faster ghost returns without changing the Quick Race times.
