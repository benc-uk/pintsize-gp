extends SceneTree

const Race = preload("res://race.gd")
const Circuit = preload("res://circuit.gd")
const Trial = preload("res://time_trial.gd")
const DT := 1.0 / 60.0
var failed := false


func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed = true


func check_line() -> void:
	var trial := Trial.new(300.0, Trial.Record.new())
	trial.advance(1, -15, -5, Vector2(-5, 0), 0)
	check(trial.elapsed == 0 and trial.lap == 0, "Waiting before the start must be untimed")
	trial.advance(1, -5, 5, Vector2(5, 0), 0)
	check(is_equal_approx(trial.elapsed, 0.5), "Only the part of the tick after crossing counts")
	trial.advance(1, 5, -5, Vector2(-5, 0), 0)
	trial.advance(1, -5, 5, Vector2(5, 0), 0)
	check(trial.lap == 1 and trial.elapsed == 2.5, "Re-crossing the line must not reset the clock")
	trial.advance(1, 5, 105, Vector2(105, 0), 0)
	check(is_equal_approx(trial.splits[0], 3.45), "Interpolate the split at the sector gate")


func reach_lap(race: Race, number: int) -> bool:
	for frame in range(60 * 65):
		race.step(DT, race.pilot(race.player))
		if race.trial.lap == number:
			return true
	check(false, "Time Trial driver could not reach lap %d" % number)
	return false


func check_orange_timing(track: Circuit) -> void:
	var first := Race.new(track, Trial.Record.new())
	var delayed := Race.new(track, Trial.Record.new())
	for frame in range(45):
		delayed.step(DT, Vector2.ZERO)
	if not reach_lap(first, 1) or not reach_lap(delayed, 1):
		return
	for frame in range(60):
		first.step(DT, first.pilot(first.player))
		delayed.step(DT, delayed.pilot(delayed.player))
	for i in range(first.oranges.size()):
		check(first.oranges[i].pos.is_equal_approx(delayed.oranges[i].pos),
				"Waiting before the start line must not change an orange's timing")


func check_course(track: Circuit, prefs: ConfigFile) -> void:
	var best := Trial.Record.new()
	var race := Race.new(track, best)
	if not race.oranges.is_empty():
		check_orange_timing(track)
	var trial := race.trial
	check(race.cars.size() == 1 and not trial.ghost_visible(), "Start solo with no phantom rival")
	if not reach_lap(race, 1):
		return
	# Stop briefly on the first timed lap to set a beatable record.
	for frame in range(60):
		if race.player.velocity.length() <= 6:
			break
		race.step(DT, Vector2.UP)
	for frame in range(150):
		race.step(DT, Vector2.ZERO)
	if not reach_lap(race, 2):
		return
	var first := best.time
	check(first > 15 and trial.ghost_visible(), "A clean lap must start a replay on the next lap")
	check(best.splits.size() == 3 and best.splits[0] < best.splits[1] and best.splits[1] < first,
			"Both splits and the lap time must be recorded")
	if not reach_lap(race, 3):
		return
	check(trial.last_improved and best.time < first and is_equal_approx(trial.last_gap, best.time - first),
			"A faster lap must beat the previous ghost and show the signed difference")
	var saved := best.frames
	race.rescue(race.player)
	check(trial.invalid, "Recovery invalidates the current lap")
	if not reach_lap(race, 4):
		return
	check(not trial.invalid and trial.last_time == 0 and best.frames == saved and race.player.finish == 0,
			"A void lap must not replace the ghost or end the session")
	best.save(prefs, track.trial_section)


func _init() -> void:
	check_line()
	var prefs := ConfigFile.new()
	prefs.set_value("CRUMB CIRCUIT", "lap", 24.5)
	for entry in Circuit.catalogue:
		check_course(Circuit.new(entry), prefs)
	var reloaded := ConfigFile.new()
	check(reloaded.parse(prefs.encode_to_text()) == OK, "The saved recording must reload")
	check(reloaded.get_value("CRUMB CIRCUIT", "lap") == 24.5, "Preserve Quick Race records")
	for entry in Circuit.catalogue:
		var track := Circuit.new(entry)
		var best := Trial.Record.new()
		best.load_best(reloaded, track.trial_section)
		var race := Race.new(track, best)
		if not reach_lap(race, 1) or not race.trial.ghost_visible():
			check(false, "Missing saved ghost for %s" % entry.title)
			continue
		var start := best.pose_at(0)
		check(Vector2(start.x, start.y).distance_to(race.circuit.point(0)) < race.circuit.half_width,
				"The replay must start on its own circuit's timing line")
		check(race.cars.size() == 1, "The ghost must not be a physical racer")
		print("Trial ", entry.title, ": ", best.splits, ", replay frames ", best.frames.size())
	quit(int(failed))
