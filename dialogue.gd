extends CanvasLayer
## Dialogue system: a portrait on the left and a full-width chatbox along the bottom.
## Registered as the "Dialogue" autoload (see [autoload] in project.godot).
##
## Usage from any script (the Story helpers build these entries for you):
##   await Dialogue.play([
##       {"speaker": "Coordinator", "text": "Hi, what's your name?", "portrait": "res://assets/portraits/coordinator.png"},
##       {"narration": "The coordinator begins typing."},
##       {"choice": ["Yes", "No"], "branches": [[...], [...]], "id": "some_choice"},
##   ])
##
## - "portrait" is optional. If it is missing or the file doesn't exist, the portrait is hidden.
## - {player}/{player_name} become the player's name, {course}/{chosen_course} their course.
## - Click or press Space/Enter to show the full line, then to go to the next one.
## - Choices: click an answer or press its number key (1-9, 0 for the 10th). The player
##   says the answer (or the matching "say" text), then that branch plays, then the
##   lines after the choice continue. More than 4 answers are shown in two columns.
## - The player can't move while is_active is true.

signal finished
signal choice_made(id: String, index: int)

const CHARS_PER_SECOND := 45.0
const BOX_HEIGHT := 220.0
const PORTRAIT_SIZE := 160.0
const NARRATION_COLOR := "#cfc6a3"

var is_active := false

var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _text_label: RichTextLabel
var _choice_box: GridContainer
var _hint_label: Label

var _lines: Array = []
var _index := 0
var _typing := false
var _choosing := false
var _tween: Tween


func _ready() -> void:
	layer = 100
	_build_ui()
	_panel.visible = false


## Shows the lines one by one. Use `await` to continue after the last one.
func play(lines: Array) -> void:
	if is_active or lines.is_empty():
		return
	is_active = true
	_lines = lines.duplicate()
	_index = 0
	_panel.visible = true
	_show_line()
	await finished


func _input(event: InputEvent) -> void:
	if not is_active:
		return
	if _choosing:
		# Mouse clicks go to the answer buttons; number keys pick an answer.
		var key := event as InputEventKey
		if key != null and key.pressed and not key.echo:
			var number: int = 9 if key.keycode == KEY_0 else key.keycode - KEY_1
			if number >= 0 and number < _choice_box.get_child_count():
				_pick(number)
				get_viewport().set_input_as_handled()
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	if line.has("choice"):
		_show_choice(line)
		return
	if line.has("narration"):
		_name_label.text = ""
		_set_portrait("")
		_text_label.text = "[i][color=%s]%s[/color][/i]" % [NARRATION_COLOR, _fill(str(line["narration"]))]
	else:
		_name_label.text = _fill(str(line.get("speaker", "")))
		_set_portrait(str(line.get("portrait", "")))
		_text_label.text = _fill(str(line.get("text", "")))
	_text_label.visible = true
	_choice_box.visible = false
	_panel.offset_top = -BOX_HEIGHT
	_text_label.visible_ratio = 0.0
	_hint_label.text = "Click or press Space"
	_hint_label.visible = false
	_typing = true
	if _tween != null:
		_tween.kill()
	var duration := maxf(0.05, _text_label.get_total_character_count() / CHARS_PER_SECOND)
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_ratio", 1.0, duration)
	_tween.finished.connect(_on_typing_done)


func _on_typing_done() -> void:
	_typing = false
	_hint_label.visible = true


func _advance() -> void:
	if _typing:
		# First click finishes the line, second click moves on.
		_tween.kill()
		_text_label.visible_ratio = 1.0
		_on_typing_done()
		return
	_next()


func _next() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()


# --- Choices -------------------------------------------------------------------

func _show_choice(line: Dictionary) -> void:
	_choosing = true
	_typing = false
	_name_label.text = _fill("{player}")
	_set_portrait("")
	_text_label.visible = false
	for child in _choice_box.get_children():
		_choice_box.remove_child(child)
		child.queue_free()
	var options: Array = line["choice"]
	_choice_box.columns = 1 if options.size() <= 4 else 2
	for i in options.size():
		var button := Button.new()
		button.text = "%d.  %s" % [(i + 1) % 10, _fill(str(options[i]))]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE  # so Space can't pick an answer by accident
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(_pick.bind(i))
		_choice_box.add_child(button)
	# Grow the box upward when there are many rows of answers.
	var rows := ceili(options.size() / float(_choice_box.columns))
	_panel.offset_top = -maxf(BOX_HEIGHT, 120.0 + rows * 34.0)
	_choice_box.visible = true
	var last_key := "0" if options.size() >= 10 else str(options.size())
	_hint_label.text = "Click an answer or press 1-%s" % last_key
	_hint_label.visible = true


func _pick(index: int) -> void:
	if not _choosing:
		return
	_choosing = false
	var line: Dictionary = _lines[_index]
	var options: Array = line["choice"]
	var branches: Array = line.get("branches", [])
	var id := str(line.get("id", ""))
	if id != "":
		GameState.record_choice(id, index)
	choice_made.emit(id, index)

	# Replace the choice with: the player saying the answer, then that branch.
	# A "say" list can give the words the player actually says ("" = say nothing).
	var spoken := str(options[index])
	var say: Array = line.get("say", [])
	if index < say.size():
		spoken = str(say[index])
	var inserted: Array = []
	if spoken != "":
		inserted.append(Story.me(spoken))
	if index < branches.size():
		inserted.append_array(branches[index])
	var before := _lines.slice(0, _index)
	var after := _lines.slice(_index + 1)
	_lines = before + inserted + after
	if _index >= _lines.size():
		_close()  # nothing left to say after this answer
	else:
		_show_line()


func _close() -> void:
	_panel.visible = false
	_panel.offset_top = -BOX_HEIGHT
	_choice_box.visible = false
	is_active = false
	_choosing = false
	_lines = []
	finished.emit()


func _fill(text: String) -> String:
	var course := GameState.course_name()
	text = text.replace("{player_name}", GameState.player_name)
	text = text.replace("{player}", GameState.player_name)
	text = text.replace("{chosen_course}", course)
	return text.replace("{course}", course)


func _set_portrait(path: String) -> void:
	if path != "" and ResourceLoader.exists(path):
		var texture: Texture2D = load(path)
		# A character sprite sheet (frames side by side) shows only its first frame.
		if texture.get_width() > texture.get_height():
			var first := AtlasTexture.new()
			first.atlas = texture
			first.region = Rect2(0, 0, texture.get_height(), texture.get_height())
			texture = first
		_portrait.texture = texture
		_portrait.visible = true
	else:
		_portrait.texture = null
		_portrait.visible = false


# The UI is built in code so there is no scene to keep in sync. To restyle it,
# change the colors and sizes below, or the theme overrides.
func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 0.0
	_panel.offset_right = 0.0
	_panel.offset_top = -BOX_HEIGHT
	_panel.offset_bottom = 0.0
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.17, 0.09, 0.95)  # dark green
	style.border_color = Color(0.93, 0.76, 0.2)  # gold
	style.set_border_width_all(3)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_panel.add_child(row)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # sharp pixel art
	row.add_child(_portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 24)
	_name_label.add_theme_color_override("font_color", Color(0.93, 0.76, 0.2))
	column.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.scroll_active = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.add_theme_font_size_override("normal_font_size", 22)
	_text_label.add_theme_font_size_override("italics_font_size", 22)
	column.add_child(_text_label)

	_choice_box = GridContainer.new()
	_choice_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choice_box.add_theme_constant_override("h_separation", 6)
	_choice_box.add_theme_constant_override("v_separation", 2)
	_choice_box.visible = false
	column.add_child(_choice_box)

	_hint_label = Label.new()
	_hint_label.text = "Click or press Space"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 14)
	column.add_child(_hint_label)
