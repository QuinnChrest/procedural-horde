class_name Menu
extends CanvasLayer
## Title screen, the pages behind it, and the co-op lobby. Reports choices through
## signals only. MenuBackdrop, which Main owns, is the map seen behind it.

signal solo_pressed
signal host_pressed
signal join_pressed(address: String)
signal start_pressed
signal leave_pressed
signal quit_pressed
signal range_pressed
## True for every page but the title screen.
signal page_turned(is_inner: bool)

enum Page { HOME, SOLO, COOP, JOIN, SETTINGS, LOBBY, CREDITS, LICENCES }

const MAX_NAME := 16
const WIDEST := 2150.0
const HEADINGS := {Page.SOLO: "Play solo", Page.COOP: "Co-op", Page.JOIN: "Join a friend", Page.SETTINGS: "Settings", Page.LOBBY: "Lobby",
		Page.CREDITS: "Credits", Page.LICENCES: "Licences"}
## Where Esc and Back lead. There is no way out of the lobby by accident.
const PARENTS := {Page.SOLO: Page.HOME, Page.COOP: Page.HOME, Page.JOIN: Page.COOP, Page.SETTINGS: Page.HOME, Page.CREDITS: Page.HOME, Page.LICENCES: Page.CREDITS}
const LEFT := 100.0
const COLUMN := 460.0
const READING := Vector2(860, 520)

var picker: MapPicker
## Today's map, for the backdrop.
var layout: MapLayout
var page := Page.HOME
var _pages: Dictionary[Page, VBoxContainer] = {}
var _name: LineEdit
var _name_row: Control
var _address: LineEdit
var _lobby_text: Label
var _addresses := VBoxContainer.new()
var _squad := SquadCards.new()
var _licences: RichTextLabel
var _start: Button
var _logo: Control
var _heading: Label
var _message: Label
var _place: Control
var _place_title: Label
var _day: Label
var _best: Label
var _boards: BoardsView
var _cover := ColorRect.new()
var _cover_fade: Tween
var _right_shade: TextureRect
var _thump: AudioStreamPlayer
var _shown_date := ""


func _ready() -> void:
	_cover.color = MenuStyle.DARK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	MenuStyle.shade(self, Vector2(0, 0), Vector2(1, 0), 0.0, 0.55, 0.9)
	MenuStyle.shade(self, Vector2(0, 1), Vector2(0, 0), 0.0, 0.4, 0.75)
	_right_shade = MenuStyle.shade(self, Vector2(1, 1), Vector2(0.45, 0.1), 0.6, 0.95, 0.85)
	var frame := CenteredFrame.new(WIDEST)
	frame.theme = MenuStyle.theme()
	add_child(frame)
	_build_left(frame)
	_build_place(frame)
	_thump = MenuStyle.sound(self, MenuItem.PRESSED, MenuItem.PRESSED_LEVEL)
	# The boards are for the map of the day only.
	picker.changed.connect(_show_place)


func player_name() -> String:
	var text := _name.text.strip_edges()
	return text if text != "" else "Survivor"


func set_player_name(text: String) -> void:
	_name.text = text


func address() -> String:
	return _address.text.strip_edges()


func set_address(text: String) -> void:
	_address.text = text


## A message explains why the player is back here, so it shows where they can try again.
func open(board: Leaderboard, online: OnlineBoard, message: String = "") -> void:
	var next := Page.HOME
	if message != "":
		next = page
		if page == Page.LOBBY:
			next = Page.HOME if _start.visible else Page.JOIN
	show()
	refresh_day(board, online)
	go(next)
	_message.text = message
	_message.visible = message != ""


func refresh_day(board: Leaderboard, online: OnlineBoard) -> void:
	_shown_date = Daily.today()
	layout = MapGenerator.generate(Daily.seed_for(_shown_date))
	_place_title.text = layout.title.to_upper()
	picker.set_daily_title(layout.title)
	_boards.show_day(board, online, _shown_date)
	var top := board.top(Leaderboard.Board.ROUND, _shown_date, 1)
	_best.text = "Nobody has survived a round here yet" if top.is_empty() else "Best on this PC: round %d, by %s" % [top[0].round, top[0].name]


func is_stale() -> bool:
	return _shown_date != Daily.today()


## names is everyone in the lobby by peer id, or empty while still connecting. Only the
## host has addresses to give out, and may start.
func show_lobby(names: Dictionary, me: int, text: String, addresses: Array, can_start: bool) -> void:
	_lobby_text.text = text
	_start.visible = can_start
	_squad.visible = not names.is_empty()
	if not names.is_empty():
		_squad.show_players(names, me)
	_show_addresses(addresses)
	if page != Page.LOBBY:
		go(Page.LOBBY)
	_show_place()


func _show_addresses(addresses: Array) -> void:
	# Left alone when nothing changed, so that "Copied" stays.
	if _addresses.get_meta(&"shown", []) == addresses:
		return
	_addresses.set_meta(&"shown", addresses)
	for child in _addresses.get_children():
		_addresses.remove_child(child)
		child.queue_free()
	for each: String in addresses:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 14)
		_addresses.add_child(row)
		MenuStyle.label(row, each, 22).custom_minimum_size.x = 170
		MenuStyle.label(row, "Through a VPN" if is_vpn(each) else "On your network", 16, MenuStyle.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var copy := Button.new()
		copy.text = "Copy"
		copy.custom_minimum_size.x = 90
		copy.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(each)
			copy.text = "Copied")
		row.add_child(copy)


## True for 100.64.0.0 to 100.127.255.255, which VPNs such as Tailscale give out.
static func is_vpn(at: String) -> bool:
	var parts := at.split(".")
	return parts.size() == 4 and parts[0] == "100" and int(parts[1]) >= 64 and int(parts[1]) <= 127


## Lifts the dark cover once there is a map to see behind the menu.
func reveal() -> void:
	_cover_fade = create_tween()
	_cover_fade.tween_property(_cover, ^"modulate:a", 0.0, 1.2)


func cover() -> void:
	if _cover_fade != null:
		_cover_fade.kill()
	_cover.modulate.a = 1.0


func go(next: Page) -> void:
	page = next
	for each in _pages:
		_pages[each].visible = each == page
	_message.hide()
	_logo.visible = page == Page.HOME
	_heading.visible = page != Page.HOME
	_heading.text = (HEADINGS.get(page, "") as String).to_upper()
	_name_row.visible = page in [Page.HOME, Page.SOLO, Page.COOP, Page.JOIN]
	_show_place()
	if page == Page.LICENCES and _licences.text == "":
		_licences.text = Credits.licences()
	page_turned.emit(page != Page.HOME)
	if visible:
		_focus_first()


func _unhandled_input(event: InputEvent) -> void:
	if visible and PARENTS.has(page) and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	_thump.play()
	go(PARENTS[page])


func _process(_delta: float) -> void:
	if not visible:
		return
	var left := Daily.seconds_until_next()
	_day.text = "%s     Next map in %d:%02d:%02d" % [_shown_date, left / 3600, left / 60 % 60, left % 60]


func _build_left(frame: Control) -> void:
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	column.offset_left = LEFT
	column.offset_right = LEFT + COLUMN
	column.offset_top = 64
	column.offset_bottom = -110
	column.add_theme_constant_override(&"separation", 14)
	frame.add_child(column)
	_logo = VBoxContainer.new()
	_logo.add_theme_constant_override(&"separation", -46)
	column.add_child(_logo)
	MenuStyle.label(_logo, "PROCEDURAL", 62, MenuStyle.BONE, true)
	MenuStyle.label(_logo, "HORDE", 150, MenuStyle.BLOOD, true)
	_heading = MenuStyle.label(column, "", 72, MenuStyle.BLOOD, true)
	_message = MenuStyle.label(column, "", 20, MenuStyle.WARNING)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size.x = COLUMN
	picker = MapPicker.new()
	column.add_child(picker)
	for each: Page in Page.values():
		var body := VBoxContainer.new()
		body.add_theme_constant_override(&"separation", 6)
		column.add_child(body)
		_pages[each] = body
	_item(Page.HOME, "Play solo", go.bind(Page.SOLO))
	_item(Page.HOME, "Co-op", go.bind(Page.COOP))
	# For development, so exported builds leave it out.
	if OS.is_debug_build():
		_item(Page.HOME, "Gun range", range_pressed.emit)
	_item(Page.HOME, "Settings", go.bind(Page.SETTINGS))
	_item(Page.HOME, "Credits", go.bind(Page.CREDITS))
	_item(Page.HOME, "Quit", quit_pressed.emit)
	_item(Page.SOLO, "Start", solo_pressed.emit)
	_item(Page.COOP, "Host a game", host_pressed.emit)
	_item(Page.COOP, "Join a friend", go.bind(Page.JOIN))
	MenuStyle.label(_pages[Page.JOIN], "The host's IP address, shown in their lobby", 18, MenuStyle.DIM)
	_address = LineEdit.new()
	_address.placeholder_text = "Such as 192.168.1.20"
	_address.custom_minimum_size.y = 46
	_address.text_submitted.connect(func(_text: String) -> void: join_pressed.emit(address()))
	# Otherwise Esc would only stop the typing.
	_address.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel"):
			_address.accept_event()
			_go_back())
	_pages[Page.JOIN].add_child(_address)
	_item(Page.JOIN, "Join", func() -> void: join_pressed.emit(address()))
	_pages[Page.SETTINGS].add_child(SettingsList.new())
	_lobby_text = MenuStyle.label(_pages[Page.LOBBY], "", 20)
	_addresses.add_theme_constant_override(&"separation", 4)
	_pages[Page.LOBBY].add_child(_addresses)
	_start = _item(Page.LOBBY, "Start", start_pressed.emit)
	_item(Page.LOBBY, "Leave", leave_pressed.emit)
	_reading(Page.CREDITS).text = Credits.text()
	_item(Page.CREDITS, "Licences", go.bind(Page.LICENCES), 26)
	# Long, so it is filled in when first opened.
	_licences = _reading(Page.LICENCES)
	for each: Page in PARENTS:
		_item(each, "Back", go.bind(PARENTS[each]), 26)
	_build_version(frame)
	_name_row = HBoxContainer.new()
	_name_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_name_row.offset_left = LEFT
	_name_row.offset_top = -86
	_name_row.offset_bottom = -46
	_name_row.add_theme_constant_override(&"separation", 14)
	frame.add_child(_name_row)
	MenuStyle.label(_name_row, "Playing as", 18, MenuStyle.DIM)
	_name = LineEdit.new()
	_name.max_length = MAX_NAME
	_name.placeholder_text = "Survivor"
	_name.custom_minimum_size.x = 230
	_name_row.add_child(_name)


## Friends need the same one to play together.
func _build_version(frame: Control) -> void:
	var label := MenuStyle.label(frame, "Version " + Main.version(), 16, MenuStyle.DIM)
	label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.offset_left = -70
	label.offset_right = -70
	label.offset_top = 40


## Long text to scroll through.
func _reading(on: Page) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.custom_minimum_size = READING
	text.focus_mode = Control.FOCUS_ALL
	text.add_theme_color_override(&"default_color", MenuStyle.BONE)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	back.set_content_margin_all(18)
	text.add_theme_stylebox_override(&"normal", back)
	_pages[on].add_child(text)
	return text


## Where today's run takes place, in the bottom right corner.
func _build_place(frame: Control) -> void:
	var place := VBoxContainer.new()
	place.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	place.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	place.grow_vertical = Control.GROW_DIRECTION_BEGIN
	place.offset_left = -70
	place.offset_right = -70
	place.offset_top = -46
	place.offset_bottom = -46
	place.add_theme_constant_override(&"separation", 2)
	frame.add_child(place)
	_place = place
	MenuStyle.label(place, "TODAY'S MAP", 20, MenuStyle.BLOOD.lightened(0.25), true)
	_place_title = MenuStyle.label(place, "", 46, MenuStyle.BONE, true)
	_day = MenuStyle.label(place, "", 18, MenuStyle.DIM)
	_best = MenuStyle.label(place, "", 18)
	for line: Label in place.get_children():
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_squad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_squad.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_squad.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_squad.offset_left = -70
	_squad.offset_right = -70
	_squad.offset_top = -56
	_squad.offset_bottom = -56
	frame.add_child(_squad)
	_boards = BoardsView.new()
	_boards.add_theme_constant_override(&"separation", 10)
	place.add_child(_boards)


func _show_place() -> void:
	picker.visible = page == Page.SOLO or (page == Page.LOBBY and _start.visible)
	_squad.visible = page == Page.LOBBY and _squad.get_child_count() > 0 and _squad.visible
	var has_boards := page == Page.SOLO and picker.is_daily()
	_boards.visible = has_boards
	_right_shade.visible = has_boards
	_best.visible = not has_boards
	_place.visible = page == Page.HOME or has_boards


func _focus_first() -> void:
	var wanted: Control = _address if page == Page.JOIN and address() == "" else null
	for child in _pages[page].get_children():
		if wanted == null and child is MenuItem and child.visible:
			wanted = child
	if wanted != null:
		wanted.grab_focus()


func _item(on: Page, title: String, action: Callable, font_size := 38) -> MenuItem:
	var item := MenuItem.new(title, font_size)
	item.pressed.connect(func() -> void: action.call())
	_pages[on].add_child(item)
	return item
