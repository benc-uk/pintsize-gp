extends SceneTree

const Race = preload("res://race.gd")
const Circuit = preload("res://circuit.gd")
const DT := 1.0 / 60.0
var failed := false


func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed = true


func run_race(track: Circuit) -> void:
	var race := Race.new(track)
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
		var rescuing := race.cars.any(func(c): return c.rescue > 0)
		if rescuing and not previous_rescue:
			rescues += 1
		if car.boost > 0 and not previous_boost:
			boosts += 1
		previous_rescue = rescuing
		previous_boost = car.boost > 0
		if race.cars.all(func(c): return c.finish > 0):
			break
	var times := race.cars.map(func(c): return snappedf(c.finish, 0.01))
	print(track.info.title, ": times ", times, ", place ", race.position(),
			", boosts ", boosts, ", rescues ", rescues)
	for c in race.cars:
		check(c.laps.size() == Race.LAPS and c.finish > 0, "Racer %d did not finish" % c.id)
		for lap in c.laps:
			check(lap > 12, "Spurious lap crossing")
	check(race.position() == 1, "A clean keyboard run must be able to win")
	check(rescues == 0 and boosts > 0, "Unreachable boosts or a racer needed a rescue on %s" % track.info.title)


func check_progress(track: Circuit) -> void:
	var race := Race.new(track)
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


func check_boat_drift(track: Circuit) -> void:
	var race := Race.new(track)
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


func speed_after(track: Circuit, start_speed: float, pedal: float) -> float:
	var race := Race.new(track)
	race.cars.resize(1)
	race.player.velocity = Vector2.RIGHT * start_speed
	for frame in range(24):
		race.step(DT, Vector2(0, pedal))
	return race.player.velocity.x


func check_pedals(track: Circuit) -> void:
	var half := speed_after(track, 0, 0.5)
	check(half > 0 and half < speed_after(track, 0, 1), "Partial throttle must accelerate more gently")
	var braking := speed_after(track, 160, -0.5)
	check(braking < speed_after(track, 160, 0) and braking > speed_after(track, 160, -1),
			"Half braking must slow the vehicle more than coasting but less than full braking")
	var reverse := speed_after(track, 0, -0.5)
	check(reverse < 0 and reverse > speed_after(track, 0, -1), "Reverse must respect trigger pressure")


func check_oranges(track: Circuit) -> void:
	var race := Race.new(track)
	if track.info.id != "toast":
		check(race.oranges.is_empty(), "The rolling oranges belong on Toast Rack Twist only")
		return
	check(race.oranges.size() == 2, "Toast Rack Twist needs both the pancake and final bend crossings")
	for i in range(race.oranges.size()):
		check_crossing(track, i)


func check_crossing(track: Circuit, index: int) -> void:
	var race := Race.new(track)
	var orange := race.oranges[index]
	var crossing: float = track.length * track.info.rolling_oranges[index].at
	var centre := track.point(crossing)
	var forward := track.forward(crossing)
	var normal := -forward.orthogonal()
	check(absf((orange.pos - centre).dot(normal)) > track.half_width, "The orange must start beyond the kerb")
	for prop in track.bumpers:
		var nearest := Geometry2D.get_closest_point_to_segment(Vector2(prop.x, prop.y),
				centre - orange.axis * orange.extent, centre + orange.axis * orange.extent)
		check(nearest.distance_to(Vector2(prop.x, prop.y)) >= prop.z + orange.RADIUS,
				"An orange rolls through a solid prop")
	var cues: Array[String] = []
	race.cue.connect(func(effect): cues.append(effect))
	race.clock = orange.period * 0.25 - 2 * DT
	race.step(DT, Vector2.ZERO)
	check(cues.is_empty(), "The orange must not make a warning sound")
	var player := race.player
	var distance := orange.RADIUS + 15.0
	player.pos = centre - forward * distance
	player.progress = crossing - distance
	player.angle = forward.angle()
	player.velocity = forward * race.top_speed * 1.32
	player.boost = 0.5
	race.step(DT, Vector2.DOWN)
	check(player.velocity.dot(forward) < 0 and player.boost == 0, "Even a boosted direct hit must bounce back")
	check(player.pos.distance_to(centre) >= distance, "The front of the car must stay outside the orange")
	check(cues == ["orange_hit"], "A player impact must play the orange sound")

	# Recontact during the same crossing must still separate the car, even as it backs away.
	var outgoing := player.velocity
	player.pos = centre - forward * orange.RADIUS
	orange.strike(player)
	check(player.pos.distance_to(centre) >= distance and player.velocity.is_equal_approx(outgoing),
			"Do not pass through on a second contact or bounce an outgoing car back in")
	player.velocity = forward * race.top_speed
	race.step(DT, Vector2.DOWN)
	check(cues.size() == 1, "Repeated contact must not restart the impact sound")

	# Put the player and a rival in its path on opposite passes.
	for id in [0, 1]:
		cues.clear()
		race.clock = orange.period * (1.25 if id == 0 else 1.75) - DT
		var car := race.cars[id]
		car.progress = crossing
		car.pos = centre
		car.angle = forward.angle()
		car.velocity = Vector2.ZERO
		race.step(DT, Vector2.ZERO)
		var response := car.velocity.dot(normal) * (1 if id == 0 else -1)
		check(response > 0, "The orange must knock each driver in its direction of travel")
		race.step(DT, Vector2.ZERO)
		check(absf(car.velocity.dot(normal)) < response, "Overlapping must not repeat the shove")
		check(cues == (["orange_hit"] if id == 0 else []), "Only a fresh player impact should be audible")
		car.finish = race.clock


func _init() -> void:
	for entry in Circuit.catalogue:
		var track := Circuit.new(entry)
		if track.boat:
			check_boat_drift(track)
		else:
			check_progress(track)
		check_pedals(track)
		check_oranges(track)
		run_race(track)
	quit(int(failed))
