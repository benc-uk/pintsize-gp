# Pintsize GP development roadmap

**Next development task: prototype a shared camera for two local players.** Before drawing a fourth circuit, find out how much room two drivers need on a straight and in the tightest slalom.

| Status | Scope |
| --- | --- |
| Original release | [v1.0.0](https://github.com/benc-uk/pintsize-gp/releases/tag/v1.0.0): Crumb Circuit and Bathtub Blitz, single-player racing, keyboard and mouse. |
| [Latest web build](https://code.benco.io/pintsize-gp/latest/) from `main` | Quick Race, Time Trial, joypad support and Toast Rack Twist. All three circuits are open in both modes. |
| Before the next tagged release | [Playtest a physical joypad](docs/development.md#playtest-checklist) on Windows and in a desktop browser. Simulated input covers the controls but not how they feel. |
| First championship | Four circuits, three rival drivers, three difficulty classes. |

This is the proposed order of work, not a release calendar. Keep every circuit available in Quick Race on Windows and desktop browsers.

## 1. Drive the whole game with a joypad

- [x] Map driving and menu actions [per driver](game/controls.gd). Keep keyboard and mouse controls and isolate the active pad from other controllers.
- [x] Steer with Left/Right and use X to accelerate and Z to brake or reverse. Keep WASD and Space as alternatives.
- [x] Support analogue steering, D-pad steering, adjustable stick dead zones and [progressive throttle and braking](game/race.gd).
- [x] Show the relevant button prompts. Pause on disconnection and let the player reconnect or switch to keyboard.
- [ ] Playtest a physical pad on Windows and in a desktop browser. Start a race, drive, recover, pause, restart and change course without touching the keyboard. Check that the 4x4 still grips and the boat still slides.

## 2. Give solo players a time to beat

- [x] Add Time Trial alongside Quick Race in the main menu. Remove rivals, keep track hazards and give the player a one-button retry.
- [x] Start timing at the first forward crossing of the line. Show split times and the gap to the player's best lap. A rescue invalidates that lap, not the whole session.
- [x] Record the best valid lap as timed positions and headings. Replay it as an optional, non-colliding ghost. Save it locally by circuit ID and layout revision, separately from Quick Race records.
- [x] Beat a ghost on each circuit, reload the game and race the new ghost. Verify that pausing freezes both clocks and that existing Quick Race records survive.

## 3. Prove we can add layouts cheaply

- [x] Give each circuit a stable ID, environment, route, vehicle, artwork, music and hazards. Use the [catalogue](game/data/circuits.json) in the [generator](tools/courses.py), [course loader](game/circuit.gd), [menus](game/screen.gd) and records. Carry over the two existing courses and their saved times.
- [x] Build **Toast Rack Twist**, a tight kitchen slalom with short straights and awkward braking decisions. Reuse the scenery, not the racing line.
- [x] Show all three routes in the picker with a minimap and separate times. Check that all four racers finish each circuit without needing a rescue.
- [x] Add two rolling oranges to Toast Rack Twist. Give players and rivals the same bounce, use repeatable Time Trial timing and play a sound only on player impact.

### Next: shared camera prototype

- [ ] Assign two devices to two drivers and try a shared view on Crumb Circuit and Toast Rack Twist. Start with keyboard plus pad, then try two pads.
- [ ] Compare visibility when the cars run side by side, enter a hairpin at different speeds or separate after a collision. Include a rescue and a lap-line crossing.
- [ ] Decide how far the drivers can separate before the camera hides the next bend or makes the cars hard to read. Use that limit when designing Circuit Breaker.

This is a camera experiment, not the full [head-to-head mode](#7-ship-local-head-to-head). Leave scoring and rematches until then.

## 4. Add a new environment

Build **Circuit Breaker** inside a beige 1990s PC. Race along motherboard traces between expansion slots. A cooling fan pushes vehicles sideways. Show it spinning up early enough for a player to steer into the gust or take a sheltered line.

**Ready when:** all four circuits are playable. A first-time player can see what moved the car, and an experienced player can use the gust to improve a lap. The fan affects rivals too.

## 5. Make rivals worth racing

Give the three rivals recognisable habits: one chases boosts, one takes the safe line and one brakes late to overtake. Tune their decisions before adding championship scoring.

**A cup selects the circuits. A class sets the difficulty.** Offer every class on every cup and in Quick Race. Keep vehicle physics identical across classes. No hidden speed boosts for trailing rivals.

| Class | Rival behaviour | Playtest target |
| --- | --- | --- |
| Bronze | Brake early, leave room and miss some boosts | A newcomer can recover from a mistake. |
| Silver | Take cleaner lines and pass when gaps open | A consistent driver can win without a perfect lap. |
| Gold | Contest shortcuts and time passes around hazards | Winning takes clean laps and good decisions. |

Extend the [race checks](game/tests/race_test.gd) to cover every circuit and class. Compare finishing times, collisions and rescues. Use human playtests to judge fairness.

## 6. Run the first Grand Prix

**Opening cup:** Crumb Circuit, Bathtub Blitz, Toast Rack Twist, Circuit Breaker.

- [ ] Keep the same rivals for all four races. Start with 5, 3, 2 and 1 points for first to fourth. Break ties by wins, then by finishing order in the last race.
- [ ] Show standings between races, save progress and award a trophy per cup and class. Keep a bad result in the standings rather than forcing a restart.

**Ready when:** a player can lose the opener, resume the cup after quitting and still win the trophy. Check tied scores and make the deciding result clear.

## 7. Ship local head-to-head

Start with two players, one screen and short sprints. Pull far enough ahead to score, regroup at a safe point and go again. Try first to five. Support two pads or keyboard plus pad.

**Ready when:** the camera gives both players time to react. A corner, crossing or rescue cannot award a false point. Test disconnects and rematches on both platforms.

## 8. Grow to three cups

Aim for **four environments with three distinct layouts each**, arranged into three four-race cups. Keep the opening cup and add eight routes. Each layout should change a driving decision, not just move the hazards or reverse the route.

| Environment | Fast route | Technical route | Risk versus reward |
| --- | --- | --- | --- |
| Kitchen table | Crumb Circuit | Toast Rack Twist | Narrow chopping board bridge or a longer run round the plates |
| Bathtub | Bathtub Blitz | Staggered buoy gates | Cut close to a whirlpool or take clear water |
| Inside a PC | Circuit Breaker | Weave between memory slots | Cross a fan blast to catch a boost |
| Freezer | Freezer Burn on sheet ice | Brake on patches of frozen waffle | Dodge rolling peas for a shorter line |

Leave online multiplayer, a public track editor and a 24-circuit campaign until the first cups and local multiplayer have earned repeat plays.

## Keep the experiment playable

Develop on `main`. [Play latest](https://code.benco.io/pintsize-gp/latest/) follows successful web builds from that branch. Leave the [`single-prompt` snapshot](https://github.com/benc-uk/pintsize-gp/tree/single-prompt), `v1.0.0` downloads and [original play link](https://code.benco.io/pintsize-gp/) untouched. For a stable release, [publish both ZIPs](README.md#publish-a-new-version) separately.
