extends "res://screen.gd"

const World = preload("res://world.gd")
const Sound = preload("res://sound.gd")
const SAVE := "user://pintsize.cfg"

var world := World.new()
var sound := Sound.new()
var prefs := ConfigFile.new()


func _ready() -> void:
	world.z_index = -1
	world.hide()
	add_child(world)
	add_child(sound)
	prefs.load(SAVE)
	for i in range(2):
		best_lap[i] = prefs.get_value(TITLES[i], "lap", 0.0)
		best_race[i] = prefs.get_value(TITLES[i], "race", 0.0)
	muted = prefs.get_value("settings", "muted", false)
	AudioServer.set_bus_mute(0, muted)
	sound.theme("menu")


func _mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	prefs.set_value("settings", "muted", muted)
	prefs.save(SAVE)


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _select(id: int) -> void:
	if course != id:
		course = id
		sound.play("select")


func _start() -> void:
	race = Race.new(course == 1)
	race.cue.connect(sound.play)
	world.start(race)
	make_map()
	page = Page.RACE
	countdown = 3.0
	record = false
	sound.pause(false)
	sound.theme("bath" if course == 1 else "table")
	sound.play("tick")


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
			course = 1 - course
		_start()


func _lap() -> void:
	var split: float = race.player.laps.back()
	if best_lap[course] == 0 or split < best_lap[course]:
		best_lap[course] = split
		prefs.set_value(TITLES[course], "lap", split)
	if race.player.finish > 0:
		page = Page.FINISH
		choice = 0
		sound.motor.stop()
		sound.music.volume_db = -24
		record = best_race[course] == 0 or race.player.finish < best_race[course]
		if record:
			best_race[course] = race.player.finish
			prefs.set_value(TITLES[course], "race", race.player.finish)
	prefs.save(SAVE)


func _key_press(code: Key) -> void:
	var accept := code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if code == KEY_M:
		_mute()
	elif code == KEY_F:
		_fullscreen()
	elif page == Page.PICK:
		if code in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D, KEY_TAB]:
			_select(1 - course)
		elif accept:
			_start()
		elif code == KEY_H:
			page = Page.HELP
	elif page == Page.HELP:
		if accept or code in [KEY_H, KEY_ESCAPE]:
			page = Page.PICK
	elif page == Page.RACE:
		if code in [KEY_ESCAPE, KEY_P]:
			_pause()
		elif code == KEY_R and countdown == 0:
			race.rescue(race.player)
	elif accept:
		_option()
	elif code == KEY_ESCAPE or (code == KEY_P and page == Page.PAUSE):
		if page == Page.PAUSE:
			_pause()
		else:
			_picker_return()
	elif code in [KEY_DOWN, KEY_UP, KEY_S, KEY_W, KEY_TAB]:
		choice = posmod(choice + (-1 if code in [KEY_UP, KEY_W] else 1), 3)
		sound.play("select")


func _pointer(pos: Vector2, click: bool) -> void:
	var hot := false
	if page == Page.PICK:
		for i in range(2):
			if CARDS[i].has_point(pos):
				hot = true
				_select(i)
				if click:
					_start()
		for rect in [SOUND, FULL, START, HELP]:
			if rect.has_point(pos):
				hot = true
				if click:
					if rect == SOUND:
						_mute()
					elif rect == FULL:
						_fullscreen()
					elif rect == START:
						_start()
					else:
						page = Page.HELP
	elif page == Page.HELP:
		hot = BACK.has_point(pos)
		if hot and click:
			page = Page.PICK
	elif page == Page.PAUSE or page == Page.FINISH:
		for i in range(3):
			if option_rect(i).has_point(pos):
				hot = true
				choice = i
				if click:
					_option()
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot and not click else Input.CURSOR_ARROW)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_key_press(event.keycode)
	elif event is InputEventMouseMotion:
		_pointer(event.position, false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer(event.position, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and page == Page.RACE:
		_pause()


func _drive_input() -> Vector2:
	var left := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var gas := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE)
	var brake := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	return Vector2(int(right) - int(left), int(gas) - int(brake))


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
			race.step(dt, _drive_input())
			if race.player.laps.size() != laps:
				_lap()
			sound.engine(race.player.velocity.length() / race.top_speed)
		world.tick(dt)
	queue_redraw()
