extends Node2D

const Race = preload("res://race.gd")
const LETTERS = preload("res://art/type.png")
const BACKDROP = preload("res://art/menu.png")
const LOGO = preload("res://art/title.png")
const POSTERS = [preload("res://art/crumb.png"), preload("res://art/bubble.png")]
const TITLES := ["CRUMB CIRCUIT", "BATHTUB BLITZ"]
const VEHICLES := ["KITCHEN TABLE  /  4X4", "BUBBLE BATH  /  POWERBOAT"]
const ORDINAL := ["1ST", "2ND", "3RD", "4TH"]
const PAUSE_ITEMS := ["RESUME", "RESTART", "COURSE SELECT"]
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
const CARDS := [Rect2(42, 108, 266, 173), Rect2(332, 108, 266, 173)]
const START := Rect2(211, 300, 218, 41)
const HELP := Rect2(471, 304, 133, 33)
const SOUND := Rect2(14, 14, 54, 26)
const FULL := Rect2(572, 14, 54, 26)
const BACK := Rect2(237, 274, 166, 31)

enum Page { PICK, HELP, RACE, PAUSE, FINISH }

var page := Page.PICK
var course := 0
var choice := 0
var race: Race
var elapsed := 0.0
var countdown := 0.0
var best_lap: Array[float] = [0.0, 0.0]
var best_race: Array[float] = [0.0, 0.0]
var record := false
var muted := false
var minimap := PackedVector2Array()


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
			if size > 1:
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


func _card(id: int) -> void:
	var selected := id == course
	var rect: Rect2 = CARDS[id]
	rect.position.y += -2 if selected else 3
	var x := int(rect.position.x)
	var y := int(rect.position.y)
	var border := GOLD if selected else Color("6069b1")
	_box(Rect2(rect.position + Vector2(0,6),rect.size).grow(3), INK, 7)
	_box(rect.grow(2), INK, 6)
	_box(rect, ORANGE if selected else Color("35346b"), 5)
	_box(Rect2(rect.position, rect.size - Vector2(0, 3)), border, 5)
	_box(rect.grow(-3), INK, 3)
	draw_texture(POSTERS[id], Vector2(x+5, y+5))
	draw_rect(Rect2(x+5, y+119, 256, 48), NAVY)
	draw_colored_polygon([Vector2(x+5,y+5),Vector2(x+46,y+5),Vector2(x+37,y+23),Vector2(x+5,y+23)], INK)
	_text("0%d" % (id+1), x+15, y+11, 1, border if selected else PAPER, false, 1)
	_text(TITLES[id], x+14, y+129, 2, INK)
	_text(TITLES[id], x+14, y+127, 2, GOLD if selected else PAPER)
	_text(VEHICLES[id], x+14, y+151, 1, LIGHT)
	draw_rect(Rect2(x+182,y+128,1,30), PURPLE)
	_text("BEST LAP", x+221, y+129, 1, CYAN, true)
	_text(_stamp(best_lap[id]), x+221, y+149, 1, PAPER, true, 1)
	if selected:
		draw_rect(Rect2(x+6,y,252,1), PAPER)
		var shine := x + 8 + int(fposmod(elapsed * 83, 248))
		_text("*", shine, y-2, 1, Color.WHITE, true)
		var arrow := 8 - int(roundf(2 * sin(elapsed * 5)))
		_text(">", x-arrow-11, y+79, 2, GOLD)
		_text("<", x+266+arrow, y+79, 2, GOLD)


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
		_key("ENTER", x+13, y+11, 40)
		_text("START RACE", x+63, y+12, 2, INK)
		_text(">", x+192, y+12, 2, INK)
	else:
		_text(label, x+(w >> 1), y+((h-3) >> 1)-7, 2, INK if selected else PAPER, true)
		if selected:
			_text(">", x+12, y+((h-3) >> 1)-7, 2, INK)


func _picker() -> void:
	draw_texture(BACKDROP, Vector2.ZERO)
	draw_texture(LOGO, Vector2(96, 5))
	_toggle(SOUND, true)
	_toggle(FULL, false)
	_text("SELECT CIRCUIT", 320, 88, 1, PAPER, true, 3)
	for x in [188, 395]:
		draw_rect(Rect2(x,91,57,1), Color("626bc0"))
		draw_rect(Rect2(x+13,94,37,1), Color("444791"))
	_card(0)
	_card(1)
	_key("[", 46, 312)
	_key("]", 69, 312)
	_text("CHOOSE", 99, 317, 1, PAPER, false, 1)
	_button(START, "START RACE", true)
	_key("H", 488, 312)
	_text("HOW TO PLAY", 518, 317, 1, GOLD if HELP.has_point(get_local_mouse_position()) else PAPER, false, 1)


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


func _instructions() -> void:
	_modal("HOW TO PLAY")
	_text("3 LAPS  /  3 RIVALS  /  FINISH FIRST", 320, 101, 1, CYAN, true, 1)
	var actions := ["THROTTLE", "BRAKE / REVERSE", "STEER"]
	var keys := [["^", "W"], ["v", "S"], ["[]", "AD"]]
	for i in range(3):
		var y := 124 + i*25
		_key(keys[i][0], 158, y, 24)
		_key(keys[i][1], 187, y, 24)
		_text(actions[i], 221, y+4)
		_key(["R", "ESC", "P"][i], 346, y, 31)
		_text(["RESCUE", "PAUSE / MENU", "PAUSE / RESUME"][i], 388, y+4)
	_box(Rect2(149,203,342,56), INK)
	_text(">>>", 164, 214, 1, GOLD)
	_text("HIT THE YELLOW ARROWS FOR A SPEED BOOST.", 194, 214)
	_text("DODGE JAM AND WHIRLPOOLS. BOATS SLIDE.", 194, 230)
	_text("TURN EARLY AND LIFT OFF FOR TIGHT BENDS.", 194, 243)
	_button(BACK, "BACK", true)


func _map_position(pos: Vector2) -> Vector2:
	return (Vector2(67, 317) + (pos - Vector2(1152, 768)) * 0.049).round()


func make_map() -> void:
	minimap.clear()
	for i in range(0, race.circuit.path.size(), 4):
		minimap.append(_map_position(race.circuit.path[i]))
	minimap.append(minimap[0])


func _map() -> void:
	_box(Rect2(9,284,116,67), Color("0d102ece"), 7)
	draw_polyline(minimap, INK, 5)
	draw_polyline(minimap, Color("99beef"), 2)
	draw_rect(Rect2(minimap[0] - Vector2(1,4), Vector2(2,8)), PAPER)
	for i in range(3,-1,-1):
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


func _hud() -> void:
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
	_box(Rect2(505,9,126,39), INK, 5)
	_text("TIME", 514, 19, 1, CYAN)
	_text(_stamp(maxf(race.clock, 0.001)), 581, 15, 2, PAPER, true)
	_text("BEST LAP", 514, 34, 1, LIGHT)
	_text(_stamp(best_lap[course]), 579, 34, 1, GOLD)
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
		_text("YOU", 144, 328, 1, Color("ff6b67"))
		_text("ARE RED  ^ DRIVE  [ ] TURN  v BRAKE  R RESET  ESC PAUSE", 168, 328)
	elif race.clock < 0.85:
		_box(Rect2(263,58,114,54), INK, 6)
		_text("GO!", 320, 68, 5, Color("6eff9c"), true)
	elif car.rescue > 0:
		_banner("RESCUE!")
	elif car.wrong_way > 0.35:
		_banner("WRONG WAY   R RESET", Color("ff736b"))
	elif car.progress < 0 and race.clock > 2:
		_banner("HOLD ^ OR W TO RACE")
	elif car.laps.size() > 0 and race.clock - car.lap_start < 1.9:
		var label := "FINAL LAP" if car.laps.size() == 2 else "LAP 2"
		_banner("%s  %s" % [label, _stamp(car.laps.back())])
	elif car.slide > 0:
		_banner("WHIRLPOOL!" if course else "JAM!", Color("ff96a2"))
	elif car.offroad > 0.18:
		_banner("OFF TRACK   R RESET")


func option_rect(index: int) -> Rect2:
	return Rect2(200, 183 + index*39, 240, 31)


func _options() -> void:
	var paused := page == Page.PAUSE
	if paused:
		_modal("PAUSED")
		_text(TITLES[course], 320, 103, 2, PAPER, true)
		_text("ARROWS OR WASD TO DRIVE   /   R TO RESCUE", 320, 132, 1, CYAN, true)
		_text("M  SOUND       F  FULLSCREEN       ESC  RESUME", 320, 151, 1, LIGHT, true)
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
	for i in range(labels.size()):
		_button(option_rect(i), labels[i], choice == i)
	_text("^ v  CHOOSE        ENTER  SELECT", 320, 306, 1, LIGHT, true)


func _draw() -> void:
	if page == Page.PICK or page == Page.HELP:
		_picker()
		if page == Page.HELP:
			_instructions()
	else:
		_hud()
		if page == Page.PAUSE or page == Page.FINISH:
			_options()
