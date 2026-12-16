extends RefCounted

## Runtime bindings only. Installing twice, or after custom controls, is safe.
static func install() -> void:
	var keys := {
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE], "walk": [KEY_CTRL], "dash": [KEY_SHIFT],
		"lantern": [KEY_X], "guard": [KEY_Q], "strike": [KEY_F],
		"throw": [KEY_R], "listen": [KEY_E], "pause": [KEY_ESCAPE],
	}
	for action in keys:
		for code in keys[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			_bind(action, key)

	var mouse := {"lantern": MOUSE_BUTTON_LEFT, "guard": MOUSE_BUTTON_RIGHT}
	for action in mouse:
		var click := InputEventMouseButton.new()
		click.button_index = mouse[action]
		_bind(action, click)

	var buttons := {
		"jump": JOY_BUTTON_A, "throw": JOY_BUTTON_B,
		"strike": JOY_BUTTON_X, "listen": JOY_BUTTON_Y,
		"walk": JOY_BUTTON_LEFT_SHOULDER, "dash": JOY_BUTTON_RIGHT_SHOULDER,
		"pause": JOY_BUTTON_START,
		"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
		"forward": JOY_BUTTON_DPAD_UP, "back": JOY_BUTTON_DPAD_DOWN,
	}
	for action in buttons:
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		_bind(action, button)

	_axis("left", JOY_AXIS_LEFT_X, -1.0)
	_axis("right", JOY_AXIS_LEFT_X, 1.0)
	_axis("forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_axis("guard", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_axis("lantern", JOY_AXIS_TRIGGER_RIGHT, 1.0)


static func _axis(action: StringName, axis: JoyAxis, direction: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = direction
	_bind(action, motion)


static func _bind(action: StringName, event: InputEvent) -> void:
	event.device = -1
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
