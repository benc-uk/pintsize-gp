# Pintsize GP development roadmap

**Next release: joypad support and Time Trial on both existing circuits.** The first big goal is a four-race Grand Prix worth playing twice. Get the driving right before building a dozen tracks around it.

This is the proposed order of work, not a release calendar. Keep Quick Race available throughout, with every circuit unlocked on Windows and desktop browsers.

## 1. Drive the whole game with a joypad

- [ ] Map driving and menu actions per player in [main.gd](game/main.gd). Keep keyboard and mouse controls. Let each player claim a separate device so local multiplayer does not need another input rewrite.
- [ ] Support analogue steering, D-pad steering, adjustable stick dead zones and progressive throttle and braking. [The simulation](game/race.gd) currently treats the pedals as on or off.
- [ ] Show the relevant button prompts. Pause on disconnection and let the player reconnect or switch to keyboard.

**Ready when:** a player can launch a race, drive, recover, pause, restart and change course without touching the keyboard. Test a physical pad on both platforms. Check that the 4x4 still grips and the boat still slides.

## 2. Give solo players a time to beat

- [ ] Add Time Trial alongside Quick Race. Remove rivals, keep track hazards and give the player a one-button retry.
- [ ] Start timing at the first forward crossing of the line. Show split times and the gap to the player's best lap. A rescue invalidates that lap, not the whole session.
- [ ] Record the best valid lap as timed positions and headings. Replay it as an optional, non-colliding ghost. Save it locally by circuit ID and layout revision, separately from Quick Race records.

**First release check:** beat a ghost on each circuit, restart the game and race the new ghost. Pausing must freeze both clocks. Existing records must survive the update.

## 3. Prove we can add layouts cheaply

The game currently treats the course choice as a table-or-bath switch. A second kitchen route will expose those assumptions before we spend time drawing another environment.

- [ ] Give each circuit a stable ID, environment, route, vehicle, artwork, music and hazards. Use that catalogue in the [generator](tools/courses.py), [course loader](game/circuit.gd), [menus](game/screen.gd) and records. Carry over the two existing courses and their saved times.
- [ ] Build **Toast Rack Twist**, a tight kitchen slalom with short straights and awkward braking decisions. Reuse the scenery, not the racing line.
- [ ] Try a shared camera with two local players on the widest and tightest bends. Learn how much space both drivers need before designing more routes.

**Ready when:** the third circuit works in both modes, has its own minimap and records, and all rivals finish without getting stuck. Adding another kitchen route should not require changing the race rules.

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

Develop on `main`. Leave the [`single-prompt` snapshot](https://github.com/benc-uk/pintsize-gp/tree/single-prompt), `v1.0.0` downloads and [original play link](https://code.benco.io/pintsize-gp/) untouched. For each stable release, [publish both ZIPs](README.md#publish-a-new-version) and check that [Play latest](https://code.benco.io/pintsize-gp/latest/) serves the new game while the original still runs.
