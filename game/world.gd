extends Node2D

const Race = preload("res://race.gd")
const RACERS = preload("res://art/racers.png")
const ORANGE = preload("res://art/rolling_orange.png")
const ORANGE_SPRITE_RADIUS := 32.0
const CENTRE := Vector2(320, 180)
const MARGIN := Vector2(384, 256)


class Particle:
	var pos: Vector2
	var velocity: Vector2
	var streak: Vector2
	var colour: Color
	var time: float
	var duration: float
	var size: int


var race: Race
var surface: Texture2D
var particles: Array[Particle] = []
var camera: Vector2
var lead: Vector2
var time := 0.0
var frame := 0


func start(next: Race) -> void:
	race = next
	surface = load("res://art/%s.png" % race.circuit.info.id)
	particles.clear()
	lead = Vector2(49, -20)
	camera = (race.player.pos + lead - CENTRE).round()
	time = 0.0
	visible = true
	queue_redraw()


func _emit(pos: Vector2, vel: Vector2, colour: Color, duration: float, size: int,
		streak := Vector2.ZERO) -> void:
	var p := Particle.new()
	p.pos = pos
	p.velocity = vel
	p.streak = streak
	p.colour = colour
	p.time = duration
	p.duration = duration
	p.size = size
	particles.append(p)


func _trails(car: Race.Racer) -> void:
	var speed := car.velocity.length()
	if speed < 20 or car.finish > 0:
		return
	var heading := Vector2.from_angle(car.angle)
	var side := heading.orthogonal()
	var stern := car.pos - heading * 13
	for s in [-1.0, 1.0]:
		var out: Vector2 = side * s
		var tip := stern + out * 7
		if race.circuit.water:
			var spray := out * randf_range(34, 62) - heading * 22
			_emit(tip, spray, Color("ddfaff"), 0.44, 2, out * 2 - heading * 5)
			_emit(stern + out * randf_range(1, 6), spray * 0.4, Color("96edff"), 0.26, 3)
		elif (absf(car.turn) > 0.55 and speed > 120) or car.slide > 0:
			_emit(tip, Vector2.ZERO, Color("75403299"), 0.86, 2, car.velocity / 56)
		if car.offroad > 0 or car.slide > 0:
			var colour := Color("e1fbff") if race.circuit.water else Color("ffdf98")
			_emit(tip, out * randf_range(8, 40), colour, 0.36, randi_range(2, 5))
		if car.boost > 0:
			var fire := Color("4afffc") if frame % 2 else Color("ffea46")
			_emit(tip, -heading * randf_range(35, 84), fire, 0.16, 3, -heading * 9)
		if car.hit > 0.14:
			_emit(car.pos + out * 10, out.rotated(randf_range(-1, 1)) * 100, Color("fff68c"), 0.24, 3)


func tick(dt: float) -> void:
	frame += 1
	time += dt
	var car := race.player
	if race.clock > 0:
		var speed := car.velocity.length()
		var bend := race.circuit.point(car.progress + 150) - race.circuit.point(car.progress)
		var ahead := car.velocity * 0.25 + bend * 0.39 * minf(1, speed / 170)
		ahead.y *= 0.76
		lead = lead.lerp(ahead, 1.0 - exp(-5.8 * dt))
	camera = (car.pos + lead - CENTRE).round()
	if car.hit > 0.08:
		camera += Vector2(randi_range(-2, 2), randi_range(-2, 2))
	for i in range(particles.size() - 1, -1, -1):
		var p := particles[i]
		p.time -= dt
		p.pos += p.velocity * dt
		if p.time <= 0:
			particles.remove_at(i)
	var visible_area := Rect2(camera - Vector2(140, 140), Vector2(920, 640))
	for racer in race.cars:
		if visible_area.has_point(racer.pos):
			_trails(racer)
	queue_redraw()


func _sparkle(pos: Vector2, radius: int, colour: Color) -> void:
	draw_rect(Rect2(pos.x - radius, pos.y, radius * 2 + 1, 1), colour)
	draw_rect(Rect2(pos.x, pos.y - radius, 1, radius * 2 + 1), colour)


func _water_detail() -> void:
	var course := race.circuit
	for i in range(0, course.path.size(), 3):
		var phase := sin(time * 3 + i * 14.7)
		if phase < 0.31:
			continue
		var pos := course.at(i * course.step, posmod(i * 31, 164) - 82) - camera
		if not Rect2(0, 0, 640, 360).has_point(pos):
			continue
		pos.x += 5 * sin(i + time * 2)
		if phase > 0.94:
			_sparkle(pos.round(), 2, Color("efffff"))
		else:
			draw_rect(Rect2(pos.round(), Vector2(6 * phase, 1)), Color("7ef2ff"))
	for whirl in course.slicks:
		var centre := course.at(whirl.x, whirl.y) - camera
		for i in range(3):
			var angle := 3.8 * time + i * 2.1
			draw_arc(centre, 11 + i * 8, angle, angle + 2.1, 15, Color("a6f9ff"), 2)


func _timing_gates() -> void:
	var course := race.circuit
	for sector in range(1, Race.TimeTrial.SECTORS):
		var distance := course.length * sector / Race.TimeTrial.SECTORS
		var pos := course.point(distance) - camera
		if not Rect2(-110, -110, 860, 580).has_point(pos):
			continue
		draw_set_transform(pos, course.forward(distance).angle())
		for i in range(-int(course.half_width)+5, int(course.half_width)-5, 10):
			draw_rect(Rect2(-2,i,4,6), Color("11204f"))
			draw_rect(Rect2(-1,i,2,6), Color("9effff"))
		for side in [-1, 1]:
			var y: float = course.half_width * side
			draw_rect(Rect2(-10,y-8,20,16), Color("11204f"))
			for i in range(sector):
				draw_rect(Rect2(1-sector*3+i*6,y-5,4,10), Color("69f5fd"))
		draw_set_transform(Vector2.ZERO)


func _ghost() -> void:
	var frame_pose := race.trial.best.pose_at(race.trial.elapsed)
	var pos := (Vector2(frame_pose.x, frame_pose.y) - camera).round()
	if not Rect2(-35, -35, 710, 430).has_point(pos):
		return
	draw_set_transform(pos, snappedf(frame_pose.z, TAU / 96))
	var sprite := Rect2(40, 40 if race.circuit.boat else 0, 40, 40)
	var rect := Rect2(-20, -20, 40, 40)
	draw_texture_rect_region(RACERS, rect.grow(2), sprite, Color(0.5, 4.0, 4.0, 0.35))
	draw_texture_rect_region(RACERS, rect, sprite, Color(0.65, 1.8, 1.3, 0.65))
	draw_set_transform(Vector2.ZERO)


func _rolling_orange(fruit: Race.RollingOrange) -> void:
	var pos := (fruit.pos - camera).round()
	var size := ORANGE.get_height()
	var half := size * 0.5 * fruit.RADIUS / ORANGE_SPRITE_RADIUS
	if not Rect2(Vector2.ZERO, CENTRE * 2).grow(half + 8).has_point(pos):
		return
	# Travel sets the rotation, so the peel slows down and rolls back with the fruit.
	var count := ORANGE.get_width() / size
	var index := posmod(roundi(fruit.offset * count / (TAU * fruit.RADIUS)), count)
	var src := Rect2(index * size, 0, size, size)
	var dest := Rect2(-half, -half, half * 2, half * 2)
	var angle := fruit.axis.angle() - PI / 2
	draw_set_transform(pos + Vector2(5, 8), angle)
	draw_texture_rect_region(ORANGE, dest, src, Color("69243188"))
	draw_set_transform(pos, angle)
	draw_texture_rect_region(ORANGE, dest, src)
	draw_set_transform(Vector2.ZERO)


func _vehicle(car: Race.Racer) -> void:
	if car.finish > 0 and car != race.player:
		return
	var pos := (car.pos - camera).round()
	if not Rect2(-35, -35, 710, 430).has_point(pos):
		return
	var angle := snappedf(car.angle, TAU / 96)
	var size := Vector2.ONE
	if car.rescue > 0:
		angle += car.rescue * 14
		size *= car.rescue / 0.55
	var tint := Color.WHITE
	if car.ghost > 0 and frame % 8 < 4:
		tint.a = 0.47
	var sprite := Rect2(car.id * 40, 40 if race.circuit.boat else 0, 40, 40)
	var rect := Rect2(-20, -20, 40, 40)
	draw_set_transform(pos + Vector2(3, 4), angle, size)
	draw_texture_rect_region(RACERS, rect, sprite, Color("1c123880"))
	if race.circuit.water:
		pos.y += roundf(sin(time * 5 + car.id))
	draw_set_transform(pos, angle, size)
	draw_texture_rect_region(RACERS, rect, sprite, tint)
	draw_set_transform(Vector2.ZERO)
	if car == race.player:
		if race.clock == 0:
			for i in range(4):
				var a := i * PI * 0.5 + 0.4
				draw_arc(pos, 23 + sin(time*6), a, a + 0.77, 8, Color("ffef57"), 3)
			return
		var arrow := pos + Vector2(0, -30 + roundf(sin(time * 6) * 2))
		var points := PackedVector2Array([arrow + Vector2(-8, -3), arrow + Vector2(8, -3),
				arrow + Vector2(0, 6)])
		draw_colored_polygon(points, Color("171331"))
		draw_colored_polygon([arrow + Vector2(-5, -2), arrow + Vector2(5, -2),
				arrow + Vector2(0, 3)], Color("ffeb48"))


func _draw() -> void:
	if not race:
		return
	draw_texture(surface, -camera - MARGIN)
	if race.circuit.water:
		_water_detail()
	if race.trial:
		_timing_gates()
	for pad in race.circuit.boosts:
		var progress := fposmod(time * 1.9, 1.0)
		for side in [-1, 1]:
			var pos := race.circuit.at(pad.x - 24 + 48 * progress, pad.y + 23 * side)
			_sparkle((pos - camera).round(), 3, Color("fffcc8"))
	for p in particles:
		var alpha := minf(1, p.time * 1.6 / p.duration)
		var colour := Color(p.colour, alpha * p.colour.a)
		var at := (p.pos - camera).round()
		if p.streak == Vector2.ZERO:
			draw_rect(Rect2(at, Vector2.ONE * p.size), colour)
		else:
			draw_line(at, at + p.streak, colour, p.size)
	if race.trial and race.trial.ghost_visible():
		_ghost()
	for i in range(race.cars.size() - 1, -1, -1):
		_vehicle(race.cars[i])
	for fruit in race.oranges:
		_rolling_orange(fruit)
