class_name Controls
extends RefCounted
## Default key bindings, registered at startup.

const KEYS := {
	&"move_forward": KEY_W, &"move_back": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D,
	&"sprint": KEY_SHIFT, &"use": KEY_E, &"reload": KEY_R, &"melee": KEY_V,
	&"flashlight": KEY_F, &"slot_1": KEY_1, &"slot_2": KEY_2, &"swap": KEY_Q, &"pause": KEY_ESCAPE,
}
const BUTTONS := {&"shoot": MOUSE_BUTTON_LEFT, &"swap": MOUSE_BUTTON_WHEEL_DOWN}


static func register() -> void:
	if InputMap.has_action(&"shoot"):
		return
	for action: StringName in KEYS:
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, key)
	for action: StringName in BUTTONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var button := InputEventMouseButton.new()
		button.button_index = BUTTONS[action]
		InputMap.action_add_event(action, button)
