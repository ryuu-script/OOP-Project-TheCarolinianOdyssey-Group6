extends CanvasLayer
## Dialogue system: a portrait on the left and a full-width chatbox along the bottom.
## Registered as the "Dialogue" autoload (see [autoload] in project.godot).
##
## Usage from any script:
##   await Dialogue.play([
##       {"speaker": "Coordinator", "text": "Hi, what's your name?", "portrait": "res://assets/portraits/coordinator.png"},
##       {"speaker": "Coordinator", "text": "Nice to meet you, {player}."},
##   ])
##
## - "portrait" is optional. If it is missing or the file doesn't exist, the portrait is hidden.
## - "{player}" is replaced with the player's name.
## - Click or press Space/Enter to show the full line, then to go to the next one.
## - The player can't move while is_active is true.

signal finished

const CHARS_PER_SECOND := 45.0
const BOX_HEIGHT := 200.0
const PORTRAIT_SIZE := 160.0

var is_active := false

var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _text_label: RichTextLabel
var _hint_label: Label

var _lines: Array = []
var _index := 0
var _typing := false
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
	_lines = lines
	_index = 0
	_panel.visible = true
	_show_line()
	await finished


func _input(event: InputEvent) -> void:
	if not is_active:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	_name_label.text = _fill(str(line.get("speaker", "")))
	_set_portrait(str(line.get("portrait", "")))
	_text_label.text = _fill(str(line.get("text", "")))
	_text_label.visible_ratio = 0.0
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
	_index += 1
	if _index >= _lines.size():
		_close()
	else:
		_show_line()


func _close() -> void:
	_panel.visible = false
	is_active = false
	_lines = []
	finished.emit()


func _fill(text: String) -> String:
	return text.replace("{player}", GameState.player_name)


func _set_portrait(path: String) -> void:
	if path != "" and ResourceLoader.exists(path):
		_portrait.texture = load(path)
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
	column.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.text = "Click or press Space"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_size_override("font_size", 14)
	column.add_child(_hint_label)
