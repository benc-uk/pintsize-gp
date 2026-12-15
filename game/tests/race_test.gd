extends SceneTree

const Race = preload("res://race.gd")
const DT := 1.0 / 60.0
var failed := false


func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed = true


func run_race(water: bool) -> void:
	var race := Race.new(water)
	var car := race.player
	var rescues := 0
	var boosts := 0
	var previous_rescue := false
	var previous_boost := false
	for frame in range(60 * 150):
		# A test driver with the same digital steering and pedals as a keyboard.
		var controls := race.pilot(car)
		controls.x = signf(controls.x) if absf(controls.x) > 0.27 else 0.0
		race.step(DT, controls)
		if car.rescue > 0 and not previous_rescue:
			rescues += 1
		if car.boost > 0 and not previous_boost:
			boosts += 1
		previous_rescue = car.rescue > 0
		previous_boost = car.boost > 0
		if race.cars.all(func(c): return c.finish > 0):
			break
	var times := race.cars.map(func(c): return snappedf(c.finish, 0.01))
	print("Bath" if water else "Table", ": times ", times, ", place ", race.position(),
			", boosts ", boosts, ", rescues ", rescues)
	for c in race.cars:
		check(c.laps.size() == Race.LAPS and c.finish > 0, "Racer %d did not finish" % c.id)
		for lap in c.laps:
			check(lap > 12, "Spurious lap crossing")
	check(race.position() == 1, "A clean keyboard run must be able to win")
	check(rescues == 0 and boosts > 0, "Unreachable boosts or unavoidable rescue")


func check_progress() -> void:
	var race := Race.new(false)
	var car := race.player
	race.cars.resize(1)
	for frame in range(55):
		race.step(DT, Vector2.DOWN)
	for frame in range(145):
		race.step(DT, Vector2.UP)
	check(car.progress < 0 and car.laps.is_empty(), "Reverse crossing awarded a lap")
	for frame in range(130):
		race.step(DT, Vector2.DOWN)
	check(car.progress > 0 and car.laps.is_empty(), "Re-crossing the start counted a lap")
	var before: float = car.progress
	car.pos = race.circuit.point(before + race.circuit.length * 0.5)
	for frame in range(52):
		race.step(DT, Vector2.ZERO)
	check(car.progress <= before + 1 and car.pos.distance_to(race.circuit.point(car.progress)) < 2,
			"Rescue must return to the last safe point, not skip half the lap")


func check_boat_drift() -> void:
	var race := Race.new(true)
	race.cars.resize(1)
	var boat := race.player
	boat.angle = 0
	boat.velocity = Vector2.RIGHT * 180
	for frame in range(18):
		race.step(DT, Vector2.RIGHT)
	var release := boat.angle
	for frame in range(12):
		race.step(DT, Vector2.ZERO)
	check(boat.angle - release > deg_to_rad(10), "The hull stopped turning as soon as steering was released")
	check(boat.angle - boat.velocity.angle() > deg_to_rad(25), "The wake snapped to the bow instead of drifting")
	check(boat.velocity.length() > 144, "The boat lost too much speed while gliding through a turn")


func _init() -> void:
	check_progress()
	check_boat_drift()
	run_race(false)
	run_race(true)
	quit(int(failed))
