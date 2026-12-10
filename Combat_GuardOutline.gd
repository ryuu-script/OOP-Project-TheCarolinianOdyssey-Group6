class_name CombatGuardOutline
extends Control
## Blue outline around the selector wheel while the player's Guard (Defend/Block) is up.
## Add it as a child of the battle root (the node with control.gd), BELOW CombatSymbol
## in the Scene tree so it draws on top of the wheel. No other script needs changes.
 
@export var symbol_node: CombatSymbol          # optional, found automatically if empty
 
@export_group("Look (adjust here)")
@export var outline_color := Color(0.25, 0.6, 1.0, 1.0)   # the blue
@export_range(1.0, 40.0) var thickness := 10.0             # line width in pixels
@export var glow := true                                   # soft wider glow behind the line
@export_range(0.5, 1.5) var radius_scale := 1.0            # 1.0 = edge of the wheel picture
@export var offset := Vector2(0, 0)                        # x: + right / - left   y: + down / - up
 
@export_group("Green buff icon")
@export var hide_guard_icon := true            # hides the green "Guard" square in the buff row
 
@export_group("Sound")
@export var guard_sound: AudioStream            # drag a .wav / .ogg / .mp3 here, plays when you Defend
@export_range(-40.0, 12.0) var sound_volume_db := 0.0
@export_range(0.0, 0.3) var pitch_variation := 0.05   # small random pitch change so repeats sound less samey
@export var sound_bus := &"Master"
 
@export_group("Animation (adjust here)")
@export var fade_time := 0.25                  # seconds to fade in / out
@export var pulse := true                      # gently breathes while guard is up
@export var pulse_speed := 3.0
@export_range(0.0, 1.0) var pulse_strength := 0.3
 
var _student: Character
var _buff_bar: BuffBar     # the student's row of buff icons
var _alpha := 0.0          # 0 = hidden, 1 = fully shown
var _guard_up := false
var _time := 0.0
var _last_guard: StatusEffect   # the guard effect we last saw, to spot a new Defend
 
 
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
 
	var root := get_parent()
	if symbol_node == null:
		for n in root.get_children():
			if n is CombatSymbol:
				symbol_node = n
				break
	if symbol_node == null:
		push_warning("CombatGuardOutline: no CombatSymbol (selector wheel) found next to me")
 
	# wait for the battle root so the student exists
	await root.ready
	_student = root.get("student")
	if _student == null:
		push_warning("CombatGuardOutline: root has no 'student'")
		return
	for n in root.get_children():
		if n is BuffBar and n.get("_fighter") == _student:
			_buff_bar = n
			break
	# BuffBar connected first, so this runs after it rebuilds its icons
	_student.effects_changed.connect(_refresh_guard)
	_refresh_guard()
 
 
func _refresh_guard() -> void:
	_guard_up = false
	var guard: StatusEffect = null
	for effect in _student.get_effects():
		if effect.kind == StatusEffect.Kind.GUARD:
			_guard_up = true
			guard = effect
			break
	# a different guard effect than before = Defend was just used (also when re-guarding)
	if guard != null and guard != _last_guard:
		_play_guard_sound()
	_last_guard = guard
	if hide_guard_icon:
		_hide_guard_icon()
 
 
# A fresh player each time, so quick repeats overlap instead of cutting each other off.
func _play_guard_sound() -> void:
	if guard_sound == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = guard_sound
	player.volume_db = sound_volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.bus = sound_bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
 
 
# BuffBar makes one icon per effect, in the same order as get_effects().
func _hide_guard_icon() -> void:
	if _buff_bar == null:
		return
	var effects := _student.get_effects()
	var icons := _buff_bar.get_children()
	for i in mini(effects.size(), icons.size()):
		if effects[i].kind == StatusEffect.Kind.GUARD:
			(icons[i] as Control).visible = false
 
 
func _process(delta: float) -> void:
	_time += delta
	var target := 1.0 if _guard_up else 0.0
	var step := delta / maxf(fade_time, 0.01)
	_alpha = move_toward(_alpha, target, step)
	queue_redraw()
 
 
func _draw() -> void:
	if _alpha <= 0.0 or symbol_node == null or symbol_node.symbol == null:
		return
	if not symbol_node.visible:
		return
 
	var s := symbol_node.symbol
	var center := s.position + s.size / 2.0 + offset
	var radius := symbol_node.symbol_size * symbol_node.end_scale / 2.0 * radius_scale
 
	var a := _alpha
	if pulse:
		a *= 1.0 - pulse_strength * (0.5 + 0.5 * sin(_time * pulse_speed))
 
	var col := outline_color
	if glow:
		var g := col
		g.a *= a * 0.35
		draw_arc(center, radius, 0.0, TAU, 128, g, thickness * 2.5, true)
	col.a *= a
	draw_arc(center, radius, 0.0, TAU, 128, col, thickness, true)
 
