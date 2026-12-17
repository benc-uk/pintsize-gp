# Pintsize GP

A single-player, top-down racer that began as a one-prompt AI experiment. Race three rivals over three laps. You're in red. Your best times stay on your device.

| Edition | Browser | Windows (64-bit) | Self-hosting |
| --- | --- | --- | --- |
| [Single-prompt original (v1.0.0)](https://github.com/benc-uk/pintsize-gp/tree/single-prompt) | [Play original](https://code.benco.io/pintsize-gp/) | [Windows ZIP](https://github.com/benc-uk/pintsize-gp/releases/download/v1.0.0/Pintsize-GP-Windows-x64.zip) | [Web ZIP](https://github.com/benc-uk/pintsize-gp/releases/download/v1.0.0/Pintsize-GP-Web.zip) |
| [Latest stable release](https://github.com/benc-uk/pintsize-gp/releases/latest) | [Play latest](https://code.benco.io/pintsize-gp/latest/) | [Windows ZIP](https://github.com/benc-uk/pintsize-gp/releases/latest/download/Pintsize-GP-Windows-x64.zip) | [Web ZIP](https://github.com/benc-uk/pintsize-gp/releases/latest/download/Pintsize-GP-Web.zip) |

The `single-prompt` tag preserves the original game, source and write-up. Development continues on `main`. The latest edition changes only when a new stable release is published.

See the [development roadmap](ROADMAP.md) for the proposed order of work, starting with joypad support and Time Trial.

| Crumb Circuit | Bathtub Blitz |
| :---: | :---: |
| ![Four toy 4x4s racing past toast and a jam spill](docs/crumb-circuit.png) | ![Four powerboats leaving wakes between the buoys](docs/bathtub-blitz.png) |
| Dodge the jam and hit the boost panels. | Turn in early and let the stern slide. |

## The experiment

One reason I ran this experiment was to try **GPT Astra 6.3** (`gpt-6.3-astra`), the AI model I used in GitHub Copilot CLI. I wanted to see how it would handle a whole game rather than an isolated coding task.

I enjoyed playing *Micro Machines* as a teenager. It seemed simple enough to tackle with a single prompt but complex enough to be a challenge, especially with a YouTube link as the main reference.

I also wanted to see how far a single prompt would get me. I didn't pick an engine, write any code or supply the artwork. Here's the original brief, typos and all:

> i want you to develop a game, it can be in any languae or framework it's a 2d top down racer baed on the megadrive game "micro machines" I'll send you a reference video
>
> https://www.youtube.com/watch?v=Sjdx4Xx5MIE
>
> ignore 2p player just give me the boat and kitchen table levels 1 player, more than that is a stretch goal, it needs to be playable windows and web, ignore mobile, do reasrch on games of this era for inspiration, otherwise it's all over to you

**One prompt got me to the first playable build.** That means one game design brief, not one model response. I also told Copilot where to save the project and asked it to carry on. The agent chose the tools, wrote the game, ran it, inspected screenshots and fixed problems along the way.

### What the AI built

- **Driving and opponents.** Copilot chose Godot and wrote the [racing simulation](game/race.gd) in GDScript. The computer drivers use the same steering, throttle, collisions and hazards as the player. On water they aim ahead to account for drift.
- **Tracks and pixel art.** A [Python generator](tools/courses.py) draws each course and exports the same curve as the racing line. The code that places a bend on screen also tells the opponents where to turn. The [sprites](tools/pixels.py), [scenery](tools/props.py) and [course illustrations](tools/posters.py) are drawn in code too.
- **Music and sound.** A [small synthesiser](tools/sound.py) generates the tunes, motors, countdown and effects as WAV files.
- **Playtesting.** Copilot ran [headless races](game/tests/race_test.gd) with digital steering, checked that reversing over the line couldn't earn a lap, and drove the web build in Edge with Playwright.

The video identified the reference game, but the agent couldn't play the footage. It used written sources including [Retro Gamer's interview with the original designers](https://pocketmags.com/us/retro-gamer-magazine/issue-228/articles/1085764/the-evolution-of-the-original-micromachines-scale-miniatures) and [Top Gear's retrospective on Super Sprint](https://www.topgear.com/car-news/gaming/remembering-classic-games-super-sprint-1986). The layouts, artwork and music are original to Pintsize GP.

## Controls

Use a desktop browser with WebGL 2, or extract the Windows ZIP and run `Pintsize GP.exe`. No installer is needed.

| Key | Action |
| --- | --- |
| Left / Right or A / D | Select a course or steer relative to the vehicle |
| Enter | Start or confirm |
| Up / W / Space | Accelerate |
| Down / S | Brake, then reverse |
| R | Return to the track facing the right way |
| Esc / P | Pause, resume, restart or change course |
| H | Show controls on the course selection screen |
| M / F | Toggle sound / full screen |

## Run and build

Open `game\project.godot` in Godot 4.7.2 and press **F5**. The generated art, track data and sound are in Git, so playing from source doesn't require Python.

For Windows and web exports, install the matching Godot export templates. From the repository root in PowerShell:

```powershell
.\build.ps1
```

Use `-Godot` to supply the console executable path if necessary. The script runs the driving checks and writes `build\Pintsize GP.exe`, `build\web` and both release ZIPs. To run just the checks with Godot on your PATH:

```powershell
godot --headless --path game --script res://tests/race_test.gd
```

After exporting, double-click `Play Web.cmd` to serve the web build locally with Python 3. To host either edition elsewhere, extract its web ZIP on a static HTTP or HTTPS server that serves `.wasm` as `application/wasm`.

To regenerate the assets, use Python 3.11 with Pillow and NumPy and run `tools\pixels.py`, `tools\posters.py`, `tools\courses.py` and `tools\sound.py`. Then rebuild.

## Publish a new version

Build the commit you want to release with `.\build.ps1`. Create a new GitHub release with a new version tag such as `v1.1.0`. Attach `build\Pintsize-GP-Windows-x64.zip` and `build\Pintsize-GP-Web.zip` before publishing it as the latest stable release.

The [Pages workflow](.github/workflows/pages.yml) publishes both editions together. It checks the original v1.0.0 ZIP against its SHA-256 hash and extracts it at the original address. Only `/latest/` follows the latest stable web ZIP. Neither edition is rebuilt by Pages. To republish without a new release, run the workflow manually from `main`.

Made with [Godot Engine](https://godotengine.org/). [Engine and third-party licences](https://godotengine.org/license/).
