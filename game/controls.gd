extends RefCounted

enum Action { NONE, LEFT, RIGHT, UP, DOWN, NEXT, ACCEPT, BACK, PAUSE, RESCUE, HELP, MUTE, FULLSCREEN,
	RETRY, GHOST }

const KEYBOARD := -1
const MAX_DEAD_ZONE := 40
const KEYS := {
	KEY_LEFT: Action.LEFT, KEY_A: Action.LEFT, KEY_RIGHT: Action.RIGHT, KEY_D: Action.RIGHT,
	KEY_UP: Action.UP, KEY_W: Action.UP, KEY_DOWN: Action.DOWN, KEY_S: Action.DOWN,
	KEY_ENTER: Action.ACCEPT, KEY_KP_ENTER: Action.ACCEPT, KEY_SPACE: Action.ACCEPT,
	KEY_ESCAPE: Action.BACK, KEY_P: Action.PAUSE, KEY_R: Action.RESCUE, KEY_TAB: Action.NEXT,
	KEY_H: Action.HELP, KEY_M: Action.MUTE, KEY_F: Action.FULLSCREEN,
	KEY_T: Action.RETRY, KEY_G: Action.GHOST,
}
const BUTTONS := {
	JOY_BUTTON_DPAD_LEFT: Action.LEFT, JOY_BUTTON_DPAD_RIGHT: Action.RIGHT,
	JOY_BUTTON_DPAD_UP: Action.UP, JOY_BUTTON_DPAD_DOWN: Action.DOWN,
	JOY_BUTTON_A: Action.ACCEPT, JOY_BUTTON_B: Action.BACK, JOY_BUTTON_START: Action.PAUSE,
	JOY_BUTTON_X: Action.RESCUE, JOY_BUTTON_Y: Action.HELP,
	JOY_BUTTON_BACK: Action.GHOST,
	JOY_BUTTON_LEFT_SHOULDER: Action.MUTE, JOY_BUTTON_RIGHT_SHOULDER: Action.FULLSCREEN,
}

var device := KEYBOARD
var using_pad: bool:
	get: return device != KEYBOARD
var dead_zone := 15:
	set(value): dead_zone = clampi(value, 0, MAX_DEAD_ZONE)
var _held := Vector2i.ZERO


func claim(id: int) -> void:
	if device != id:
		device = id
		_held = Vector2i.ZERO


func _stick_action(axis: int, value: float) -> Action:
	# Require a return towards centre before another step in the same direction.
	if absf(value) < 0.35:
		_held[axis] = 0
	if absf(value) < 0.6 or _held[axis] == signf(value):
		return Action.NONE
	_held[axis] = int(signf(value))
	if axis == JOY_AXIS_LEFT_X:
		return Action.RIGHT if value > 0 else Action.LEFT
	return Action.DOWN if value > 0 else Action.UP


func action(event: InputEvent, allow_claim := false) -> Action:
	var source := KEYBOARD if event is InputEventKey else event.device
	if source != device and not allow_claim:
		return Action.NONE
	var result: Action = Action.NONE
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_X, KEY_Z]:
			claim(KEYBOARD)
		result = KEYS.get(event.keycode, Action.NONE)
	elif event is InputEventJoypadButton and event.pressed:
		result = BUTTONS.get(event.button_index, Action.NONE)
	elif event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			if source != device and absf(event.axis_value) >= 0.6:
				claim(source)
			if source == device:
				return _stick_action(event.axis, event.axis_value)
		elif event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value > 0.1:
			claim(source)
	if result != Action.NONE and result not in [Action.MUTE, Action.FULLSCREEN, Action.GHOST]:
		claim(source)
	return result


func _strength(value: float, threshold: float) -> float:
	return clampf((value - threshold) / (1.0 - threshold), 0.0, 1.0)


func drive() -> Vector2:
	if not using_pad:
		var left := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
		var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
		var gas := Input.is_key_pressed(KEY_X) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE)
		var brake := Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_S)
		return Vector2(int(right) - int(left), int(gas) - int(brake))

	# Poll only this driver's pad. Global input actions would mix all connected pads.
	var stick := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
	var steer := signf(stick) * _strength(absf(stick), dead_zone / 100.0)
	var left := Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT)
	var right := Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)
	if left or right:
		steer = int(right) - int(left)
	var gas := _strength(Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT), 0.05)
	var brake := _strength(Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT), 0.05)
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		gas = 1.0
	if Input.is_joy_button_pressed(device, JOY_BUTTON_B):
		brake = 1.0
	return Vector2(steer, gas - brake)
