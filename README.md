# Pintsize GP

A single-player, top-down racer for Windows and desktop browsers. Drive a toy 4x4 through breakfast or race a powerboat round the bath. Pintsize GP started as a [one-prompt AI experiment](#the-experiment).

| Edition | Browser | Windows (64-bit) | Self-hosting |
| --- | --- | --- | --- |
| [Single-prompt original (v1.0.0)](https://github.com/benc-uk/pintsize-gp/tree/single-prompt) | [Play original](https://code.benco.io/pintsize-gp/) | [Windows ZIP](https://github.com/benc-uk/pintsize-gp/releases/download/v1.0.0/Pintsize-GP-Windows-x64.zip) | [Web ZIP](https://github.com/benc-uk/pintsize-gp/releases/download/v1.0.0/Pintsize-GP-Web.zip) |
| [Latest stable release](https://github.com/benc-uk/pintsize-gp/releases/latest) | [Play latest](https://code.benco.io/pintsize-gp/latest/) | [Windows ZIP](https://github.com/benc-uk/pintsize-gp/releases/latest/download/Pintsize-GP-Windows-x64.zip) | [Web ZIP](https://github.com/benc-uk/pintsize-gp/releases/latest/download/Pintsize-GP-Web.zip) |

**Playing v1.0.0?** It opens straight on the two original circuits. Steer with Left/Right, accelerate with Up and brake with Down. The [`single-prompt` tag](https://github.com/benc-uk/pintsize-gp/tree/single-prompt) preserves that game and its write-up.

**Playing from `main`?** [Run the project in Godot](#run-and-build) for the mode menu, joypad support, Time Trial and a third circuit. The links above point to releases, not the latest commit.

## Circuits on main

| Crumb Circuit | Bathtub Blitz | Toast Rack Twist |
| :---: | :---: | :---: |
| ![Four toy 4x4s crossing a boost panel on the kitchen table](docs/crumb-circuit.png) | ![Four powerboats leaving wakes between the buoys](docs/bathtub-blitz.png) | ![The red 4x4 threading between a jam jar and a toast rack](docs/toast-rack-twist.png) |
| Dodge the jam and hit the boost panels. | Turn in early and let the stern slide. | Watch for rolling oranges by the pancakes and on the last slalom. |

All three circuits are open in both modes. The [roadmap](ROADMAP.md) covers the next steps towards a four-race Grand Prix.

## The experiment

One reason I ran this experiment was to try **GPT Astra 6.3** (`gpt-6.3-astra`), the AI model I used in GitHub Copilot CLI. I wanted to see how it would handle a whole game rather than an isolated coding task.

I enjoyed playing *Micro Machines* as a teenager. It seemed simple enough to tackle with a single prompt but complex enough to be a challenge, especially with a YouTube link as the main reference.

I also wanted to see how far a single prompt would get me. I didn't pick an engine, write any code or supply the artwork. Here's the original brief, typos and all:

> i want you to develop a game, it can be in any languae or framework it's a 2d top down racer baed on the megadrive game "micro machines" I'll send you a reference video
>
> https://www.youtube.com/watch?v=Sjdx4Xx5MIE
>
> ignore 2p player just give me the boat and kitchen table levels 1 player, more than that is a stretch goal, it needs to be playable windows and web, ignore mobile, do reasrch on games of this era for inspiration, otherwise it's all over to you

**One prompt got me to the first playable build.** That means one game design brief, not one model response. I also told Copilot where to save the project and asked it to carry on. The agent chose the tools, wrote the game, ran it, took screenshots and fixed problems along the way.

The original had Crumb Circuit and Bathtub Blitz. The new controls, solo mode and Toast Rack Twist came later, after playing the game and deciding what to tackle next.

### What the AI built

- **Driving and opponents.** Copilot chose Godot and wrote the [racing simulation](game/race.gd) in GDScript. The computer drivers use the same steering, throttle, collisions and hazards as the player. On water they aim ahead to account for drift.
- **Tracks and pixel art.** A [Python generator](tools/courses.py) draws each course and exports the same curve as the racing line. The code that places a bend on screen also tells the opponents where to turn. The [sprites](tools/pixels.py), [scenery](tools/props.py) and [course illustrations](tools/posters.py) are drawn in code too.
- **Music and sound.** A [small synthesiser](tools/sound.py) generates the tunes, motors, countdown and effects as WAV files.
- **Playtesting.** Copilot ran [headless races](game/tests/race_test.gd) with digital steering, checked that reversing over the line couldn't earn a lap, and drove the web build in Edge with Playwright.

The video identified the reference game, but the agent couldn't play the footage. It used written sources including [Retro Gamer's interview with the original designers](https://pocketmags.com/us/retro-gamer-magazine/issue-228/articles/1085764/the-evolution-of-the-original-micromachines-scale-miniatures) and [Top Gear's retrospective on Super Sprint](https://www.topgear.com/car-news/gaming/remembering-classic-games-super-sprint-1986). The layouts, artwork and music are original to Pintsize GP.

## Play modes on main

- **Quick Race:** three laps against three rivals. You're in red. The game records your fastest lap and best race time.
- **Time Trial:** unlimited solo laps with the usual boosts and hazards. Drive across the start line to start the clock. Cross it again to finish one lap and start the next. A rescue voids only the current lap.

The blue ghost replays your best clean lap. You can drive through it, but not through the oranges. Hiding the ghost doesn't stop recording. Time Trial saves your lap and ghost locally for each layout, separately from Quick Race.

![Time Trial on Toast Rack Twist with the blue ghost ahead and a rolling orange crossing the bend](docs/time-trial.png)

The cyan gates mark two splits. Green means ahead of your best lap, red means behind. Here, the red 4x4 was 0.21 seconds behind at the first gate and 0.49 seconds behind at the second.

## Controls

These are the bindings on `main`. Use the mouse to select menu items or adjust the stick dead zone.

| Action | Keyboard | Joypad (Xbox labels) |
| --- | --- | --- |
| Choose a course or steer | Left / Right or A / D | Left stick or D-pad |
| Navigate menus | Up / Down or W / S | Left stick or D-pad |
| Start or confirm | Enter or Space | A |
| Back | Esc | B |
| Accelerate | X / W / Space | RT or A |
| Brake, then reverse | Z / S | LT or B |
| Recover on the track | R | X |
| Pause or resume | Esc / P | Start |
| Open Controls from the main menu, circuit picker or pause screen | H | Y |
| Retry immediately while driving in Time Trial | T | Y |
| Show or hide the Time Trial ghost | G | View / Select |
| Toggle sound / full screen | M / F | LB / RB |

In a browser, press a button on the pad to let the browser detect it. Squeeze the triggers partway for gentler acceleration or braking. A and B give full throttle and full braking respectively.

Open **Controls** to test steering and pedals. If the car turns with the stick centred, increase the dead zone using D-pad left/right, the arrow keys or the on-screen buttons. It starts at 15% and saves automatically.

Unplugging the active pad pauses the race. Reconnect and press Start, or press Enter to continue on the keyboard.

## Run and build

For a release, use a desktop browser with WebGL 2 or extract the Windows ZIP and run `Pintsize GP.exe`. No installer is needed.

To play the development version, open `game\project.godot` in Godot 4.7.2 and press **F5**. The art, track data and sound are in Git. You don't need Python to run the project in Godot.

To export Windows and web builds, use Godot 4.7.2 with matching export templates. Close any running copy of `build\Pintsize GP.exe`, then run this from the repository root in PowerShell:

```powershell
.\build.ps1
```

The script runs three test suites, then writes `build\Pintsize GP.exe`, `build\web` and both ZIPs. Double-click `Play Web.cmd` to serve the web build locally with Python 3. See the [development guide](docs/development.md) for individual tests, build options and the playtest checklist.

### Edit a circuit

Edit the [circuit catalogue](game/data/circuits.json), not the generated layouts. After changing the route, run `py -3.11 .\tools\courses.py` with Pillow and NumPy available. The [circuit guide](docs/development.md#editing-circuits) explains which settings need regeneration and how to keep the artwork, racing line and records in step.

## Publish a new version

Build the commit you want to release with `.\build.ps1`. Create a new GitHub release with a new version tag such as `v1.1.0`. Attach `build\Pintsize-GP-Windows-x64.zip` and `build\Pintsize-GP-Web.zip` before publishing it as the latest stable release.

The [Pages workflow](.github/workflows/pages.yml) publishes both editions together. It checks the original v1.0.0 ZIP against its SHA-256 hash and extracts it at the original address. Only `/latest/` follows the latest stable web ZIP. Neither edition is rebuilt by Pages. To republish without a new release, run the workflow manually from `main`.

Made with [Godot Engine](https://godotengine.org/). [Engine and third-party licences](https://godotengine.org/license/).
