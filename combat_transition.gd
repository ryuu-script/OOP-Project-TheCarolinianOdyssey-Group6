extends CanvasLayer

signal covered    # bands fully in, safe to swap scenes
signal finished   # everything peeled away

@export var symbol_tex: Texture2D = preload("res://symbol.png")
@export var symbol_size := 300.0
@export var colors: Array[Color] = [Color("#b3ffcb"), Color("#036b23"), Color("#01220b")]
@export var thicknesses: Array[float] = [420.0, 280.0, 140.0]  # outer -> inner

var bands: Array[Control] = []
var symbol: TextureRect
var center: Vector2
var vp: Vector2
var L: float
var dir := Vector2(1, -1).normalized()  # bottom-left -> top-right

func _ready() -> void:
	vp = get_viewport().get_visible_rect().size
	center = vp / 2
	L = vp.length() * 1.2

	# bands (outer first so inner draws on top)
	for i in colors.size():
		var b := ColorRect.new()
		b.color = colors[i]
		b.size = Vector2(L, L)
		b.pivot_offset = b.size / 2
		b.rotation = -PI / 4
		b.position = center - b.size / 2
		b.scale = Vector2(1, 0)
		add_child(b)
		bands.append(b)

	# symbol on top
	symbol = TextureRect.new()
	symbol.texture = symbol_tex
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.size = Vector2.ONE * symbol_size
	symbol.pivot_offset = symbol.size / 2
	symbol.position = center - symbol.size / 2
	symbol.scale = Vector2.ZERO
	add_child(symbol)
	#temp , just for testing purposes
	await get_tree().create_timer(0.5).timeout
	await play_in()
	await get_tree().create_timer(0.5).timeout
	play_out()

func play_in() -> void:
	var t := create_tween()
	# 1. symbol grows + spins, stops at final size
	t.tween_property(symbol, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(symbol, "rotation", TAU, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 2. bands expand as a wave: each starts before the last one finishes
	var stagger := 0.12
	var duration := 1.0
	for i in bands.size():
		if i > 0:
			t.parallel()
		t.tween_property(bands[i], "scale:y", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(i * stagger)
	await t.finished
	covered.emit()

func play_out() -> void:
	var t := create_tween()
	var end_scale := 1.7  # final size, tweak to taste
	var end_rot := TAU + deg_to_rad(30.0)  # extra 30 degrees of rotation
	var w := symbol_size * end_scale
	# center sits w/6 inside the corner, so 2/3 of the symbol is visible
	var inset_x := w / 5.0  # distance from left edge
	var inset_y := w / 14.0  # distance from bottom edge
	var corner_center := Vector2(inset_x, vp.y - inset_y)
	var corner := corner_center - symbol.size / 2

	# 1. symbol moves to the corner (bands start peeling at the same time)
	t.tween_property(symbol, "position", corner, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for i in bands.size():
		t.parallel().tween_method(_peel.bind(bands[i]), 1.0, 0.0, 0.35).set_delay(i * 0.12)

	# 2. then it rotates ~30 degrees and enlarges while rotating
	t.tween_property(symbol, "rotation", end_rot, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(symbol, "scale", Vector2.ONE * end_scale, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await t.finished
	await get_tree().create_timer(0.5).timeout
	finished.emit()
	queue_free()
	
	
func _peel(s: float, b: Control) -> void:
	var left_end := center + Vector2(-1, 1).normalized() * (L / 2)  # fixed anchor
	var new_center := left_end + dir * (L * s / 2)
	b.scale.x = s
	b.position = new_center - b.size / 2
