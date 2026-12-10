class_name CombatText
extends Node
## Moves the combat message label above the submenu, types it out letter by letter,
## and applies a custom font. Add as a plain Node child of the battle root.

@export var submenu: CombatSubmenu            # optional, found automatically if empty

@export_group("Position (adjust here)")
@export var offset := Vector2(0, -10)         # x: + right / - left   y: + down / - up
@export var text_height := 80.0               # height of the text area above the submenu
@export var width_percent := 0.45             # text width as a share of the screen width
@export var align_with_submenu := true        # old spot only (Use Bottom Spot off)
@export var x_override := 0.0                 # only used in the old spot with align off

@export_group("Bottom Spot (adjust here)")
@export var use_bottom_spot := true           # on = text sits at the bottom of the screen
@export_range(0.0, 1.0, 0.01) var left_percent := 0.22   # where the text starts, 0.22 = 22% from the left
@export var bottom_margin := 0.0              # gap between the text and the bottom edge (pixels)
@export var avoid_submenu := true             # shrinks the text width so it never runs under the submenu
@export var submenu_gap := 20.0               # space kept between the text and the submenu
@export var single_line := true               # on = never break onto a second line

@export_group("Typing speed (adjust here)")
@export var chars_per_second := 40.0          # HIGHER = faster, LOWER = slower
@export var start_delay := 0.0                # pause before each message starts typing

@export_group("Font")
@export var font: Font                        # drag a .ttf / .otf here
@export var font_size := 28
@export var font_color := Color.WHITE

var label: Label
var _last_text := ""
var _progress := 0.0
var _delay_left := 0.0
var held := false

func hold() -> void:
	held = true
	if label:
		label.visible_characters = 0

func release() -> void:
	held = false

func _ready() -> void:
	var root := get_parent()
	if submenu == null:
		submenu = _find_submenu(get_tree().current_scene)
	

	# wait for the root to finish building so its Label exists
	await root.ready
	label = root.get("label")
	if label == null:
		push_warning("CombatText: root has no 'label' variable")
		return

	label.autowrap_mode = TextServer.AUTOWRAP_OFF if single_line else TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM   # text grows upward
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.clip_text = false 
	if font:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	_layout()


func _process(delta: float) -> void:
	if label == null:
		return
	_layout()

	# the root sets label.text directly, so we watch for it changing
	if label.text != _last_text:
		if single_line:
			label.text = label.text.replace("\\n", " ").replace("\n", " ")   # line breaks -> spaces
		else:
			label.text = label.text.replace("\\n", "\n")   # literal \n -> real line break
		_last_text = label.text
		_progress = 0.0
		_delay_left = start_delay
		label.visible_characters = 0

	if held:
		return

	if label.visible_characters >= label.get_total_character_count():
		return
	if _delay_left > 0.0:
		_delay_left -= delta
		return
	_progress += chars_per_second * delta
	label.visible_characters = int(_progress)


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var sub_w := vp.x * (submenu.width_percent if submenu else 0.65)
	var sub_h := vp.y * (submenu.height_percent if submenu else 0.25)
	var sub_bottom := submenu.bottom_margin if submenu else 96.0

	var sub_left := vp.x - sub_w
	var sub_top := vp.y - sub_bottom - sub_h

	label.set_anchors_preset(Control.PRESET_TOP_LEFT)

	if use_bottom_spot:
		var left := vp.x * left_percent
		var w := vp.x * width_percent
		if avoid_submenu:
			w = minf(w, sub_left - submenu_gap - left)
		label.size = Vector2(maxf(w, 50.0), text_height)
		label.position = Vector2(left, vp.y - bottom_margin - text_height) + offset
		return

	label.size = Vector2(vp.x * width_percent, text_height)
	var x := sub_left if align_with_submenu else x_override
	label.position = Vector2(x, sub_top - text_height) + offset


func _find_submenu(node: Node) -> CombatSubmenu:
	if node is CombatSubmenu:
		return node
	for c in node.get_children():
		var found := _find_submenu(c)
		if found:
			return found
	return null
