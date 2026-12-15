extends RefCounted

signal cue(effect: String)

const Circuit = preload("res://circuit.gd")
const LAPS := 3
const SPEED_SCALE := 1.10
const TABLE := Rect2(119, 119, 2066, 1298)
const CPU_PACE := [1.0, 0.84, 0.79, 0.74]
const LANES := [0.0, -21.0, 21.0, -5.0]


class Racer:
	var id: int
	var pos: Vector2
	var velocity := Vector2.ZERO
	var angle := 0.0
	var turn := 0.0
	var progress := 0.0
	var offset := 0.0
	var last_clear := 0.0
	var laps: Array[float] = []
	var lap_start := 0.0
	var finish := 0.0
	var boost := 0.0
	var slide := 0.0
	var on_item := false
	var hit := 0.0
	var offroad := 0.0
	var stalled := 0.0
	var wrong_way := 0.0
	var rescue := 0.0
	var ghost := 0.0


var circuit: Circuit
var cars: Array[Racer] = []
var player: Racer
var clock := 0.0
var top_speed: float


func _init(water: bool) -> void:
	circuit = Circuit.new(water)
	top_speed = (210.0 if water else 224.0) * SPEED_SCALE
	for i in range(4):
		var car := Racer.new()
		car.id = i
		car.progress = -48.0 if i < 2 else -104.0
		car.last_clear = car.progress
		car.offset = 25.0 if i % 2 == 0 else -25.0
		car.pos = circuit.at(car.progress, car.offset)
		car.angle = circuit.forward(car.progress).angle()
		cars.append(car)
	player = cars[0]


func position() -> int:
	var place := 1
	for other in cars:
		if other == player:
			continue
		if other.finish > 0.0:
			if player.finish == 0.0 or other.finish < player.finish:
				place += 1
		elif player.finish == 0.0 and other.progress > player.progress:
			place += 1
	return place


func rescue(car: Racer) -> void:
	if car.rescue > 0 or car.finish > 0:
		return
	car.rescue = 0.55
	car.velocity = Vector2.ZERO
	car.boost = 0.0
	car.slide = 0.0
	if car == player:
		cue.emit("rescue")


func _recover(car: Racer, dt: float) -> void:
	car.rescue = maxf(0, car.rescue - dt)
	if car.rescue > 0:
		return
	car.progress = minf(car.last_clear, car.progress)
	car.pos = circuit.point(car.progress)
	car.angle = circuit.forward(car.progress).angle()
	car.offset = 0.0
	car.turn = 0.0
	car.offroad = 0.0
	car.stalled = 0.0
	car.wrong_way = 0.0
	car.ghost = 1.0


func pilot(car: Racer) -> Vector2:
	var speed := car.velocity.length()
	var lead := 42.0 + speed * (0.32 if circuit.water else 0.21)
	var lane: float = LANES[car.id] + sin(car.progress * 0.004 + car.id) * 8.0
	for other in cars:
		var gap := other.progress - car.progress
		if gap > 0 and gap < 65 and absf(other.offset - lane) < 25:
			lane = -28.0 if other.offset >= 0 else 28.0
	# Aim from where the boat's momentum will take it, not where its bow points.
	var drift := car.velocity * 0.38 if circuit.water else Vector2.ZERO
	var target := circuit.at(car.progress + lead + drift.length(), lane)
	var error := angle_difference(car.angle, (target - car.pos - drift).angle())
	var bend := absf(circuit.forward(car.progress).angle_to(circuit.forward(car.progress + lead + 36)))
	var desired := top_speed * float(CPU_PACE[car.id]) * (1.0 - minf(0.32, bend * 0.22))
	var throttle := 1.0 if speed < desired or car.boost > 0 else 0.0
	if speed > desired + 27 and car.boost <= 0:
		throttle = -1.0
	return Vector2(clampf(error * 2.6, -1, 1), throttle)


func _drive(car: Racer, controls: Vector2, dt: float) -> void:
	var water := circuit.water
	var heading := Vector2.from_angle(car.angle)
	var longitudinal := car.velocity.dot(heading)
	var speed := absf(longitudinal)
	var turn_rate := 2.82 if water else 3.35
	if water:
		# The hull keeps yawing briefly after the rudder is released.
		car.turn = lerpf(car.turn, controls.x, 1.0 - exp(-7.5 * dt))
	else:
		car.turn = move_toward(car.turn, controls.x, dt * 13.0)
	var steer := car.turn * turn_rate * clampf(0.46 + speed / 125.0, 0.46, 1.0)
	if longitudinal < -8:
		steer *= -1
	if not water and car == player and absf(controls.x) < 0.01 and longitudinal > 55 and car.slide <= 0:
		# Settle small keyboard corrections without steering through corners for the player.
		var error := angle_difference(car.angle, circuit.forward(car.progress + 18).angle())
		if absf(error) < 0.52:
			steer += clampf(error * 2.7, -0.76, 0.76)
	car.angle = wrapf(car.angle + steer * dt, -PI, PI)
	heading = Vector2.from_angle(car.angle)
	var right := -heading.orthogonal()
	var grip := 1.55 if water else 11.5
	var target := top_speed
	var acceleration := 134.0 if water else 174.0
	if car.boost > 0:
		target *= 1.32
		acceleration = 330.0
	if car.offroad > 0 or car.slide > 0:
		target *= 0.53
		grip *= 0.32
	var forward_speed := car.velocity.dot(heading)
	if controls.y < 0:
		target = -top_speed * 0.34
		acceleration = 300.0 if forward_speed > 0 else 97.0
	elif controls.y == 0 and car.boost <= 0:
		target = 0.0
		acceleration = 20.0 if water else 82.0
		if water:
			grip *= 0.65
	elif forward_speed < 0:
		acceleration = 265.0
	forward_speed = move_toward(forward_speed, target, acceleration * SPEED_SCALE * dt)
	var lateral := car.velocity.dot(right) * exp(-grip * dt)
	car.velocity = heading * forward_speed + right * lateral
	car.pos += car.velocity * dt


func _impact(car: Racer, normal: Vector2) -> void:
	var incoming := car.velocity.dot(normal)
	if incoming >= 0:
		return
	car.velocity -= normal * incoming * 1.28
	if incoming < -50 and car.hit <= 0:
		car.hit = 0.22
		if car == player:
			cue.emit("bump")


func _collisions() -> void:
	for car in cars:
		if car.finish > 0 or car.rescue > 0:
			continue
		for prop in circuit.bumpers:
			var diff := car.pos - Vector2(prop.x, prop.y)
			var radius := prop.z + 11
			if diff.length_squared() < radius * radius:
				var normal := diff.normalized()
				car.pos += normal * (radius - diff.length())
				_impact(car, normal)
		if car.ghost > 0:
			continue
		for i in range(car.id):
			var other := cars[i]
			if other.finish > 0 or other.rescue > 0 or other.ghost > 0:
				continue
			var diff := car.pos - other.pos
			if diff.length_squared() >= 900:
				continue
			var normal := diff.normalized() if diff != Vector2.ZERO else Vector2.DOWN
			var reach := 22.0 + absf(normal.dot(Vector2.from_angle(car.angle))) * 8
			var overlap := reach - diff.length()
			if overlap <= 0:
				continue
			car.pos += normal * overlap * 0.5
			other.pos -= normal * overlap * 0.5
			var closing := (other.velocity - car.velocity).dot(normal)
			if closing > 0:
				car.velocity += normal * closing * 0.67
				other.velocity -= normal * closing * 0.67
			if other == player and closing > 35 and other.hit <= 0:
				other.hit = 0.18
				cue.emit("bump")


func _items(car: Racer, tangent: Vector2) -> void:
	var s := fposmod(car.progress, circuit.length)
	for pad in circuit.boosts:
		if absf(s - pad.x) < 31 and absf(car.offset - pad.y) < 29:
			if not car.on_item and car.velocity.dot(tangent) > 0:
				car.boost = 0.85
				car.slide = 0.0
				car.velocity += tangent * 30.0 * SPEED_SCALE
				if car == player:
					cue.emit("boost")
			car.on_item = true
			return
	for slick in circuit.slicks:
		if absf(s - slick.x) < 70 and car.pos.distance_squared_to(circuit.at(slick.x, slick.y)) < 34*34:
			if not car.on_item:
				car.slide = 0.74
				car.boost = 0.0
				car.velocity *= 0.64
				car.velocity += tangent.orthogonal() * signf(slick.y) * 39.0
				if car == player:
					cue.emit("slide")
			car.on_item = true
			return
	car.on_item = false


func _track(car: Racer, dt: float) -> void:
	var previous := car.progress
	car.progress = circuit.project(car.pos, previous)
	var tangent := circuit.forward(car.progress)
	var normal := -tangent.orthogonal()
	var delta := car.pos - circuit.point(car.progress)
	car.offset = delta.dot(normal)
	var edge := absf(car.offset)
	if circuit.water and edge > circuit.half_width - 10:
		var inward := -normal * signf(car.offset)
		car.pos += inward * (edge - circuit.half_width + 10)
		_impact(car, inward)
	elif not circuit.water and edge > circuit.half_width:
		car.offroad += dt
		if car.offroad > 1.4 or edge > circuit.half_width + 58 or not TABLE.has_point(car.pos):
			rescue(car)
			return
	else:
		car.offroad = 0.0
		if edge < circuit.half_width - 12:
			car.last_clear = car.progress
	if delta.length() > circuit.half_width + 65:
		rescue(car)
		return
	car.wrong_way = car.wrong_way + dt if car.velocity.dot(tangent) < -22 else 0.0
	if car != player:
		car.stalled = car.stalled + dt if car.velocity.dot(tangent) < 15 else 0.0
		if car.stalled > 1.5:
			rescue(car)
			return
	_items(car, tangent)
	var line := (car.laps.size() + 1) * circuit.length
	if car.progress >= line:
		var crossing := clock - dt * (car.progress - line) / maxf(0.001, car.progress - previous)
		car.laps.append(crossing - car.lap_start)
		car.lap_start = crossing
		if car.laps.size() == LAPS:
			car.finish = crossing
		if car == player:
			cue.emit("finish" if car.finish > 0 else "lap")


func step(dt: float, input: Vector2) -> void:
	clock += dt
	for car in cars:
		if car.finish > 0:
			continue
		if car.rescue > 0:
			_recover(car, dt)
			continue
		car.boost = maxf(0, car.boost - dt)
		car.slide = maxf(0, car.slide - dt)
		car.hit = maxf(0, car.hit - dt)
		car.ghost = maxf(0, car.ghost - dt)
		_drive(car, input if car == player else pilot(car), dt)
	_collisions()
	for car in cars:
		if car.finish == 0 and car.rescue == 0:
			_track(car, dt)
