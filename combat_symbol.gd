class_name CombatSymbol
extends Control
## Battle UI symbol. Sits in the bottom-left corner, rotates 120° per input.

signal selection_changed(index: int)   # 0..slot_count-1, wraps around

@export var texture: Texture2D = preload("res://combatsymbol.png")
@export var symbol_size := 400.0       # match your transition
@export var end_scale := 1.295           # match your transition
@export var start_rot_deg := 30.0      # match your transition's extra rotation
@export var step_deg := 120.0
@export var slot_count := 3            # 360 / 120
@export var rotate_time := 0.2
@export var action_right := &"ui_up"   # rotates clockwise
@export var action_left := &"ui_down"  # rotates counter-clockwise
@export var input_enabled := true
@export var appear_delay := 4.0  


var index := 0
var symbol: TextureRect

var _target_rot := 0.0
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	symbol = TextureRect.new()
	symbol.texture = texture
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	symbol.size = Vector2.ONE * symbol_size
	symbol.pivot_offset = symbol.size / 2.0
	symbol.scale = Vector2.ONE * end_scale
	add_child(symbol)

	_target_rot = deg_to_rad(start_rot_deg)
	symbol.rotation = _target_rot
	_place()
	get_viewport().size_changed.connect(_place)

	# hidden until the delay is over
	visible = false
	var was_enabled := input_enabled
	input_enabled = false
	await get_tree().create_timer(appear_delay).timeout
	visible = true
	input_enabled = was_enabled


func _place() -> void:
	# same math as play_out()
	var vp := get_viewport_rect().size
	var w := symbol_size * end_scale
	var center := Vector2(w / 5.0, vp.y - w / 14.0)
	symbol.position = center - symbol.size / 2.0


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event.is_action_pressed(action_right):
		rotate_symbol(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(action_left):
		rotate_symbol(-1)
		get_viewport().set_input_as_handled()


## dir: +1 = right (clockwise), -1 = left
func rotate_symbol(dir: int) -> void:
	_target_rot += deg_to_rad(step_deg) * dir
	index = posmod(index + dir, slot_count)

	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(symbol, "rotation", _target_rot, rotate_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	selection_changed.emit(index)
