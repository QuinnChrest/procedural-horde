class_name Controls
extends RefCounted
## What each key and mouse button does. Players can change it all except Escape, which
## always opens the menu, so nobody can lock themselves out.
##
## A bind is written as "key:87" or "mouse:1", or is empty for none. Keys go by where they
## are on the keyboard, so the defaults sit under the same fingers on every layout.

const SECTION := "controls"
## How many binds each action can have.
const SLOTS := 2
const TITLES: Dictionary[StringName, String] = {
	&"move_forward": "Walk forward", &"move_back": "Walk back", &"move_left": "Walk left", &"move_right": "Walk right",
	&"sprint": "Run", &"crouch": "Crouch", &"shoot": "Shoot", &"reload": "Reload", &"melee": "Melee", &"use": "Use, buy, repair, revive",
	&"slot_1": "First weapon", &"slot_2": "Second weapon", &"swap": "Swap weapon", &"flashlight": "Torch",
}
const DEFAULTS: Dictionary[StringName, Array] = {
	&"move_forward": ["key:%d" % KEY_W, ""], &"move_back": ["key:%d" % KEY_S, ""],
	&"move_left": ["key:%d" % KEY_A, ""], &"move_right": ["key:%d" % KEY_D, ""],
	&"sprint": ["key:%d" % KEY_SHIFT, ""], &"crouch": ["key:%d" % KEY_CTRL, "key:%d" % KEY_C], &"shoot": ["mouse:%d" % MOUSE_BUTTON_LEFT, ""],
	&"reload": ["key:%d" % KEY_R, ""], &"melee": ["key:%d" % KEY_V, ""], &"use": ["key:%d" % KEY_E, ""],
	&"slot_1": ["key:%d" % KEY_1, ""], &"slot_2": ["key:%d" % KEY_2, ""],
	&"swap": ["key:%d" % KEY_Q, "mouse:%d" % MOUSE_BUTTON_WHEEL_DOWN], &"flashlight": ["key:%d" % KEY_F, ""],
}
## Only work while held, which a mouse wheel cannot be.
const HELD: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"use"]
const WHEEL: Array[int] = [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
const BUTTON_TITLES: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel left", MOUSE_BUTTON_WHEEL_RIGHT: "Wheel right",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}

static var binds: Dictionary[StringName, Array] = DEFAULTS.duplicate(true)


## Makes the actions known to the engine. Safe to call more than once.
static func register() -> void:
	if not InputMap.has_action(&"pause"):
		InputMap.add_action(&"pause")
		InputMap.action_add_event(&"pause", _event("key:%d" % KEY_ESCAPE))
		_apply()


static func apply_saved() -> void:
	register()
	for action in DEFAULTS:
		var saved: Variant = Settings.read(SECTION, action, DEFAULTS[action])
		binds[action] = saved.duplicate() if _is_valid(saved) else DEFAULTS[action].duplicate()
	_apply()


static func reset() -> void:
	binds = DEFAULTS.duplicate(true)
	_save()
	_apply()


## Gives an action a new bind. Returns the action that had it before, which loses it,
## or an empty name.
static func bind(action: StringName, slot: int, code: String) -> StringName:
	var loser := &""
	for other in binds:
		for i in SLOTS:
			if code != "" and binds[other][i] == code:
				binds[other][i] = ""
				if other != action:
					loser = other
	binds[action][slot] = code
	_save()
	_apply()
	return loser


## The bind for a key or button that was just pressed, or empty for any other event.
static func code_of(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return "key:%d" % key if key != 0 else ""
	if event is InputEventMouseButton and event.pressed:
		return "mouse:%d" % event.button_index
	return ""


static func can_bind(action: StringName, code: String) -> bool:
	return not (action in HELD and code.begins_with("mouse:") and int(code.get_slice(":", 1)) in WHEEL)


## What to call a bind, as printed on this player's own keyboard.
static func bind_title(code: String) -> String:
	if code == "":
		return ""
	var number := int(code.get_slice(":", 1))
	if code.begins_with("mouse:"):
		return BUTTON_TITLES.get(number, "Mouse %d" % number)
	# Tests run without a screen, where there is no keyboard to ask about.
	var label := KEY_NONE
	if DisplayServer.get_name() != "headless":
		label = DisplayServer.keyboard_get_label_from_physical(number as Key)
	return OS.get_keycode_string(label if label != KEY_NONE else number as Key)


## What to tell the player to press for an action.
static func title(action: StringName) -> String:
	for code: String in binds[action]:
		if code != "":
			return bind_title(code)
	return "(no key)"


static func _save() -> void:
	for action in binds:
		Settings.write(SECTION, action, binds[action])


static func _apply() -> void:
	for action in binds:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
			# Or a key held during the change would stay down for good.
			Input.action_release(action)
		else:
			InputMap.add_action(action)
		for code: String in binds[action]:
			if code != "":
				InputMap.action_add_event(action, _event(code))


static func _event(code: String) -> InputEvent:
	var number := int(code.get_slice(":", 1))
	if code.begins_with("mouse:"):
		var button := InputEventMouseButton.new()
		button.button_index = number as MouseButton
		return button
	var key := InputEventKey.new()
	key.physical_keycode = number as Key
	return key


## The file may have been edited by hand.
static func _is_valid(saved: Variant) -> bool:
	if not (saved is Array and saved.size() == SLOTS):
		return false
	return saved.all(func(code: Variant) -> bool:
		if not code is String:
			return false
		var parts: PackedStringArray = code.split(":")
		return code == "" or (parts.size() == 2 and parts[0] in ["key", "mouse"] and parts[1].is_valid_int()
				and int(parts[1]) > 0 and code != "key:%d" % KEY_ESCAPE))
