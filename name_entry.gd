extends Control
## First screen of the game: the player types their name.
## The name is stored in GameState and replaces {player} in every dialogue.
## Flow: name entry -> stat allocation -> campus.

const MAX_LENGTH := 16
const DEFAULT_NAME := "Student"
const GOLD := Color(0.93, 0.76, 0.2)
const TEXT := Color(0.95, 0.9, 0.7)

var _input: LineEdit


func _ready() -> void:
	_build_ui()
	_input.grab_focus()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.04, 0.17, 0.09)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(380, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "The Carolinian Odyssey"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", GOLD)
	box.add_child(title)

	var prompt := Label.new()
	prompt.text = "What is your name?"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 18)
	prompt.add_theme_color_override("font_color", TEXT)
	box.add_child(prompt)

	_input = LineEdit.new()
	_input.placeholder_text = DEFAULT_NAME
	_input.max_length = MAX_LENGTH
	_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_input.add_theme_font_size_override("font_size", 20)
	_input.text_submitted.connect(_on_submitted)
	box.add_child(_input)

	var start := Button.new()
	start.text = "Start"
	start.add_theme_font_size_override("font_size", 18)
	start.pressed.connect(_confirm)
	box.add_child(start)


func _on_submitted(_text: String) -> void:
	_confirm()


func _confirm() -> void:
	GameState.new_game(_clean(_input.text))
	GameState.open_allocation(GameState.CAMPUS_SCENE)


# Trims the name, drops [ and ] (the dialogue box treats them as formatting codes),
# and falls back to a default when it is empty.
func _clean(raw: String) -> String:
	var cleaned := raw.replace("[", "").replace("]", "").strip_edges()
	if cleaned.is_empty():
		return DEFAULT_NAME
	return cleaned
