extends SceneTree

const Game = preload("res://main.gd")
const PAD := 3
const OTHER := 6
var failed := false


func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed = true


func axis(index: JoyAxis, value: float, device := PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = index
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func press(index: JoyButton, device := PAD) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func set_key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game := Game.new()
	var path := "user://controls-test-%d.cfg" % OS.get_process_id()
	var legacy := ConfigFile.new()
	legacy.set_value("CRUMB CIRCUIT", "lap", 22.3)
	legacy.set_value("BATHTUB BLITZ", "race", 71.5)
	legacy.save(path)
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)

	press(JOY_BUTTON_DPAD_UP)
	press(JOY_BUTTON_A)
	check(game.page == Game.Page.HELP, "Controls must be reachable from the main menu")
	press(JOY_BUTTON_B)
	check(game.page == Game.Page.HOME, "Back must return to the menu that opened Controls")
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	check(game.page == Game.Page.PICK and game.mode == Game.Mode.QUICK, "Quick Race must be first")
	press(JOY_BUTTON_DPAD_LEFT)
	check(game.course == game.circuits.size() - 1, "Left on the first circuit must select the last")
	press(JOY_BUTTON_DPAD_RIGHT)
	check(game.course == 0, "Right on the last circuit must wrap to the first")
	axis(JOY_AXIS_LEFT_X, 0.75)
	axis(JOY_AXIS_LEFT_X, 0.52)
	axis(JOY_AXIS_LEFT_X, 0.90)
	check(game.course == 1, "A held stick must move just one menu item")
	axis(JOY_AXIS_LEFT_X, 0.0)
	press(JOY_BUTTON_Y)
	press(JOY_BUTTON_DPAD_RIGHT)
	axis(JOY_AXIS_LEFT_X, 0.19)
	check(game.controls.drive().x == 0, "The adjusted dead zone must filter stick drift")
	axis(JOY_AXIS_LEFT_X, -0.60)
	check(is_equal_approx(game.controls.drive().x, -0.5), "Scale the remaining stick travel to full lock")
	var saved := ConfigFile.new()
	check(saved.load(path) == OK and saved.get_value("settings", "stick_dead_zone_percent", -1) == 20,
			"Save the dead zone when adjusted")
	axis(JOY_AXIS_LEFT_X, 0)
	press(JOY_BUTTON_B)
	press(JOY_BUTTON_A)
	check(game.page == Game.Page.RACE and game.race.cars.size() == 4 and game.countdown > 0,
			"Quick Race must keep its rivals and countdown")
	check(game.best_lap[0] == 22.3 and game.best_race[1] == 71.5, "Preserve records saved under old course titles")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.55)
	axis(JOY_AXIS_LEFT_X, 1, OTHER)
	press(JOY_BUTTON_START, OTHER)
	Input.joy_connection_changed.emit(OTHER, false)
	var drive := game.controls.drive()
	check(game.page == Game.Page.RACE and drive.x == 0 and drive.y > 0 and drive.y < 1,
			"An unassigned pad must not steer, pause or interrupt partial throttle")
	press(JOY_BUTTON_B)
	check(game.page == Game.Page.RACE, "Braking must not open the pause menu")

	Input.joy_connection_changed.emit(PAD, false)
	check(game.page == Game.Page.PAUSE and game.pad_lost, "Losing the driver must pause the countdown")
	Input.joy_connection_changed.emit(OTHER, true)
	check(game.page == Game.Page.PAUSE and game.controls.device == OTHER, "Reconnecting must not auto-resume")
	press(JOY_BUTTON_START, OTHER)
	check(game.page == Game.Page.RACE, "Start on the replacement pad must resume play")
	Input.joy_connection_changed.emit(OTHER, false)
	set_key(KEY_ENTER, true)
	set_key(KEY_ENTER, false)
	check(game.page == Game.Page.RACE and not game.controls.using_pad, "Enter must resume on keyboard")

	axis(JOY_AXIS_TRIGGER_RIGHT, 0.55)
	set_key(KEY_X, true)
	check(game.controls.drive() == Vector2.DOWN, "X must take over from the pad at full throttle")
	set_key(KEY_LEFT, true)
	check(game.controls.drive() == Vector2(-1, 1), "Steer left while accelerating")
	set_key(KEY_LEFT, false)
	set_key(KEY_X, false)
	set_key(KEY_Z, true)
	set_key(KEY_RIGHT, true)
	check(game.controls.drive() == Vector2(1, -1), "Steer right while braking or reversing")
	set_key(KEY_RIGHT, false)
	set_key(KEY_Z, false)
	for code in [KEY_UP, KEY_DOWN]:
		set_key(code, true)
		check(game.controls.drive() == Vector2.ZERO, "Menu arrows must not operate the pedals")
		set_key(code, false)

	press(JOY_BUTTON_START)
	press(JOY_BUTTON_DPAD_UP)
	press(JOY_BUTTON_A)
	press(JOY_BUTTON_B)
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	check(game.page == Game.Page.PICK and game.mode == Game.Mode.TRIAL, "Select Time Trial from home")
	press(JOY_BUTTON_DPAD_RIGHT)
	press(JOY_BUTTON_BACK)
	press(JOY_BUTTON_A)
	check(game.race.circuit.info.id == "toast" and not game.race.circuit.boat and game.best_lap[game.course] == 0,
			"The new kitchen circuit must have its own record and use the 4x4")
	check(game.race.trial != null and game.countdown == 0 and not game.race.trial.show_ghost,
			"The circuit picker ghost setting must apply immediately to a solo run")
	set_key(KEY_G, true)
	set_key(KEY_G, false)
	check(game.race.trial.show_ghost and game.controls.using_pad, "Toggling the ghost must not steal the pad")
	for frame in range(100):
		game.race.step(1.0/60, Vector2.DOWN)
	var stamp := game.race.trial.elapsed
	press(JOY_BUTTON_START)
	press(JOY_BUTTON_Y)
	game._physics_process(1.0/60)
	press(JOY_BUTTON_B)
	check(game.page == Game.Page.PAUSE and stamp > 0 and game.race.trial.elapsed == stamp,
			"Opening controls from pause must leave the trial paused")
	press(JOY_BUTTON_START)
	press(JOY_BUTTON_Y)
	check(game.race.clock == 0 and game.page == Game.Page.RACE and game.countdown == 0,
			"Retry must go straight back to the run-up without a countdown")

	for voice in game.sound.get_children():
		voice.stop()
	game.queue_free()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await create_timer(0.75).timeout
	quit(int(failed))
