extends Control
## Screen for spending skill points: 10 at the start of the game, 5 after every arc.
## Points only count when the player presses Confirm, so they can be undone before that.
##
## Open it with GameState.open_allocation(next_scene).

const STAT_NAMES := ["Health", "Strength", "Intelligence"]

var _pending := [0, 0, 0]  # points placed on Health, Strength, Intelligence (same order as Student.Stat)
var _points_label: Label
var _value_labels: Array[Label] = []
var _plus_buttons: Array[Button] = []
var _minus_buttons: Array[Button] = []


func _ready() -> void:
	_build_ui()
	_refresh()


func _spent() -> int:
	return _pending[0] + _pending[1] + _pending[2]


func _points_left() -> int:
	return GameState.student.skill_points - _spent()


func _on_plus(index: int) -> void:
	if _points_left() <= 0:
		return
	_pending[index] += 1
	_refresh()


func _on_minus(index: int) -> void:
	if _pending[index] <= 0:
		return
	_pending[index] -= 1
	_refresh()


func _on_confirm() -> void:
	for index in range(3):
		for n in range(_pending[index]):
			GameState.student.allocate_point(index as Student.Stat)
	# Save now, so a Game Over later doesn't take the allocation away.
	GameState.save_checkpoint()
	get_tree().change_scene_to_file(GameState.allocation_next_scene)


func _refresh() -> void:
	var student := GameState.student
	var base := [student.max_hp, student.get_strength(), student.get_intelligence()]
	var gain := [Student.HP_PER_POINT, 1, 1]
	_points_label.text = "Points left: %d" % _points_left()
	for index in range(3):
		var after: int = base[index] + _pending[index] * gain[index]
		if _pending[index] == 0:
			_value_labels[index].text = str(base[index])
		else:
			_value_labels[index].text = "%d  ->  %d" % [base[index], after]
		_plus_buttons[index].disabled = _points_left() <= 0
		_minus_buttons[index].disabled = _pending[index] <= 0


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.04, 0.17, 0.09)  # dark green
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(520, 0)
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)

	var title := Label.new()
	title.text = "Distribute your skill points"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.93, 0.76, 0.2))  # gold
	column.add_child(title)

	_points_label = Label.new()
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points_label.add_theme_font_size_override("font_size", 24)
	column.add_child(_points_label)

	for index in range(3):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)

		var name_label := Label.new()
		name_label.text = STAT_NAMES[index]
		name_label.custom_minimum_size = Vector2(170, 0)
		name_label.add_theme_font_size_override("font_size", 24)
		row.add_child(name_label)

		var value_label := Label.new()
		value_label.custom_minimum_size = Vector2(170, 0)
		value_label.add_theme_font_size_override("font_size", 24)
		row.add_child(value_label)
		_value_labels.append(value_label)

		var minus := Button.new()
		minus.text = "-"
		minus.custom_minimum_size = Vector2(52, 44)
		minus.pressed.connect(_on_minus.bind(index))
		row.add_child(minus)
		_minus_buttons.append(minus)

		var plus := Button.new()
		plus.text = "+"
		plus.custom_minimum_size = Vector2(52, 44)
		plus.pressed.connect(_on_plus.bind(index))
		row.add_child(plus)
		_plus_buttons.append(plus)

	var hint := Label.new()
	hint.text = "\n".join([
		"Health: +%d max HP per point." % Student.HP_PER_POINT,
		"Strength: +1 attack damage per point, and +3% chance of a bonus hit.",
		"Intelligence: +1% chance to block a hit completely and +2% chance to halve it.",
	])
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	column.add_child(hint)

	var confirm := Button.new()
	confirm.text = "Confirm"
	confirm.custom_minimum_size = Vector2(0, 52)
	confirm.add_theme_font_size_override("font_size", 22)
	confirm.pressed.connect(_on_confirm)
	column.add_child(confirm)
