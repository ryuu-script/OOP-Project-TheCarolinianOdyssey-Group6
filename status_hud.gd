extends CanvasLayer
## Status display outside of battle. Registered as the "StatusHUD" autoload.
##
## - A small strip in the top-right corner: the current day and a [Tab] hint.
## - Press Tab to open the full status panel (HP, STR, INT, skill points, buffs).
##   Tab or Esc closes it.
## It only reads GameState; it never changes anything. Hidden in battles, on the
## name entry and stat allocation screens, which show their own numbers.

const BG := Color(0.05, 0.15, 0.08, 0.9)
const GOLD := Color(0.85, 0.7, 0.2)
const TEXT := Color(0.95, 0.9, 0.7)

var _strip: PanelContainer
var _strip_info: Label
var _panel: PanelContainer
var _panel_text: Label


func _ready() -> void:
	layer = 50  # above the game, below the dialogue box (layer 100)
	_build_strip()
	_build_panel()


func _process(_delta: float) -> void:
	var hidden := _is_hidden_scene()
	_strip.visible = not hidden
	if hidden:
		_panel.visible = false
		return
	var student := GameState.student
	_strip_info.text = "Day %d" % GameState.day
	if _panel.visible:
		_panel_text.text = _status_text(student)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_TAB:
		if _is_hidden_scene() or Dialogue.is_active:
			return
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE and _panel.visible:
		_panel.visible = false
		get_viewport().set_input_as_handled()


func _is_hidden_scene() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return true
	return scene.scene_file_path in [GameState.BATTLE_SCENE, GameState.ALLOCATION_SCENE, GameState.NAME_ENTRY_SCENE, GameState.ARC_COMPLETE_SCENE]


func _status_text(student: Student) -> String:
	var lines: Array[String] = [
		"%s    Level %d / %d" % [student.display_name, student.level, Student.MAX_LEVEL],
		"Arc %d    Day %d" % [GameState.arc, GameState.day],
		"",
		"HP            %d / %d" % [student.hp, student.max_hp],
		"Strength      %d" % student.get_strength(),
		"Intelligence  %d" % student.get_intelligence(),
		"Skill points  %d" % student.skill_points,
		"",
		"Buffs:",
	]
	var effects := student.get_effects()
	if effects.is_empty():
		lines.append("  none")
	for effect in effects:
		lines.append("  " + effect.describe())
	lines.append("")
	lines.append("Tab or Esc to close")
	return "\n".join(lines)


func _make_style(border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BG
	style.border_color = GOLD
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", TEXT)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _build_strip() -> void:
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", _make_style(2))
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block clicks on the game
	_strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_strip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_strip)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	_strip.add_child(row)

	_strip_info = _make_label(16)
	row.add_child(_strip_info)

	var hint := _make_label(12)
	hint.text = "[Tab]"
	hint.modulate = Color(1, 1, 1, 0.6)
	row.add_child(hint)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", _make_style(3))
	_panel.custom_minimum_size = Vector2(340, 0)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # clicks don't reach the game below
	add_child(_panel)

	_panel_text = _make_label(16)
	_panel.add_child(_panel_text)
