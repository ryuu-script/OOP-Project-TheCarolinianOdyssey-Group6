class_name CombatEnemyBar
extends Control
## Pokemon-style enemy HP box in the top right: name on top, slanted HP bar under it.
## Slant runs top-left to bottom-right (like a backslash).

@export_group("Position / Size (adjust here)")
@export var margin := Vector2(24, 24)         # gap from the top right corner (px): x = from right edge, y = from top
@export var offset := Vector2.ZERO            # extra nudge: x + right / - left, y + down / - up
@export var panel_width := 420.0              # width of the whole box
@export var name_height := 46.0               # height of the name area
@export var bar_height := 26.0                # thickness of the HP bar
@export var padding := 14.0                   # space between the box edge and the bar
@export_range(0.0, 1.0) var slant := 0.35     # HIGHER = more slanted, 0 = rectangle

@export_group("Colors (adjust here)")
@export var panel_color := Color(0.1, 0.1, 0.14, 0.9)     # box background
@export var outline_color := Color(1, 1, 1, 1)            # box outline
@export var outline_width := 3.0
@export var track_color := Color(0.25, 0.25, 0.3, 1)      # empty part of the bar
@export var hp_high_color := Color(0.3, 0.85, 0.35)       # HP above mid_threshold
@export var hp_mid_color := Color(0.95, 0.8, 0.2)         # HP between low and mid
@export var hp_low_color := Color(0.9, 0.2, 0.2)          # HP below low_threshold
@export_range(0.0, 1.0) var mid_threshold := 0.5
@export_range(0.0, 1.0) var low_threshold := 0.2
@export var bar_outline_color := Color(1, 1, 1, 1)        # HP bar outline
@export var bar_outline_width := 2.0                      # HP bar outline thickness (0 = none)

@export_group("Animation (adjust here)")
@export var drain_speed := 0.5                # HIGHER = bar drains faster
@export var appear_delay := 3.0               # seconds before the box slides in
@export var slide_time := 0.5                 # how long the slide takes (HIGHER = slower)  
		  # seconds before the box shows (try 2.1 to match the stage)

@export_group("Text")
@export var font: Font                        # drag a .ttf / .otf here (used for name + percentage)
@export var name_font_size := 30
@export var name_color := Color.WHITE
@export var show_percent := true              # turn off for a pure Pokemon look (no number)
@export var percent_font_size := 18
@export var percent_color := Color.WHITE

@export_group("Original UI")
@export var hide_original := true             # hides the grey bar + plain name label
@export var move_intent_label := true         # moves the "Next: ..." text under the box
@export var intent_gap := 6.
@export var attach_to_right_edge := true      # box runs off the right edge of the screen

var _root
var _bar: ProgressBar
var _name_label: Label
var _pct_label: Label
var _shown := 1.0
var _origin := Vector2.ZERO
var _slide := 1.0             # 1 = off screen to the right, 0 = in place


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_name_label = _make_label(name_font_size, name_color)
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pct_label = _make_label(percent_font_size, percent_color)
	_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pct_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_pct_label.add_theme_constant_override("outline_size", 4)

	_root = get_parent()
	await _root.ready
	_bar = _root.get("teacher_bar")
	if _bar == null:
		push_warning("CombatEnemyBar: root has no 'teacher_bar' variable")
		return
	_shown = _get_target()

	if hide_original:
		_bar.visible = false
		if _root._name_labels.size() > 0:
			_root._name_labels[0].visible = false

	if appear_delay > 0.0:
		await get_tree().create_timer(appear_delay).timeout
	visible = true
	create_tween().tween_property(self, "_slide", 0.0, slide_time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _make_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _get_target() -> float:
	if _bar == null or _bar.max_value <= 0.0:
		return 1.0
	return clampf(_bar.value / _bar.max_value, 0.0, 1.0)


# parallelogram: size.x is the total width including the slant shift
func _para(pos: Vector2, size: Vector2, s: float) -> PackedVector2Array:
	return PackedVector2Array([
		pos,
		pos + Vector2(size.x - s, 0.0),
		pos + size,
		pos + Vector2(s, size.y),
	])


func _process(delta: float) -> void:
	if _bar == null:
		return
	_shown = move_toward(_shown, _get_target(), drain_speed * delta)

	var vp := get_viewport_rect().size
	var panel_h := name_height + bar_height + padding
	var s_panel := slant * panel_h
	var s_bar := slant * bar_height
	var bar_tw := panel_width - s_panel - padding * 2.0
	var slide_dist := panel_width + margin.x + s_panel + 30.0   # enough to be fully off screen
	_origin = Vector2(vp.x - panel_width - margin.x + slide_dist * _slide, margin.y) + offset
	# name text
	if _root.enemies.size() > 0:
		_name_label.text = _root.enemies[0].display_name
	_name_label.position = Vector2(_origin.x + slant * name_height * 0.5 + padding, _origin.y)
	_name_label.size = Vector2(bar_tw, name_height)

	# percentage in the middle of the bar
	var bar_pos := Vector2(_origin.x + slant * name_height + padding, _origin.y + name_height)
	_pct_label.visible = show_percent
	_pct_label.position = bar_pos
	_pct_label.size = Vector2(bar_tw + s_bar, bar_height)
	var pct := roundi(_shown * 100.0)
	if pct == 0 and _shown > 0.0:
		pct = 1
	_pct_label.text = "%d%%" % pct

	# the game's "Next: ..." text goes under the box, right aligned
	if move_intent_label and _root._intent_labels.size() > 0:
		var il: Label = _root._intent_labels[0]
		il.visible = visible
		il.position = Vector2(
			_origin.x + panel_width - il.size.x - padding,
			_origin.y + panel_h + intent_gap)

	queue_redraw()


func _draw() -> void:
	if _bar == null:
		return
	var panel_h := name_height + bar_height + padding
	var s_panel := slant * panel_h
	var s_bar := slant * bar_height
	var bar_tw := panel_width - s_panel - padding * 2.0
	var bar_pos := Vector2(_origin.x + slant * name_height + padding, _origin.y + name_height)

		# box
	var box_w := panel_width
	if attach_to_right_edge:
		box_w = panel_width + margin.x + s_panel + outline_width + 4.0
	var panel := _para(_origin, Vector2(box_w, panel_h), s_panel)

	# fill (two triangles, so it can't fail to fill)
	draw_colored_polygon(PackedVector2Array([panel[0], panel[1], panel[2]]), panel_color)
	draw_colored_polygon(PackedVector2Array([panel[0], panel[2], panel[3]]), panel_color)

	# bar: empty track, then the filled part
	draw_colored_polygon(_para(bar_pos, Vector2(bar_tw + s_bar, bar_height), s_bar), track_color)
	if _shown > 0.0:
		draw_colored_polygon(
			_para(bar_pos, Vector2(bar_tw * _shown + s_bar, bar_height), s_bar), _hp_color())
		# HP bar outline
	if bar_outline_width > 0.0:
		var bar_pts := _para(bar_pos, Vector2(bar_tw + s_bar, bar_height), s_bar)
		bar_pts.append(bar_pts[0])
		draw_polyline(bar_pts, bar_outline_color, bar_outline_width, true)

	# box outline
	var pts := panel.duplicate()
	pts.append(pts[0])
	draw_polyline(pts, outline_color, outline_width, true)


func _hp_color() -> Color:
	if _shown > mid_threshold:
		return hp_high_color
	if _shown > low_threshold:
		return hp_mid_color
	return hp_low_color
