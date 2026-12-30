class_name BoardsView
extends VBoxContainer
## The day's two leaderboards, side by side. Shows this computer's scores at
## once, then everyone's when the server answers.

var _online: OnlineBoard
var _date := ""
var _source: Label
var _columns: HBoxContainer


func _init() -> void:
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override(&"separation", 50)
	add_child(_columns)
	_source = Label.new()
	_source.modulate.a = 0.6
	add_child(_source)


func show_day(board: Leaderboard, online: OnlineBoard, date: String) -> void:
	_date = date
	_show(board.top(Leaderboard.Board.ROUND, date), board.top(Leaderboard.Board.SCORE, date))
	_source.visible = online.is_enabled()
	_source.text = "Scores on this PC. Getting everyone's..."
	if _online == null:
		_online = online
		online.answered.connect(_on_answered)
	online.refresh(date)


func _on_answered(date: String, boards: Dictionary) -> void:
	if date != _date:
		return
	if boards.is_empty():
		_source.text = "Scores on this PC only. The leaderboard server can't be reached.\nYour runs will be sent when it can."
	else:
		_source.text = "Everyone's best runs on this map"
		_show(boards.round, boards.score)


func _show(by_round: Array, by_score: Array) -> void:
	for child in _columns.get_children():
		child.queue_free()
	_add_board("HIGHEST ROUND", by_round, "round")
	_add_board("HIGHEST SCORE", by_score, "score")


func _add_board(title: String, entries: Array, field: String) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	_columns.add_child(column)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override(&"font_size", 22)
	heading.modulate = Color(0.95, 0.35, 0.25)
	column.add_child(heading)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "No runs on this map yet"
		empty.modulate.a = 0.6
		column.add_child(empty)
	for i in entries.size():
		var row := HBoxContainer.new()
		column.add_child(row)
		var who := Label.new()
		who.text = "%d.  %s%s" % [i + 1, entries[i].name, "" if entries[i].squad < 2 else "  (squad of %d)" % entries[i].squad]
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(who)
		var value := Label.new()
		value.text = str(int(entries[i][field]))
		row.add_child(value)
