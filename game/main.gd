extends "res://screen.gd"

const World = preload("res://world.gd")
const Sound = preload("res://sound.gd")
const Action = Controls.Action

var world := World.new()
var sound := Sound.new()
var save_path := "user://pintsize.cfg"
var prefs := ConfigFile.new()


func _ready() -> void:
	world.z_index = -1
	world.hide()
	add_child(world)
	add_child(sound)
	prefs.load(save_path)
	for entry in Circuit.catalogue:
		var track := Circuit.new(entry)
		circuits.append(track)
		posters.append(load("res://art/%s.png" % entry.poster))
		maps.append(make_map(track))
		# Earlier builds stored Quick Race results under the display title.
		best_lap.append(prefs.get_value(track.quick_section, "lap", prefs.get_value(entry.title, "lap", 0.0)))
		best_race.append(prefs.get_value(track.quick_section, "race", prefs.get_value(entry.title, "race", 0.0)))
		var best := TimeTrial.Record.new()
		best.load_best(prefs, track.trial_section)
		trial_records.append(best)
	ghost_enabled = prefs.get_value("settings", "trial_ghost", true)
	muted = prefs.get_value("settings", "muted", false)
	controls.dead_zone = prefs.get_value("settings", "stick_dead_zone_percent", controls.dead_zone)
	Input.joy_connection_changed.connect(_joy_changed)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		controls.claim(pads[0])
	AudioServer.set_bus_mute(0, muted)
	sound.theme("menu")


func _joy_changed(id: int, connected: bool) -> void:
	if connected:
		if not controls.using_pad and (page in [Page.HOME, Page.PICK] or pad_lost):
			controls.claim(id)
			pad_lost = false
		return
	if controls.device != id:
		return
	controls.claim(Controls.KEYBOARD)
	if page == Page.RACE:
		_pause()
	elif page == Page.HELP and help_from == Page.PAUSE:
		page = Page.PAUSE
	if page == Page.PAUSE:
		choice = 0
		pad_lost = true


func _adjust_zone(direction: int) -> void:
	var previous := controls.dead_zone
	controls.dead_zone += direction * 5
	if controls.dead_zone != previous:
		sound.play("select")
		prefs.set_value("settings", "stick_dead_zone_percent", controls.dead_zone)
		prefs.save(save_path)


func _show_controls() -> void:
	help_from = page
	page = Page.HELP
	sound.play("select")


func _toggle_ghost() -> void:
	ghost_enabled = not ghost_enabled
	if race and race.trial:
		race.trial.show_ghost = ghost_enabled
		world.queue_redraw()
	prefs.set_value("settings", "trial_ghost", ghost_enabled)
	prefs.save(save_path)
	sound.play("select")


func _mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	prefs.set_value("settings", "muted", muted)
	prefs.save(save_path)


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _select(id: int) -> void:
	if course != id:
		course = id
		sound.play("select")


func _home_select(index: int) -> void:
	if home_choice != index:
		home_choice = index
		sound.play("select")


func _home_accept() -> void:
	if home_choice == 2:
		_show_controls()
	else:
		mode = Mode.TRIAL if home_choice == 1 else Mode.QUICK
		page = Page.PICK
		sound.play("select")


func _start(retry := false) -> void:
	var solo := mode == Mode.TRIAL
	var track := circuits[course]
	race = Race.new(track, trial_records[course] if solo else null)
	race.cue.connect(sound.play)
	if solo:
		race.trial.show_ghost = ghost_enabled
		race.trial.lap_completed.connect(_trial_lap)
	world.start(race)
	page = Page.RACE
	countdown = 0.0 if solo else 3.0
	record = false
	pad_lost = false
	sound.pause(false)
	if not retry:
		sound.theme(track.info.music, "propeller" if track.boat else "motor")
	sound.play("select" if solo else "tick")


func _trial_lap(improved: bool) -> void:
	if improved:
		trial_records[course].save(prefs, race.circuit.trial_section)
		prefs.save(save_path)
		sound.play("finish")
	elif race.trial.last_time > 0:
		sound.play("lap")


func _picker_return() -> void:
	page = Page.PICK
	world.hide()
	sound.pause(false)
	sound.theme("menu")


func _pause() -> void:
	choice = 0
	page = Page.PAUSE if page == Page.RACE else Page.RACE
	sound.pause(page == Page.PAUSE)


func _option() -> void:
	if choice == 2:
		_picker_return()
	elif page == Page.PAUSE and choice == 0:
		_pause()
	else:
		if page == Page.FINISH and choice == 1:
			course = (course + 1) % circuits.size()
		_start(mode == Mode.TRIAL)


func _lap() -> void:
	var split: float = race.player.laps.back()
	if best_lap[course] == 0 or split < best_lap[course]:
		best_lap[course] = split
		prefs.set_value(race.circuit.quick_section, "lap", split)
	if race.player.finish > 0:
		page = Page.FINISH
		choice = 0
		sound.motor.stop()
		sound.music.volume_db = -24
		record = best_race[course] == 0 or race.player.finish < best_race[course]
		if record:
			best_race[course] = race.player.finish
			prefs.set_value(race.circuit.quick_section, "race", race.player.finish)
	prefs.save(save_path)


func _command(action: Controls.Action) -> void:
	var accept := action == Action.ACCEPT
	var back := action == Action.BACK
	var pause := action == Action.PAUSE
	if action == Action.MUTE:
		_mute()
	elif action == Action.FULLSCREEN:
		_fullscreen()
	elif action == Action.HELP and page in [Page.HOME, Page.PICK, Page.PAUSE]:
		_show_controls()
	elif action == Action.GHOST and mode == Mode.TRIAL and page in [Page.PICK, Page.RACE, Page.PAUSE]:
		_toggle_ghost()
	elif page == Page.HOME:
		if action in [Action.UP, Action.DOWN, Action.NEXT]:
			_home_select(posmod(home_choice + (-1 if action == Action.UP else 1), HOME_ITEMS.size()))
		elif accept or (pause and controls.using_pad):
			_home_accept()
	elif page == Page.PICK:
		if action in [Action.LEFT, Action.RIGHT, Action.NEXT]:
			_select(posmod(course + (-1 if action == Action.LEFT else 1), circuits.size()))
		elif accept or (pause and controls.using_pad):
			_start()
		elif back:
			page = Page.HOME
			sound.play("select")
	elif page == Page.HELP:
		if action in [Action.LEFT, Action.RIGHT]:
			_adjust_zone(1 if action == Action.RIGHT else -1)
		elif accept or back or action == Action.HELP:
			page = help_from
	elif page == Page.RACE:
		if pause or (back and not controls.using_pad):
			_pause()
		elif race.trial and (action == Action.RETRY or (action == Action.HELP and controls.using_pad)):
			_start(true)
		elif action == Action.RESCUE and countdown == 0:
			race.rescue(race.player)
	elif accept:
		_option()
	elif back or (pause and page == Page.PAUSE):
		if page == Page.PAUSE:
			_pause()
		else:
			_picker_return()
	elif action in [Action.DOWN, Action.UP, Action.NEXT]:
		choice = posmod(choice + (-1 if action == Action.UP else 1), 3)
		sound.play("select")


func _pointer(pos: Vector2, click: bool) -> void:
	var hot := false
	if page in [Page.HOME, Page.PICK] and (SOUND.has_point(pos) or FULL.has_point(pos)):
		hot = true
		if click:
			_command(Action.MUTE if SOUND.has_point(pos) else Action.FULLSCREEN)
	elif page == Page.HOME:
		for i in range(HOME_ITEMS.size()):
			if home_rect(i).has_point(pos):
				hot = true
				_home_select(i)
				if click:
					_home_accept()
	elif page == Page.PICK:
		for i in visible_courses():
			if card_rect(i).has_point(pos):
				hot = true
				_select(i)
				if click:
					_start()
		if PREV_COURSE.has_point(pos) or NEXT_COURSE.has_point(pos):
			hot = true
			if click:
				_command(Action.LEFT if PREV_COURSE.has_point(pos) else Action.RIGHT)
		elif PICK_BACK.has_point(pos) or START.has_point(pos) or HELP.has_point(pos):
			hot = true
			if click:
				if PICK_BACK.has_point(pos):
					_command(Action.BACK)
				elif START.has_point(pos):
					_start()
				else:
					_command(Action.GHOST if mode == Mode.TRIAL else Action.HELP)
	elif page == Page.HELP:
		hot = BACK.has_point(pos) or LESS.has_point(pos) or MORE.has_point(pos)
		if click and hot:
			if BACK.has_point(pos):
				page = help_from
			else:
				_adjust_zone(1 if MORE.has_point(pos) else -1)
	elif page == Page.RACE and race.trial:
		for i in range(TRIAL_BUTTONS.size()):
			if TRIAL_BUTTONS[i].has_point(pos):
				hot = true
				if click:
					_command([Action.RETRY, Action.GHOST, Action.PAUSE][i])
	elif page == Page.PAUSE or page == Page.FINISH:
		if page == Page.PAUSE and pause_help_rect().has_point(pos) and not pad_lost:
			hot = true
			if click:
				_show_controls()
		elif page == Page.PAUSE and race.trial and PAUSE_GHOST.has_point(pos) and not pad_lost:
			hot = true
			if click:
				_toggle_ghost()
		for i in range(3):
			if option_rect(i).has_point(pos):
				hot = true
				choice = i
				if click:
					pad_lost = false
					_option()
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot and not click else Input.CURSOR_ARROW)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer(event.position, false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer(event.position, true)
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		# Any pad can join at course select. A second pad cannot take over mid-race.
		var can_claim := page in [Page.HOME, Page.PICK] or not controls.using_pad or event is InputEventKey
		var action := controls.action(event, can_claim)
		if page == Page.HELP and event is InputEventJoypadMotion:
			return
		if action != Action.NONE:
			pad_lost = false
			_command(action)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and page == Page.RACE:
		_pause()


func _physics_process(dt: float) -> void:
	elapsed += dt
	if page == Page.RACE:
		if countdown > 0:
			var previous := ceili(countdown)
			countdown = maxf(0, countdown - dt)
			if previous != ceili(countdown):
				sound.play("go" if countdown == 0 else "tick")
		else:
			var laps := race.player.laps.size()
			race.step(dt, controls.drive())
			if not race.trial and race.player.laps.size() != laps:
				_lap()
			sound.engine(race.player.velocity.length() / race.top_speed)
		world.tick(dt)
	queue_redraw()
