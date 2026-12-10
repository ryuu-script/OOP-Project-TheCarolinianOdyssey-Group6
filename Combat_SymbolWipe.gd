class_name CombatSymbolWipe
extends CanvasLayer
## Circle wipe over the symbol: grows from its center to cover it, then hollows out
## from the center to the edge. Hides the swap between the transition's symbol and Combat_Symbol.

signal covered      # circle fully covers the symbol (the swap happens here)
signal finished

@export var symbol_node: CombatSymbol          # optional, found automatically if empty
@export var transition_node: CanvasLayer       # optional, the first other CanvasLayer is used if empty

@export_group("Timing (adjust here)")
@export var start_delay := 1.5     # seconds after the scene starts when the circle BEGINS growing
@export var grow_time := 0.25      # how long it takes to fill (HIGHER = slower)
@export var hold_time := 0.05      # pause while fully covered
@export var hollow_time := 0.35    # how long it takes to hollow out (HIGHER = slower)

@export_group("Look (adjust here)")
@export var circle_color := Color.WHITE        # use a solid color (alpha 1)
@export var radius_margin := 1.05              # 1.0 = just reaches the symbol's corners, higher = bigger circle
@export var center_offset := Vector2.ZERO      # nudge: x + right / - left, y + down / - up

@export_group("Old symbol")
@export var hide_transition_at_cover := true   # hides the transition's copy once the circle covers it

var _canvas: Control
var _outer := 0.0      # radius of the filled circle
var _inner := 0.0      # radius of the hole (0 = no hole yet)
var _max_r := 0.0
var _center := Vector2.ZERO


func _init() -> void:
	layer = 10         # above Combat_Transition, which is on layer 1 by default


func _ready() -> void:
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_on_draw)

	await get_tree().create_timer(start_delay).timeout
	_play()


func _play() -> void:
	var root := get_parent()
	if symbol_node == null:
		for n in root.get_children():
			if n is CombatSymbol:
				symbol_node = n
				break
	if symbol_node == null or symbol_node.symbol == null:
		push_warning("CombatSymbolWipe: no CombatSymbol found")
		return

	# same center as the wheel, and big enough to cover the whole (rotated) symbol
	var s := symbol_node.symbol
	_center = symbol_node.get_global_transform() * (s.position + s.size / 2.0) + center_offset
	_max_r = (s.size * s.scale).length() / 2.0 * radius_margin
	_outer = 0.0
	_inner = 0.0

	var tw := create_tween()
	tw.tween_method(_set_outer, 0.0, _max_r, grow_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_on_covered)
	tw.tween_interval(hold_time)
	tw.tween_method(_set_inner, 0.0, _max_r, hollow_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_done)


func _on_covered() -> void:
	if hide_transition_at_cover:
		var t := transition_node
		if t == null:
			for n in get_parent().get_children():
				if n is CanvasLayer and n != self:
					t = n
					break
		if t:
			t.visible = false
	covered.emit()


func _on_done() -> void:
	_outer = 0.0
	_inner = 0.0
	_canvas.queue_redraw()
	finished.emit()


func _set_outer(v: float) -> void:
	_outer = v
	_canvas.queue_redraw()


func _set_inner(v: float) -> void:
	_inner = v
	_canvas.queue_redraw()


func _on_draw() -> void:
	if _outer <= 0.0:
		return
	if _inner <= 0.0:
		_canvas.draw_circle(_center, _outer, circle_color)
	elif _inner < _outer:
		# ring from the hole radius out to the circle radius
		var width := _outer - _inner
		_canvas.draw_arc(_center, _inner + width / 2.0, 0.0, TAU, 128, circle_color, width, true)
