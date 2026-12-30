class_name KeyBinds
extends VBoxContainer
## The list of what each key does. Press one, then the key or mouse button to use instead.

const HELP := "Click a key to change it. Esc always opens the menu."
const LIST_HEIGHT := 290
const NOTE_WIDTH := 400

var _buttons: Dictionary[StringName, Array] = {}
var _note := Label.new()
## The action and slot waiting for a key, or empty.
var _waiting := []


func _init() -> void:
	add_theme_constant_override(&"separation", 6)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Without a width it would wrap at every letter while its tab is hidden, and make
	# the whole list taller than the screen.
	_note.custom_minimum_size = Vector2(NOTE_WIDTH, 46)
	add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = LIST_HEIGHT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for action in Controls.TITLES:
		_add_row(rows, action)
	var reset := Button.new()
	reset.text = "Reset controls"
	reset.pressed.connect(func() -> void:
		Controls.reset()
		_stop(HELP))
	add_child(reset)
	_stop(HELP)
	# There is one in the menu and one in the pause panel.
	visibility_changed.connect(_stop.bind(HELP))


func _add_row(rows: Control, action: StringName) -> void:
	var row := HBoxContainer.new()
	rows.add_child(row)
	var label := Label.new()
	label.text = Controls.TITLES[action]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_buttons[action] = []
	for slot in Controls.SLOTS:
		var button := Button.new()
		button.custom_minimum_size.x = 100
		button.clip_text = true
		button.pressed.connect(_wait_for.bind(action, slot))
		row.add_child(button)
		_buttons[action].append(button)


func _wait_for(action: StringName, slot: int) -> void:
	_stop("Press a key or mouse button for \"%s\". Delete clears it, Esc cancels." % Controls.TITLES[action])
	_waiting = [action, slot]
	_buttons[action][slot].text = "..."


func _stop(note: String) -> void:
	_waiting = []
	_note.text = note
	for action in _buttons:
		for slot in Controls.SLOTS:
			var title := Controls.bind_title(Controls.binds[action][slot])
			_buttons[action][slot].text = title if title != "" else "-"


## Ahead of everything else, so the chosen key does nothing but be chosen.
func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not is_visible_in_tree():
		return
	var code := Controls.code_of(event)
	if code == "":
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _waiting[0]
	var slot: int = _waiting[1]
	if code == "key:%d" % KEY_ESCAPE:
		_stop(HELP)
	elif code == "key:%d" % KEY_DELETE:
		Controls.bind(action, slot, "")
		_stop(HELP)
	elif not Controls.can_bind(action, code):
		_note.text = "\"%s\" has to be held down, so the wheel will not do. Press something else, or Esc." % Controls.TITLES[action]
	else:
		var loser := Controls.bind(action, slot, code)
		_stop(HELP if loser == &"" else "%s was used for \"%s\", which has lost it." % [Controls.bind_title(code), Controls.TITLES[loser]])
