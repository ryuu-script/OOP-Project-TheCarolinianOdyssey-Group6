extends CanvasLayer
## The battle-end transition: Combat_Transition's exit played backwards.
## It starts hidden. control.gd calls play() when the battle ends, waits for it,
## then leaves the scene while the screen is fully covered.
##
## The intro ends with the symbol in the bottom-left corner and the bands peeled away.
## This starts from that picture and rewinds it: the symbol shrinks and turns back,
## then slides to the middle while the bands sweep back over the screen.
## Once covered, the battle is left and the green closes as shrinking circles
## (darkest first) while the symbol shrinks away, revealing the next scene.
 
signal covered  # screen fully covered, safe to change scene
 
# Keep these the same as on Combat_Transition so both halves match.
@export var symbol_tex: Texture2D = preload("res://symbol.png")
@export var symbol_size := 300.0
@export var colors: Array[Color] = [Color("#b3ffcb"), Color("#036b23"), Color("#01220b")]
@export var end_scale := 1.7  # symbol size in the corner (same as Combat_Transition's play_out)
@export var hold_time := 0.3  # how long the covered screen stays before the scene changes
@export var circle_time := 0.7  # how long each green circle takes to shrink away
@export var circle_stagger := 0.12  # delay between the circles
 
const CIRCLE_SHADER := """
shader_type canvas_item;
uniform vec4 fill : source_color;
uniform float radius = 1000.0;
uniform vec2 rect_size = vec2(1.0);
void fragment() {
	float d = length(UV * rect_size - rect_size * 0.5);
	COLOR = fill;
	COLOR.a *= 1.0 - smoothstep(radius - 1.5, radius + 1.5, d);
}
"""
 
var circles: Array[ColorRect] = []
 
var bands: Array[Control] = []
var symbol: TextureRect
var center: Vector2
var vp: Vector2
var L: float
var dir := Vector2(1, -1).normalized()  # bottom-left -> top-right
 
 
func _ready() -> void:
	layer = 100  # draw over everything else in the battle
	visible = false
	vp = get_viewport().get_visible_rect().size
	center = vp / 2
	L = vp.length() * 1.2
 
	# Bands, outer first so the inner ones draw on top. They start fully peeled (invisible).
	for i in colors.size():
		var b := ColorRect.new()
		b.color = colors[i]
		b.size = Vector2(L, L)
		b.pivot_offset = b.size / 2
		b.rotation = -PI / 4
		add_child(b)
		bands.append(b)
		_peel(0.0, b)
 
	# Symbol starts where the intro left it: big and turned, in the bottom-left corner.
	symbol = TextureRect.new()
	symbol.texture = symbol_tex
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.size = Vector2.ONE * symbol_size
	symbol.pivot_offset = symbol.size / 2
	var w := symbol_size * end_scale
	var corner_center := Vector2(w / 5.0, vp.y - w / 14.0)
	symbol.position = corner_center - symbol.size / 2
	symbol.rotation = TAU + deg_to_rad(30.0)
	symbol.scale = Vector2.ONE * end_scale
	add_child(symbol)
 
 
func play() -> void:
	visible = true
	var t := create_tween()
 
	# 1. (reverse of the intro's last step) symbol shrinks and turns back 30 degrees
	t.tween_property(symbol, "rotation", TAU, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(symbol, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
 
	# 2. symbol slides back to the middle while the bands sweep back in.
	#    The innermost band peeled last in the intro, so it comes back first here.
	t.tween_property(symbol, "position", center - symbol.size / 2, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var last := bands.size() - 1
	for i in bands.size():
		t.parallel().tween_method(_peel.bind(bands[i]), 0.0, 1.0, 0.35).set_delay((last - i) * 0.12)
 
	await t.finished
	await get_tree().create_timer(hold_time).timeout
 
	# Move to the top of the game so this survives the scene change, then
	# return to control.gd, which leaves the battle. The reveal keeps running.
	reparent(get_tree().root)
	covered.emit()
	_close_circles()
 
 
func _close_circles() -> void:
	# Swap the bands for full-screen circles of the same colours (looks identical).
	var start_radius := vp.length() / 2.0 + 4.0
	for c in colors:
		var r := ColorRect.new()
		r.size = vp
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = CIRCLE_SHADER
		mat.set_shader_parameter("fill", c)
		mat.set_shader_parameter("rect_size", vp)
		mat.set_shader_parameter("radius", start_radius)
		r.material = mat
		add_child(r)
		move_child(r, symbol.get_index())  # keep the symbol on top
		circles.append(r)
	for b in bands:
		b.visible = false
 
	# Give the next scene a moment to load underneath.
	await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
 
	var t := create_tween()
	t.tween_property(symbol, "scale", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	# Darkest circle (on top) closes first, so the lighter greens show for a moment.
	var last := circles.size() - 1
	for i in circles.size():
		t.parallel().tween_method(_set_radius.bind(circles[i]), start_radius, 0.0, circle_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).set_delay((last - i) * circle_stagger)
	await t.finished
	queue_free()
 
 
func _set_radius(r: float, rect: ColorRect) -> void:
	(rect.material as ShaderMaterial).set_shader_parameter("radius", r)
 
 
func _peel(s: float, b: Control) -> void:
	var left_end := center + Vector2(-1, 1).normalized() * (L / 2)  # fixed anchor
	var new_center := left_end + dir * (L * s / 2)
	b.scale.x = s
	b.position = new_center - b.size / 2
 
