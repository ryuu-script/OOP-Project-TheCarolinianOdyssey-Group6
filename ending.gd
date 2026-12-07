extends Control
## The ending: shown after the player beats the Dean (GameState.finish_battle).
## Fades in from black, shows the diploma, calls back to the promise made to Sam
## on enrollment day, and offers to play again.

const GOLD := Color(0.93, 0.76, 0.2)
const TEXT := Color(0.95, 0.9, 0.7)
const FADE_SECONDS := 2.0
const DIPLOMA := "res://assets/items/diploma.png"


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var background := ColorRect.new()
	background.color = Color(0.04, 0.17, 0.09)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	if ResourceLoader.exists(DIPLOMA):
		var diploma := TextureRect.new()
		diploma.texture = load(DIPLOMA)
		diploma.custom_minimum_size = Vector2(180, 180)
		diploma.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		diploma.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(diploma)

	box.add_child(_make_label("CONGRATULATIONS, %s!" % GameState.player_name.to_upper(), 36, GOLD))
	box.add_child(_make_label("You graduated with a degree in %s." % GameState.course_name(), 22, TEXT))
	box.add_child(_make_label(_promise_line(), 18, TEXT))
	box.add_child(_make_label("Days at the university: %d" % GameState.day, 16, TEXT))
	box.add_child(_make_label("THE END", 26, GOLD))

	var again := Button.new()
	again.text = "Play again"
	again.add_theme_font_size_override("font_size", 20)
	again.pressed.connect(_on_play_again)
	box.add_child(again)

	var fade := ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	create_tween().tween_property(fade, "modulate:a", 0.0, FADE_SECONDS)


## The promise from enrollment day (Arc 1), see arc1_conclusion.gd.
func _promise_line() -> String:
	match GameState.get_choice("arc1_promise"):
		0:
			return "Sam was right there in the crowd. \"Told you you'd graduate with honors!\""
		1:
			return "Sam was right there in the crowd. \"Now go get that good job!\""
	return "Sam was right there in the crowd. \"See? We made it. Just like we promised.\""


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_play_again() -> void:
	get_tree().change_scene_to_file(GameState.NAME_ENTRY_SCENE)
