extends RefCounted

signal lap_completed(improved: bool)

const SECTORS := 3
const SAMPLE_INTERVAL := 1.0 / 20.0
const SAMPLE_LIMIT := 4096


class Record:
	# Cumulative sector times, including the finish. Frames store x, y, heading and time.
	var splits := PackedFloat64Array()
	var frames := PackedVector4Array()
	var time: float:
		get: return splits[-1] if not splits.is_empty() else 0.0

	func save(config: ConfigFile, section: String) -> void:
		config.set_value(section, "splits", splits)
		config.set_value(section, "frames", frames)

	func load_best(config: ConfigFile, section: String) -> void:
		var times = config.get_value(section, "splits", [])
		if not times is PackedFloat64Array or times.size() != SECTORS:
			return
		var previous := 0.0
		for t in times:
			if not is_finite(t) or t <= previous:
				return
			previous = t
		splits = times
		var trace = config.get_value(section, "frames", [])
		if not trace is PackedVector4Array or trace.size() < 2 or trace.size() > SAMPLE_LIMIT + 1:
			return
		if trace[0].w != 0 or not is_equal_approx(trace[-1].w, time):
			return
		previous = -1.0
		for frame in trace:
			if not frame.is_finite() or frame.w <= previous:
				return
			previous = frame.w
		frames = trace

	static func interpolate(a: Vector4, b: Vector4, weight: float) -> Vector4:
		var result := a.lerp(b, weight)
		result.z = lerp_angle(a.z, b.z, weight)
		return result

	func pose_at(seconds: float) -> Vector4:
		var low := 0
		var high := frames.size() - 1
		while high - low > 1:
			var mid := (low + high) >> 1
			if frames[mid].w <= seconds:
				low = mid
			else:
				high = mid
		var weight := inverse_lerp(frames[low].w, frames[high].w, seconds)
		return interpolate(frames[low], frames[high], clampf(weight, 0, 1))


var best: Record
var show_ghost := true
var lap := 0
var elapsed := 0.0
var invalid := false
var last_time := 0.0
var last_gap := INF
var last_improved := false
var splits := PackedFloat64Array()
var _sector_length: float
var _gate := 0
var _previous := Vector4.ZERO
var _frames := PackedVector4Array()
var _interval := SAMPLE_INTERVAL


func _init(length: float, personal_best: Record) -> void:
	_sector_length = length / SECTORS
	best = personal_best


func ghost_visible() -> bool:
	return show_ghost and lap > 0 and elapsed <= best.time and not best.frames.is_empty()


func invalidate() -> void:
	if lap > 0:
		invalid = true
		_frames.clear()


func _finish(frame: Vector4, duration: float) -> void:
	last_time = 0.0 if invalid else duration
	last_gap = duration - best.time if not invalid and best.time > 0 else INF
	last_improved = not invalid and (best.time == 0 or duration < best.time)
	if last_improved:
		splits.append(duration)
		best.splits = splits
		if frame.w > _frames[-1].w:
			_frames.append(frame)
		best.frames = _frames
	lap_completed.emit(last_improved)


func _record(frame: Vector4) -> void:
	if frame.w - _frames[-1].w < _interval - 0.00001:
		return
	# Keep even a very slow lap bounded without discarding the start of its replay.
	if _frames.size() >= SAMPLE_LIMIT:
		for i in range(SAMPLE_LIMIT >> 1):
			_frames[i] = _frames[i * 2]
		_frames.resize(SAMPLE_LIMIT >> 1)
		_interval *= 2
	_frames.append(frame)


func advance(dt: float, before: float, after: float, pos: Vector2, heading: float) -> void:
	var frame := Vector4(pos.x, pos.y, heading, elapsed + dt)
	var line := _gate * _sector_length
	# Progress is unwrapped. Each gate can fire only once, even after reversing.
	if before < line and after >= line:
		var fraction := inverse_lerp(before, after, line)
		var split := elapsed + dt * fraction
		if _gate % SECTORS == 0:
			var crossing := Record.interpolate(_previous, frame, fraction)
			if lap > 0:
				_finish(crossing, split)
			lap += 1
			invalid = false
			splits = PackedFloat64Array()
			_interval = SAMPLE_INTERVAL
			crossing.w = 0
			_frames = PackedVector4Array([crossing])
			elapsed = dt * (1.0 - fraction)
		else:
			splits.append(split)
			elapsed += dt
		_gate += 1
	elif lap > 0:
		elapsed += dt
	frame.w = elapsed
	if lap > 0 and not invalid:
		_record(frame)
	_previous = frame
