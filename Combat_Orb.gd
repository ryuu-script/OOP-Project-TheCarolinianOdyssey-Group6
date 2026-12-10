class_name CombatOrb
extends Control
## Liquid orb health display for the player. Sits on the center of the selector wheel,
## drains like a bottle, with the percentage in the middle.

@export var symbol_node: CombatSymbol          # optional, found automatically if empty

@export_group("Position / Size (adjust here)")
@export var orb_size := 220.0                  # diameter in pixels
@export var offset := Vector2(0, 0)            # x: + right / - left   y: + down / - up

@export_group("Colors (adjust here)")
@export var liquid_color := Color(0.85, 0.1, 0.15, 1.0)    # the liquid
@export var back_color := Color(0.1, 0.02, 0.03, 0.85)     # empty part of the orb
@export var outline_color := Color(1, 1, 1, 1)             # orb outline
@export_range(0.0, 0.2) var outline_width := 0.035         # outline thickness

@export_group("Animation (adjust here)")
@export var drain_speed := 0.6                 # HIGHER = drains faster (1.0 = full orb in 1 sec)
@export var wave_amp := 0.015                  # height of the ripples on the surface
@export var wave_speed := 3.0                  # how fast the ripples move

@export_group("Percentage text")
@export var font: Font                         # drag a .ttf / .otf here
@export var font_size := 48
@export var font_color := Color.WHITE
@export var text_outline_color := Color.BLACK
@export var text_outline_size := 8

@export_group("Original bar")
@export var hide_original_bar := true         # hides the grey bar in the top left

var bar: ProgressBar
var _orb: ColorRect
var _label: Label
var _shown := 1.0

const SHADER := """
shader_type canvas_item;

uniform float fill = 1.0;
uniform vec4 liquid_color : source_color = vec4(0.85, 0.1, 0.15, 1.0);
uniform vec4 back_color : source_color = vec4(0.1, 0.02, 0.03, 0.85);
uniform vec4 outline_color : source_color = vec4(1.0);
uniform float outline_width = 0.035;
uniform float wave_amp = 0.015;
uniform float wave_speed = 3.0;

void fragment() {
	float d = length(UV - vec2(0.5));
	float aa = 0.006;
	float inside = 1.0 - smoothstep(0.5 - aa, 0.5, d);

	// ripples calm down when the orb is nearly full or empty
	float calm = clamp(min(fill, 1.0 - fill) * 12.0, 0.0, 1.0);
	float wave = sin(UV.x * 14.0 + TIME * wave_speed) * wave_amp * calm
			   + sin(UV.x * 7.0 - TIME * wave_speed * 0.7) * wave_amp * 0.6 * calm;
	float surface = 1.0 - fill + wave;
	float liquid = smoothstep(surface - aa, surface + aa, UV.y) * step(0.001, fill);

	vec4 col = mix(back_color, liquid_color, liquid);

	// glossy highlight
	float hl = 1.0 - smoothstep(0.0, 0.14, length((UV - vec2(0.32, 0.27)) * vec2(1.0, 1.7)));
	col.rgb += vec3(hl * 0.25);

	// outline ring
	float ring = smoothstep(0.5 - outline_width - aa, 0.5 - outline_width, d);
	col = mix(col, outline_color, ring);

	COLOR = vec4(col.rgb, col.a * inside);
}
"""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_orb = ColorRect.new()
	_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orb.size = Vector2.ONE * orb_size
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_orb.material = mat
	add_child(_orb)

	_label = Label.new()
	_label.size = _orb.size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		_label.add_theme_font_override("font", font)
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", font_color)
	_label.add_theme_color_override("font_outline_color", text_outline_color)
	_label.add_theme_constant_override("outline_size", text_outline_size)
	_orb.add_child(_label)

	mat.set_shader_parameter("liquid_color", liquid_color)
	mat.set_shader_parameter("back_color", back_color)
	mat.set_shader_parameter("outline_color", outline_color)
	mat.set_shader_parameter("outline_width", outline_width)
	mat.set_shader_parameter("wave_amp", wave_amp)
	mat.set_shader_parameter("wave_speed", wave_speed)

	var root := get_parent()
	if symbol_node == null:
		for n in root.get_children():
			if n is CombatSymbol:
				symbol_node = n
				break

	# wait for the root to finish so its student bar exists
	await root.ready
	bar = root.get("student_bar")
	if bar == null:
		push_warning("CombatOrb: root has no 'student_bar' variable")
		return
	if hide_original_bar:
		bar.visible = false
	_shown = _get_target()


func _get_target() -> float:
	if bar == null or bar.max_value <= 0.0:
		return 1.0
	return clampf(bar.value / bar.max_value, 0.0, 1.0)


func _process(delta: float) -> void:
	# follow the center of the wheel, and appear together with it
	if symbol_node and symbol_node.symbol:
		visible = symbol_node.visible
		var s := symbol_node.symbol
		var center := s.position + s.size / 2.0 + offset
		_orb.position = center - _orb.size / 2.0

	if bar == null:
		return

	_shown = move_toward(_shown, _get_target(), drain_speed * delta)
	(_orb.material as ShaderMaterial).set_shader_parameter("fill", _shown)

	var pct := roundi(_shown * 100.0)
	if pct == 0 and _shown > 0.0:
		pct = 1
	_label.text = "%d%%" % pct
