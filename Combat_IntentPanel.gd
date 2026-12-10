class_name CombatIntentPanel
extends Control
## Slanted panel under the enemy HP box that holds the "Next: ..." text.
## It runs off the right edge of the screen and touches the underside of the HP box.
## Slant runs top-left to bottom-right (like a backslash), same as the HP box.
##
## HOW TO USE: add a Control node to the battle scene (same parent as the
## CombatEnemyBar node) and attach this script. Nothing else needs to change.
 
@export var enemy_bar: CombatEnemyBar         # leave empty: it finds the HP box by itself
 
@export_group("Size / Position (adjust here)")
@export var auto_width := true                # panel grows/shrinks to fit the text
@export var panel_width := 260.0              # visible width when Auto Width is OFF
@export var panel_height := 34.0
@export var text_padding := 12.0              # space between the text and the panel edges
@export_range(0.0, 1.0) var slant := 0.35     # HIGHER = more slanted, 0 = rectangle
@export var offset := Vector2.ZERO            # nudge: x + right / - left, y + down / - up
 
@export_group("Colors (adjust here)")
@export var panel_color := Color(0.1, 0.1, 0.14, 0.9)
@export var outline_color := Color(1, 1, 1, 1)
@export var outline_width := 3.0              # 0 = no outline
 
@export_group("Text (adjust here)")
@export var font: Font                        # empty = same font as the HP box
@export var font_size := 18                   # 0 = keep the game's size
@export var text_color := Color(1.0, 0.85, 0.4)
 
var _root
var _label: Label
var _rect := Rect2()
 
 
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root = get_parent()
	if enemy_bar == null:
		for c in _root.get_children():
			if c is CombatEnemyBar:
				enemy_bar = c
	if enemy_bar == null:
		push_warning("CombatIntentPanel: no CombatEnemyBar node found next to me")
		return
	enemy_bar.move_intent_label = false       # this node places the text now
 
	await _root.ready
	if _root._intent_labels.size() == 0:
		return
	_label = _root._intent_labels[0]
	var f: Font = font if font else enemy_bar.font
	if f:
		_label.add_theme_font_override("font", f)
	if font_size > 0:
		_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", text_color)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.z_index = z_index + 1              # text always on top of the panel
 
 
func _process(_delta: float) -> void:
	if _label == null:
		return
	visible = enemy_bar.visible
	_label.visible = visible
 
	# where the HP box is right now (it slides in, so this changes)
	var vp := get_viewport_rect().size
	var box_h: float = enemy_bar.name_height + enemy_bar.bar_height + enemy_bar.padding
	var box_slide: float = enemy_bar.panel_width + enemy_bar.margin.x + enemy_bar.slant * box_h + 30.0
	var box_bottom: float = enemy_bar._origin.y + box_h
 
	var s := slant * panel_height
	var text_w := _label.get_minimum_size().x
	var inner_w := panel_width
	if auto_width:
		inner_w = text_w + text_padding * 2.0
	var left_x := vp.x - inner_w - s + box_slide * enemy_bar._slide + offset.x
	var top_y := box_bottom + enemy_bar.outline_width * 0.5 + offset.y   # touches the box
	var total_w := maxf(vp.x + s + 40.0 - left_x, inner_w + s)            # runs past the right edge
	_rect = Rect2(left_x, top_y, total_w, panel_height)
 
	_label.position = Vector2(left_x + s + text_padding, top_y)
	_label.size = Vector2(text_w, panel_height)
	queue_redraw()
 
 
func _draw() -> void:
	if _rect.size.x <= 0.0:
		return
	var s := slant * panel_height
	var p := _rect.position
	var w := _rect.size.x
	var h := _rect.size.y
	var top_left := p
	var top_right := p + Vector2(w - s, 0.0)
	var bottom_right := p + Vector2(w, h)
	var bottom_left := p + Vector2(s, h)
 
	draw_colored_polygon(PackedVector2Array([top_left, top_right, bottom_right]), panel_color)
	draw_colored_polygon(PackedVector2Array([top_left, bottom_right, bottom_left]), panel_color)
 
	# outline on the left and bottom only: the HP box's own outline is the top edge
	if outline_width > 0.0:
		draw_polyline(PackedVector2Array([top_left, bottom_left, bottom_right]),
			outline_color, outline_width, true)
 
