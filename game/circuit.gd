extends RefCounted

static var catalogue: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/circuits.json"))

var info: Dictionary
var quick_section: String
var trial_section: String
var water: bool
var boat: bool
var path := PackedVector2Array()
var length: float
var half_width: float
var step: float
var bumpers: Array[Vector3] = []
var boosts: Array[Vector2] = []
var slicks: Array[Vector2] = []


func _init(entry: Dictionary) -> void:
	info = entry
	water = info.surface == "water"
	boat = info.vehicle == "POWERBOAT"
	var layout := FileAccess.get_file_as_string("res://data/tracks/%s.json" % info.id).strip_edges()
	quick_section = "quick/%s" % info.id
	# Preserve the original trial keys and invalidate ghosts only when the layout changes.
	trial_section = "trial/%s/%s" % [info.id, layout.sha256_text().left(16)]
	var data: Dictionary = JSON.parse_string(layout)
	for p in data.path:
		path.append(Vector2(p[0], p[1]))
	step = data.step
	length = path.size() * step
	half_width = data.width
	for p in data.bumpers:
		bumpers.append(Vector3(p[0], p[1], p[2]))
	for p in data.boosts:
		boosts.append(Vector2(p[0], p[1]))
	for p in data.slicks:
		slicks.append(Vector2(p[0], p[1]))


func point(s: float) -> Vector2:
	var sample := s / step
	var base := floori(sample)
	var i := posmod(base, path.size())
	return path[i].lerp(path[(i + 1) % path.size()], sample - base)


func forward(s: float) -> Vector2:
	return (point(s + step) - point(s - step)).normalized()


func at(s: float, offset: float) -> Vector2:
	return point(s) - forward(s).orthogonal() * offset


# Keep an unwrapped distance along the loop. Only adjacent segments are eligible,
# so reversing across the line or cutting across the infield never awards a lap.
func project(pos: Vector2, previous: float) -> float:
	var base := floori(previous / step)
	var closest := INF
	var progress := previous
	for k in range(base - 5, base + 6):
		var i := posmod(k, path.size())
		var edge := path[(i + 1) % path.size()] - path[i]
		var diff := pos - path[i]
		var portion := clampf(diff.dot(edge) / edge.length_squared(), 0.0, 1.0)
		var dist := (diff - edge * portion).length_squared()
		if dist < closest:
			closest = dist
			progress = (k + portion) * step
	return progress
