extends Node2D

const Race = preload("res://race.gd")
const Circuit = preload("res://circuit.gd")
const TimeTrial = preload("res://time_trial.gd")
const Controls = preload("res://controls.gd")
const LETTERS = preload("res://art/type.png")
const BACKDROP = preload("res://art/menu.png")
const LOGO = preload("res://art/title.png")
const ORDINAL := ["1ST", "2ND", "3RD", "4TH"]
const HOME_ITEMS := ["QUICK RACE", "TIME TRIAL", "CONTROLS"]
const PAUSE_ITEMS := ["RESUME", "RESTART", "COURSE SELECT"]
const TRIAL_ITEMS := ["RESUME", "RETRY", "COURSE SELECT"]
const FINISH_ITEMS := ["RACE AGAIN", "NEXT COURSE", "COURSE SELECT"]
const PAINT := [Color("ff3847"), Color("3f8bff"), Color("ffd322"), Color("15ec89")]
const INK := Color("100e2b")
const NAVY := Color("202151")
const PURPLE := Color("4a508f")
const LIGHT := Color("acbaf1")
const PAPER := Color("fff9de")
const CYAN := Color("69f5fd")
const GOLD := Color("ffdf3b")
const ORANGE := Color("f78b27")
const RED := Color("f2424f")
const CARDS_PER_PAGE := 3
const PREV_COURSE := Rect2(193, 79, 49, 26)
const NEXT_COURSE := Rect2(398, 79, 49, 26)
const MAP_CENTRE := Vector2(67, 317)
const START := Rect2(211, 300, 218, 41)
const PICK_BACK := Rect2(36, 304, 133, 33)
const HELP := Rect2(471, 304, 133, 33)
const SOUND := Rect2(14, 14, 54, 26)
const FULL := Rect2(572, 14, 54, 26)
const BACK := Rect2(237, 274, 166, 31)
const CALIBRATION_Y := 226
const LESS := Rect2(260, CALIBRATION_Y + 9, 22, 19)
const MORE := Rect2(324, CALIBRATION_Y + 9, 22, 19)
const PAUSE_HELP := Rect2(264, 144, 112, 22)
const PAUSE_GHOST := Rect2(325, 144, 121, 22)
const TRIAL_BUTTONS := [Rect2(164,324,86,26), Rect2(256,324,124,26), Rect2(386,324,90,26)]

enum Page { HOME, PICK, HELP, RACE, PAUSE, FINISH }
enum Mode { QUICK, TRIAL }

var page := Page.HOME
var help_from := Page.HOME
var home_choice := 0
var mode := Mode.QUICK
var controls := Controls.new()
var pad_lost := false
var course := 0
var choice := 0
var race: Race
var elapsed := 0.0
var countdown := 0.0
var circuits: Array[Circuit] = []
var posters: Array[Texture2D] = []
var maps: Array[PackedVector2Array] = []
var best_lap: Array[float] = []
var best_race: Array[float] = []
var trial_records: Array[TimeTrial.Record] = []
var ghost_enabled := true
var record := false
var muted := false


func _text(value: String, x: int, y: int, size := 1, tint := PAPER, centre := false, gap := 0) -> void:
	var advance := size * 6 + gap
	if centre:
		x -= floori((value.length() * advance - gap - size) / 2.0)
	for i in range(value.length()):
		var c := value.unicode_at(i)
		if c != 32:
			var source := Rect2(c % 16 * 6, (c >> 4) * 8, 5, 7)
			var dest := Rect2(x, y, 5 * size, 7 * size)
			draw_texture_rect_region(LETTERS, dest, source, tint)
			if size > 1 and gap >= 0:
				dest.position.x += 1
				draw_texture_rect_region(LETTERS, dest, source, tint)
		x += advance


func _box(rect: Rect2, colour: Color, cut := 3) -> void:
	var l := rect.position.x
	var r := rect.end.x
	var t := rect.position.y
	var b := rect.end.y
	draw_colored_polygon([Vector2(l+cut,t), Vector2(r-cut,t), Vector2(r,t+cut),
			Vector2(r,b-cut), Vector2(r-cut,b), Vector2(l+cut,b), Vector2(l,b-cut), Vector2(l,t+cut)], colour)


func _key(value: String, x: int, y: int, width := 19, fill := PAPER) -> void:
	_box(Rect2(x, y, width, 17), Color("666caa"), 2)
	_box(Rect2(x, y, width, 15), fill, 2)
	_text(value, x + (width >> 1), y + 4, 1, INK, true)


func _stamp(seconds: float) -> String:
	if seconds <= 0:
		return "-:--.--"
	var cs := floori(seconds * 100)
	return "%d:%02d.%02d" % [floori(cs / 6000.0), floori(cs / 100.0) % 60, cs % 100]


func _chequers(x: int, y: int, cols: int, rows: int, cell: int) -> void:
	for i in range(cols):
		for j in range(rows):
			if (i+j) % 2 == 0:
				draw_rect(Rect2(x + i * cell, y + j * cell, cell, cell), PAPER)


func _toggle(rect: Rect2, sound: bool) -> void:
	_box(rect, INK)
	_box(rect.grow(-1), PURPLE if rect.has_point(get_local_mouse_position()) else NAVY)
	var x := int(rect.position.x) + 5
	var y := int(rect.position.y) + 5
	if controls.using_pad:
		_key("LB" if sound else "RB", x, y, 19, CYAN)
	else:
		_key("M" if sound else "F", x, y, 15, LIGHT)
	x += 23
	if sound:
		draw_rect(Rect2(x,y+5,4,6), PAPER)
		draw_colored_polygon([Vector2(x+3,y+5), Vector2(x+8,y+1), Vector2(x+8,y+15), Vector2(x+3,y+11)], PAPER)
		if muted:
			_text("X", x+11, y+5, 1, RED)
		else:
			draw_arc(Vector2(x+6,y+8), 6, -0.62, 0.62, 5, CYAN, 2)
			draw_arc(Vector2(x+6,y+8), 10, -0.62, 0.62, 7, CYAN, 2)
	else:
		draw_rect(Rect2(x,y+1,15,14), PAPER, false, 2)
		draw_rect(Rect2(x-2,y+6,19,4), NAVY)
		draw_rect(Rect2(x+5,y-1,5,18), NAVY)


func visible_courses() -> Array:
	var first := course - course % CARDS_PER_PAGE
	return range(first, mini(first + CARDS_PER_PAGE, circuits.size()))


func card_rect(id: int) -> Rect2:
	var slot := id % CARDS_PER_PAGE
	var count := mini(CARDS_PER_PAGE, circuits.size() - id + slot)
	var x := 320 - count * 105 + slot * 210 + 4
	return Rect2(x, 107 if id == course else 112, 202, 173)


func _card(id: int) -> void:
	var selected := id == course
	var rect := card_rect(id)
	var entry := circuits[id].info
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var border := GOLD if selected else Color("6069b1")
	_box(Rect2(rect.position + Vector2(0,6),rect.size).grow(3), INK, 7)
	_box(rect.grow(2), INK, 6)
	_box(rect, ORANGE if selected else Color("35346b"), 5)
	_box(Rect2(rect.position, rect.size - Vector2(0, 3)), border, 5)
	_box(rect.grow(-3), INK, 3)
	draw_texture_rect(posters[id], Rect2(x+5, y+5, 192, 84), false)
	draw_rect(Rect2(x+5, y+91, 192, 76), NAVY)
	draw_colored_polygon([Vector2(x+5,y+5),Vector2(x+46,y+5),Vector2(x+37,y+23),Vector2(x+5,y+23)], INK)
	_text("%02d" % (id+1), x+15, y+11, 1, border if selected else PAPER, false, 1)
	_text(entry.title, x+101, y+101, 2, INK, true, -1)
	_text(entry.title, x+101, y+99, 2, GOLD if selected else PAPER, true, -1)
	_text("%s  /  %s" % [entry.environment, entry.vehicle], x+101, y+119, 1, LIGHT, true)
	draw_rect(Rect2(x+5,y+132,192,35), Color("191940"))
	var preview := Vector2(x+43, y+149) - MAP_CENTRE * 0.5
	draw_set_transform(preview, 0, Vector2.ONE * 0.5)
	draw_polyline(maps[id], GOLD if selected else LIGHT, 3)
	draw_set_transform(Vector2.ZERO)
	var trial := mode == Mode.TRIAL
	_text("TRIAL BEST" if trial else "BEST LAP", x+134, y+139, 1, CYAN, true, 1)
	_text(_stamp(trial_records[id].time if trial else best_lap[id]), x+134, y+152, 1, PAPER, true, 1)
	if selected:
		draw_rect(Rect2(x+6,y,190,1), PAPER)
		var shine := x + 8 + int(fposmod(elapsed * 83, 186))
		_text("*", shine, y-2, 1, Color.WHITE, true)


func _button(rect: Rect2, label: String, selected: bool) -> void:
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var w := int(rect.size.x)
	var h := int(rect.size.y)
	_box(Rect2(x,y+3,w,h).grow(2), INK, 5)
	_box(rect, ORANGE if selected else PURPLE, 4)
	_box(Rect2(x,y,w,h-3), GOLD if selected else Color("34356f"), 4)
	draw_rect(Rect2(x+5,y+1,w-10,1), PAPER if selected else PURPLE)
	if rect == START:
		if controls.using_pad:
			_key("A", x+23, y+11, 20, PAINT[3])
		else:
			_key("ENTER", x+13, y+11, 40)
		_text(label, x+122, y+12, 2, INK, true)
		_text(">", x+192, y+12, 2, INK)
	else:
		_text(label, x+(w >> 1), y+((h-3) >> 1)-7, 2, INK if selected else PAPER, true)
		if selected:
			_text(">", x+12, y+((h-3) >> 1)-7, 2, INK)


func _header() -> void:
	draw_texture(BACKDROP, Vector2.ZERO)
	draw_texture(LOGO, Vector2(96, 5))
	_toggle(SOUND, true)
	_toggle(FULL, false)


func home_rect(index: int) -> Rect2:
	return Rect2(181, 194 + index * 42, 278, 35)


func _mode_icon(index: int, centre: Vector2, ink: Color) -> void:
	draw_set_transform(centre)
	match index:
		0:
			draw_rect(Rect2(-9,-9,2,19), ink)
			draw_rect(Rect2(-7,-9,16,12), ink, false, 1)
			for x in range(4):
				for y in range(3):
					if (x+y) % 2 == 0:
						draw_rect(Rect2(-7+x*4,-9+y*4,4,4), ink)
		1:
			draw_circle(Vector2(0,1), 8, ink, false, 2)
			draw_rect(Rect2(-3,-11,6,2), ink)
			draw_rect(Rect2(-1,-10,2,3), ink)
			draw_line(Vector2(0,-4), Vector2(0,1), ink, 2)
			draw_line(Vector2(0,1), Vector2(4,3), ink, 2)
		2:
			_box(Rect2(-11,-6,22,13), ink)
			var fill := GOLD if ink == INK else Color("34356f")
			draw_rect(Rect2(-9,-1,7,2), fill)
			draw_rect(Rect2(-7,-3,2,6), fill)
			draw_rect(Rect2(3,1,3,3), fill)
			draw_rect(Rect2(6,-3,3,3), fill)
	draw_set_transform(Vector2.ZERO)


func _home() -> void:
	_header()
	var count := mini(CARDS_PER_PAGE, posters.size())
	var width := 540.0 / count
	for i in range(count):
		var x := 34 + i * width
		var strip := PackedVector2Array([Vector2(x+32,72), Vector2(x+width+32,72),
				Vector2(x+width,184), Vector2(x,184)])
		var uv := PackedVector2Array([Vector2(0.21,0), Vector2(0.915,0), Vector2(0.79,1), Vector2(0.085,1)])
		draw_polygon(strip, [Color.WHITE], uv, posters[i])
		strip.append(strip[0])
		draw_polyline(strip, INK, 6)
	for i in range(count+1):
		var x := 34 + i * width
		draw_line(Vector2(x+32,72), Vector2(x,184), CYAN if i == 0 or i == count else GOLD, 3)
	for i in range(HOME_ITEMS.size()):
		var rect := home_rect(i)
		var selected := home_choice == i
		_button(rect, HOME_ITEMS[i], selected)
		_mode_icon(i, rect.position + Vector2(47,16), INK if selected else CYAN)
		if selected:
			var shift := roundi(2 * sin(elapsed * 6))
			_text(">>", int(rect.end.x)-44+shift, int(rect.position.y)+9, 2, INK)
	if controls.using_pad:
		_key("D-PAD", 214, 329, 40, CYAN)
		_key("A", 342, 329, 19, PAINT[3])
	else:
		_key("^", 213, 329)
		_key("v", 236, 329)
		_key("ENTER", 321, 329, 40)
	_text("CHOOSE", 264, 333, 1, PAPER, false, 1)
	_text("SELECT", 371, 333, 1, PAPER, false, 1)


func _shortcut(rect: Rect2, key: String, label: String, colour := PAPER) -> void:
	_box(rect, PURPLE if rect.has_point(get_local_mouse_position()) else INK)
	var width := maxi(19, key.length()*6+8)
	var x := int(rect.get_center().x) - (width + 9 + label.length()*6) / 2
	var y := int(rect.get_center().y)
	_key(key, x, y-8, width, colour)
	_text(label, x+width+9, y-4)


func _ghost_button(rect: Rect2) -> void:
	_shortcut(rect, "VIEW" if controls.using_pad else "G", "GHOST ON" if ghost_enabled else "GHOST OFF",
			CYAN if ghost_enabled else LIGHT)


func _picker() -> void:
	_header()
	var trial := mode == Mode.TRIAL
	_text("TIME TRIAL" if trial else "QUICK RACE", 320, 86, 2, CYAN if trial else PAPER, true, 1)
	for rect in [PREV_COURSE, NEXT_COURSE]:
		var colour := GOLD if rect.has_point(get_local_mouse_position()) else LIGHT
		_text("<<" if rect == PREV_COURSE else ">>", int(rect.get_center().x), 86, 2, colour, true)
	for i in visible_courses():
		_card(i)
	_shortcut(PICK_BACK, "B" if controls.using_pad else "ESC", "BACK")
	_button(START, "START RUN" if trial else "START RACE", true)
	if trial:
		_ghost_button(HELP)
	else:
		_shortcut(HELP, "Y" if controls.using_pad else "H", "CONTROLS", GOLD)


func _modal(title: String) -> void:
	draw_rect(Rect2(0,0,640,360), Color("080b27ad"))
	_box(Rect2(128,30,384,306), INK, 9)
	_box(Rect2(131,33,378,294), PURPLE, 7)
	_box(Rect2(133,35,374,290), NAVY, 6)
	_box(Rect2(139,41,362,46), INK, 4)
	_chequers(148, 52, 4, 4, 6)
	_chequers(468, 52, 4, 4, 6)
	_text(title, 320, 56, 3, Color("a64637"), true)
	_text(title, 320, 53, 3, GOLD, true)


func _calibration() -> void:
	var y := CALIBRATION_Y
	_box(Rect2(149,y,342,37), INK)
	_text("STICK DEAD ZONE", 158, y+8, 1, CYAN)
	_text("D-PAD [ ]" if controls.using_pad else "[ ] TO ADJUST", 158, y+22, 1, LIGHT)
	_key("-", int(LESS.position.x), int(LESS.position.y), 22, LIGHT if controls.dead_zone == 0 else PAPER)
	_text("%d%%" % controls.dead_zone, 303, y+13, 1, GOLD, true, 1)
	_key("+", int(MORE.position.x), int(MORE.position.y), 22, LIGHT if controls.dead_zone == Controls.MAX_DEAD_ZONE else PAPER)
	var axis := controls.drive()
	_text("STEER", 359, y+8, 1, LIGHT)
	draw_rect(Rect2(398,y+8,82,7), PURPLE)
	draw_rect(Rect2(438 + roundi(axis.x * 40),y+6,3,11), CYAN if axis.x else PAPER)
	_text("BRAKE", 359, y+22, 1, LIGHT)
	_text("GO", 465, y+22, 1, LIGHT)
	draw_rect(Rect2(398,y+22,57,7), PURPLE)
	draw_rect(Rect2(426,y+22,1,7), INK)
	var width := roundi(absf(axis.y) * 28)
	draw_rect(Rect2(426 - width if axis.y < 0 else 427, y+22, width, 7), RED if axis.y < 0 else PAINT[3])


func _instructions() -> void:
	_modal("CONTROLS")
	var pad := controls.using_pad
	_text("KEYBOARD", 207, 97, 1, LIGHT if pad else CYAN, true, 1)
	_text("ACTION", 320, 97, 1, GOLD, true, 1)
	_text("JOYPAD", 433, 97, 1, CYAN if pad else LIGHT, true, 1)
	_text(">", 402 if pad else 170, 97, 1, CYAN)
	var rows := [
		["[ ] / A D", "STEER", "L STICK / D-PAD"],
		["X / W / SPACE", "THROTTLE", "RT / A"],
		["Z / S", "BRAKE / REVERSE", "LT / B"],
		["R", "RESCUE", "X"],
		["ESC / P", "PAUSE", "START"],
		["T", "TRIAL RETRY", "Y"],
		["G", "TRIAL GHOST", "VIEW"],
		["M", "MUTE", "LB"],
		["F", "FULL SCREEN", "RB"],
	]
	for i in range(rows.size()):
		var y := 113 + i*13
		if i % 2 == 0:
			draw_rect(Rect2(149,y-3,342,13), Color("191940"))
		_text(rows[i][0], 207, y, 1, LIGHT if pad else PAPER, true)
		_text(rows[i][1], 320, y, 1, CYAN, true)
		_text(rows[i][2], 433, y, 1, PAPER if pad else LIGHT, true)
	_calibration()
	_button(BACK, "BACK", true)
	_text("B" if pad else "ESC", 380, 282, 1, INK, true)


func _map_position(pos: Vector2) -> Vector2:
	return (MAP_CENTRE + (pos - Vector2(1152, 768)) * 0.049).round()


func make_map(track: Circuit) -> PackedVector2Array:
	var minimap := PackedVector2Array()
	for i in range(0, track.path.size(), 4):
		minimap.append(_map_position(track.path[i]))
	minimap.append(minimap[0])
	return minimap


func _map() -> void:
	var minimap := maps[course]
	_box(Rect2(9,284,116,67), Color("0d102ece"), 7)
	draw_polyline(minimap, INK, 5)
	draw_polyline(minimap, Color("99beef"), 2)
	draw_rect(Rect2(minimap[0] - Vector2(1,4), Vector2(2,8)), PAPER)
	if race.trial:
		for i in range(1, TimeTrial.SECTORS):
			var mark := race.circuit.point(race.circuit.length * i / TimeTrial.SECTORS)
			draw_circle(_map_position(mark), 2, CYAN)
		if race.trial.ghost_visible():
			var ghost := race.trial.best.pose_at(race.trial.elapsed)
			var dot := _map_position(Vector2(ghost.x, ghost.y))
			draw_circle(dot, 5, INK)
			draw_circle(dot, 4, CYAN, false, 2)
	for i in range(race.cars.size()-1,-1,-1):
		var car := race.cars[i]
		var pos := _map_position(car.pos)
		var radius := 4 if i == 0 else 3
		draw_circle(pos, radius+1, INK)
		draw_circle(pos, radius, PAPER if i == 0 else PAINT[i])
		if i == 0:
			draw_circle(pos, 3, PAINT[0])


func _speed() -> void:
	var car := race.player
	var frac := car.velocity.length() / race.top_speed
	var boosting := car.boost > 0
	_box(Rect2(517,314,114,37), Color("100e2bea"), 4)
	_text("BOOST!" if boosting else "SPEED", 527, 321, 1, GOLD if boosting else PAPER)
	_text("%3d" % roundi(frac * 136 * Race.SPEED_SCALE), 573, 321, 1, CYAN)
	_text("KM/H", 597, 321, 1, LIGHT)
	for i in range(16):
		var lit := frac * 12 > i
		var col := GOLD if i >= 12 else CYAN
		draw_rect(Rect2(527+i*6,334,4,10), col if lit else PURPLE)


func _banner(message: String, colour := GOLD) -> void:
	var w := message.length() * 12 + 22
	_box(Rect2(320 - (w >> 1), 56, w, 28), INK, 5)
	_text(message, 320, 63, 2, colour, true)


func _timers(seconds: float, best: float) -> void:
	_box(Rect2(505,9,126,39), INK, 5)
	_text("TIME", 514, 19, 1, CYAN)
	_text(_stamp(maxf(seconds, 0.001)), 581, 15, 2, PAPER, true)
	_text("BEST LAP", 514, 34, 1, LIGHT)
	_text(_stamp(best), 579, 34, 1, GOLD)


func _race_header() -> void:
	var car := race.player
	var place: String = ORDINAL[race.position()-1]
	_box(Rect2(9,9,131,39), INK, 5)
	_box(Rect2(12,12,47,33), GOLD, 3)
	_text(place[0], 17, 18, 3, INK)
	_text(place.substr(1), 38, 18, 1, INK)
	_text("/4", 38, 31, 1, INK)
	_chequers(67, 19, 3, 3, 3)
	_text("LAP", 66, 33, 1, LIGHT)
	_text("%d/%d" % [mini(car.laps.size()+1, Race.LAPS), Race.LAPS], 93, 21, 2)
	_timers(race.clock, best_lap[course])


func _split_row(y: int, label: String, seconds: float, gap: float) -> void:
	_text(label, 254, y, 1, LIGHT)
	_text(_stamp(seconds), 288, y, 1, PAPER)
	if is_finite(gap):
		_text("%+.2f" % gap, 348, y, 1, PAINT[3] if gap <= 0 else Color("ff9086"))
	else:
		_text("--", 348, y, 1, PURPLE)


func _trial_header() -> void:
	var trial := race.trial
	_box(Rect2(9,9,116,39), INK, 5)
	_text("TIME TRIAL", 67, 15, 1, CYAN, true, 2)
	var label := "READY" if trial.lap == 0 else "LAP %02d" % trial.lap
	_text("LAP VOID" if trial.invalid else label, 67, 27, 2, RED if trial.invalid else GOLD, true)
	_timers(trial.elapsed, trial.best.time)
	_box(Rect2(245,9,150,39), INK, 5)
	for i in range(TimeTrial.SECTORS-1):
		var seconds := trial.splits[i] if i < trial.splits.size() else 0.0
		var gap := INF
		if seconds > 0 and trial.best.time > 0 and not trial.invalid:
			gap = seconds - trial.best.splits[i]
		_split_row(14 + i*11, "S%d" % (i+1), seconds, gap)
	_split_row(36, "LAST", trial.last_time, trial.last_gap)
	var pad := controls.using_pad
	_shortcut(TRIAL_BUTTONS[0], "Y" if pad else "T", "RETRY", GOLD)
	_ghost_button(TRIAL_BUTTONS[1])
	_shortcut(TRIAL_BUTTONS[2], "START" if pad else "ESC", "PAUSE")


func _hud() -> void:
	var car := race.player
	var reset := "X RESET" if controls.using_pad else "R RESET"
	if race.trial:
		_trial_header()
	else:
		_race_header()
	_map()
	_speed()
	if countdown > 0:
		_box(Rect2(282,47,76,90), INK, 7)
		for i in range(3):
			var p := Vector2(299 + i*21, 65)
			draw_circle(p, 9, NAVY)
			draw_circle(p, 7, RED if i <= 3-ceili(countdown) else PURPLE)
		var number := str(ceili(countdown))
		_text(number, 320, 86, 6, Color("ab3c36"), true)
		_text(number, 320, 82, 6, GOLD, true)
		_box(Rect2(135,315,370,34), INK, 4)
		_text("YOU ARE RED", 144, 328, 1, Color("ff7773"))
		if controls.using_pad:
			_text("RT GO  LS STEER  LT BRAKE  X RESET  START PAUSE", 216, 328)
		else:
			_text("X DRIVE  [ ] TURN  Z BRAKE  R RESET  ESC PAUSE", 216, 328)
	elif not race.trial and race.clock < 0.85:
		_box(Rect2(263,58,114,54), INK, 6)
		_text("GO!", 320, 68, 5, Color("6eff9c"), true)
	elif car.rescue > 0:
		_banner("RESCUE!")
	elif car.wrong_way > 0.35:
		_banner("WRONG WAY   " + reset, Color("ff736b"))
	elif car.progress < 0 and race.clock > 2 and car.velocity.length() < 5:
		_banner("HOLD RT OR A TO RACE" if controls.using_pad else "HOLD X TO ACCELERATE")
	elif race.trial and race.trial.lap == 0:
		_banner("CROSS THE LINE", CYAN)
	elif race.trial and not race.trial.invalid and race.trial.lap > 1 and race.trial.elapsed < 1.9:
		if race.trial.last_time == 0:
			_banner("LAST LAP VOID", Color("ff9086"))
		elif race.trial.last_improved:
			_banner("NEW BEST  " + _stamp(race.trial.last_time), PAINT[3])
		else:
			_banner("LAST LAP  " + _stamp(race.trial.last_time))
	elif car.laps.size() > 0 and race.clock - car.lap_start < 1.9:
		var label := "FINAL LAP" if car.laps.size() == 2 else "LAP 2"
		_banner("%s  %s" % [label, _stamp(car.laps.back())])
	elif car.slide > 0:
		_banner(race.circuit.info.hazard + "!", Color("ff96a2"))
	elif car.offroad > 0.18:
		_banner("OFF TRACK   " + reset)


func option_rect(index: int) -> Rect2:
	return Rect2(200, 183 + index*39, 240, 31)


func pause_help_rect() -> Rect2:
	return Rect2(196,144,119,22) if race.trial else PAUSE_HELP


func _options() -> void:
	var paused := page == Page.PAUSE
	var pad := controls.using_pad
	if paused:
		_modal("PAUSED")
		if pad_lost:
			_text("JOYPAD DISCONNECTED", 320, 103, 2, GOLD, true)
			_text("RECONNECT AND PRESS START", 320, 132, 1, PAPER, true)
			_text("OR PRESS ENTER TO USE THE KEYBOARD", 320, 151, 1, CYAN, true)
		else:
			_text(race.circuit.info.title, 320, 103, 2, PAPER, true)
			if race.trial:
				var times := "LAST  %s     BEST  %s" % [_stamp(race.trial.last_time), _stamp(race.trial.best.time)]
				_text(times, 320, 131, 1, CYAN, true)
				_ghost_button(PAUSE_GHOST)
			else:
				var tip := "RT DRIVE   LT BRAKE   X RESCUE   START RESUME" if pad else "X DRIVE   Z BRAKE   [ ] STEER   R RESCUE"
				_text(tip, 320, 131, 1, CYAN, true)
			_shortcut(pause_help_rect(), "Y" if pad else "H", "CONTROLS", GOLD)
	else:
		var place := race.position()
		if place == 1:
			for i in range(60):
				var x := i*47 % 640 + sin(elapsed*3.0+i)*14
				var y := fposmod(i*83 + elapsed*(42+i%11*3), 360)
				draw_rect(Rect2(x,y,2+i%3,4), PAINT[i%4])
		_modal("VICTORY!" if place == 1 else ORDINAL[place-1] + " PLACE")
		_text("RACE TIME", 164, 100, 1, LIGHT)
		_text(_stamp(race.player.finish), 164, 115, 2, PAPER)
		_text("NEW RECORD!" if record else "BEST  " + _stamp(best_race[course]), 164, 146, 1, GOLD)
		for i in range(Race.LAPS):
			var lap := race.player.laps[i]
			var colour := GOLD if lap == race.player.laps.min() else PAPER
			_text("LAP %d" % (i+1), 324, 105 + i*21, 1, LIGHT)
			_text(_stamp(lap), 390, 104 + i*21, 1, colour, false, 1)
			if lap == race.player.laps.min():
				_text("*", 456, 104 + i*21, 1, GOLD)
	var labels := PAUSE_ITEMS if paused else FINISH_ITEMS
	if race.trial:
		labels = TRIAL_ITEMS
	for i in range(labels.size()):
		_button(option_rect(i), labels[i], choice == i)
	var hint := "D-PAD  CHOOSE    A  SELECT    B  " if pad else "^ v  CHOOSE    ENTER  SELECT    ESC  "
	_text(hint + ("RESUME" if paused else "MENU"), 320, 306, 1, LIGHT, true)


func _draw() -> void:
	var background := help_from if page == Page.HELP else page
	if background == Page.HOME:
		_home()
	elif background == Page.PICK:
		_picker()
	else:
		_hud()
		if page == Page.PAUSE or page == Page.FINISH:
			_options()
	if page == Page.HELP:
		_instructions()
