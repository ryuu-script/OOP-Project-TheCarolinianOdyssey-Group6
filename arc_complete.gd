extends Control
## "Arc complete" screen, shown by GameState.complete_arc().
## Fades in from black, shows the arc that just ended and the reward,
## then Continue opens the skill point screen (or the campus if no points were earned).

const GOLD := Color(0.93, 0.76, 0.2)
const TEXT := Color(0.95, 0.9, 0.7)
const FADE_SECONDS := 1.5


func _ready() -> void:
	var finished_arc := GameState.arc - 1
	var next_arc := GameState.arc

	var background := ColorRect.new()
	background.color = Color(0.04, 0.17, 0.09)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	box.add_child(_make_label("ARC %d COMPLETE" % finished_arc, 40, GOLD))
	box.add_child(_make_label(GameState.ARC_TITLES.get(finished_arc, ""), 26, TEXT))
	box.add_child(_make_label(" ", 10, TEXT))
	if GameState.last_arc_points > 0:
		box.add_child(_make_label("+%d Skill Points" % GameState.last_arc_points, 22, TEXT))
	box.add_child(_make_label("Checkpoint saved", 18, TEXT))
	if GameState.ARC_TITLES.has(next_arc):
		box.add_child(_make_label("Coming next: Arc %d - %s" % [next_arc, GameState.ARC_TITLES[next_arc]], 18, TEXT))
	box.add_child(_make_label(" ", 10, TEXT))

	var proceed := Button.new()
	proceed.text = "Continue"
	proceed.add_theme_font_size_override("font_size", 20)
	proceed.pressed.connect(_on_continue)
	box.add_child(proceed)

	# The story ends with the screen fading to black; this fades back in from black.
	var fade := ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	create_tween().tween_property(fade, "modulate:a", 0.0, FADE_SECONDS)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_continue() -> void:
	if GameState.student.skill_points > 0:
		GameState.open_allocation(GameState.CAMPUS_SCENE)
	else:
		get_tree().change_scene_to_file(GameState.CAMPUS_SCENE)
