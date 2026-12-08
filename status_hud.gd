extends CanvasLayer
## Status display outside of battle. Registered as the "StatusHUD" autoload.
##
## - A small strip in the top-right corner: the current day and the key hints.
## - Under it, the quest list of the current arc. Press Q to hide or show it.
## - Press Tab to open the full status panel (HP, STR, INT, skill points, buffs,
##   quests). Tab or Esc closes it.
## - A short "Quest complete" message pops up at the top when a quest is done.
## It only reads GameState; it never changes anything. Hidden in battles and on the
## name entry, stat allocation, arc complete and ending screens.

const BG := Color(0.05, 0.15, 0.08, 0.9)
const GOLD := Color(0.85, 0.7, 0.2)
const TEXT := Color(0.95, 0.9, 0.7)
const DONE_COLOR := "#8fd18f"
const TODO_COLOR := "#f2e6b3"
const TOAST_SECONDS := 2.5

var _strip: PanelContainer
var _strip_info: Label
var _quest_panel: PanelContainer
var _quest_text: RichTextLabel
var _panel: PanelContainer
var _panel_text: Label
var _toast: Label
var _controls: Label
var _toast_tween: Tween
var _quests_visible := true


func _ready() -> void:
	layer = 50  # above the game, below the dialogue box (layer 100)
	_build_strip()
	_build_quest_panel()
	_build_panel()
	_build_toast()
	_build_controls()
	GameState.quests_changed.connect(_refresh_quests)
	GameState.quest_completed.connect(_on_quest_completed)
	_refresh_quests()


func _process(_delta: float) -> void:
	var hidden := _is_hidden_scene()
	_strip.visible = not hidden
	_controls.visible = not hidden
	_quest_panel.visible = not hidden and _quests_visible and not GameState.quests.is_empty()
	if hidden:
		_panel.visible = false
		return
	_strip_info.text = "Day %d" % GameState.day
	if _panel.visible:
		_panel_text.text = _status_text(GameState.student)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_TAB:
		if _is_hidden_scene() or Dialogue.is_active:
			return
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_Q:
		if _is_hidden_scene():
			return
		_quests_visible = not _quests_visible
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE and _panel.visible:
		_panel.visible = false
		get_viewport().set_input_as_handled()


func _is_hidden_scene() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return true
	return scene.scene_file_path in [GameState.BATTLE_SCENE, GameState.ALLOCATION_SCENE, GameState.NAME_ENTRY_SCENE,
		GameState.ARC_COMPLETE_SCENE, GameState.ENDING_SCENE]


func _refresh_quests() -> void:
	var lines: Array[String] = ["[color=#d9b33a]Arc %d: %s[/color]" % [GameState.arc, GameState.arc_title()]]
	for quest in GameState.quests:
		# [lb] and [rb] draw literal square brackets in a RichTextLabel.
		if quest.is_done():
			lines.append("[color=%s][lb]x[rb] %s[/color]" % [DONE_COLOR, quest.progress_text()])
		else:
			lines.append("[color=%s][lb] [rb] %s[/color]" % [TODO_COLOR, quest.progress_text()])
	_quest_text.text = "\n".join(lines)


func _on_quest_completed(description: String) -> void:
	_toast.text = "Quest complete: %s" % description
	_toast.modulate = Color(1, 1, 1, 1)
	_toast.visible = true
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(func(): _toast.visible = false)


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
	lines.append("Quests (Arc %d: %s):" % [GameState.arc, GameState.arc_title()])
	for quest in GameState.quests:
		lines.append("  %s %s" % ["[x]" if quest.is_done() else "[ ]", quest.progress_text()])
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
	hint.text = "[Tab] Status"
	hint.modulate = Color(1, 1, 1, 0.6)
	row.add_child(hint)


func _build_quest_panel() -> void:
	_quest_panel = PanelContainer.new()
	_quest_panel.add_theme_stylebox_override("panel", _make_style(2))
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_panel.anchor_left = 1.0
	_quest_panel.anchor_right = 1.0
	_quest_panel.offset_left = -332.0
	_quest_panel.offset_right = -12.0
	_quest_panel.offset_top = 54.0
	_quest_panel.offset_bottom = 54.0
	_quest_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_quest_panel)

	_quest_text = RichTextLabel.new()
	_quest_text.bbcode_enabled = true
	_quest_text.fit_content = true
	_quest_text.scroll_active = false
	_quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_text.custom_minimum_size = Vector2(296, 0)
	_quest_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_text.add_theme_font_size_override("normal_font_size", 13)
	_quest_panel.add_child(_quest_text)


func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", _make_style(3))
	_panel.custom_minimum_size = Vector2(420, 0)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # clicks don't reach the game below
	add_child(_panel)

	_panel_text = _make_label(16)
	_panel.add_child(_panel_text)


func _build_toast() -> void:
	_toast = _make_label(20)
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", GOLD)
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 6)
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = 70.0
	_toast.offset_bottom = 100.0
	add_child(_toast)


# Small controls reminder in the bottom-left corner.
func _build_controls() -> void:
	_controls = _make_label(13)
	_controls.text = "WASD / Arrows: Move    Enter: Talk / Enter    Tab: Status    Q: Quests"
	_controls.modulate = Color(1, 1, 1, 0.75)
	_controls.add_theme_color_override("font_outline_color", Color.BLACK)
	_controls.add_theme_constant_override("outline_size", 4)
	_controls.anchor_top = 1.0
	_controls.anchor_bottom = 1.0
	_controls.offset_left = 10.0
	_controls.offset_top = -26.0
	_controls.offset_right = 600.0
	_controls.offset_bottom = -6.0
	add_child(_controls)
