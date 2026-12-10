class_name CombatLightning
extends Control
## Big lightning strike on the player when one attack takes away more than
## Damage Threshold HP (default: more than 40). The bottom of the bolt sits at the
## player's feet. Works in every fight, not just the Dean's.
##
## HOW TO USE: Control node, child of the battle root, directly BELOW Combat_VFX
## (so it draws over the sprites and normal effects, but under the wheel and menus).
## Drag the lightning sprite sheet into Sheet and set Columns / Rows.
## No other script needs changes.

## Sent when the strike (and the pause after it) is over. control.gd waits for this
## before the defeat starts, so a killing blow shows the lightning first.
signal finished

@export_group("Lightning sheet (adjust here)")
## Godot can't play .gif: use a sprite sheet PNG (frames in a grid, left to right, top to bottom).
@export var sheet: Texture2D
@export var columns := 4
@export var rows := 1
## Off = frames are read left to right, then the next row (most sheets).
## On = frames are read top to bottom, then the next column.
@export var frames_go_down := false
## Empty pixels around and between the frames (the "padding" from the sheet exporter).
@export var padding := 0
## First frame to play, counted from 0 (left to right, top to bottom). Skips empty frames
## at the start of the sheet. KERCHOW.png: 32.
@export var first_frame := 0
## How many frames to play from First Frame. 0 = all the rest. KERCHOW.png: 33.
@export var frame_count := 0
@export_range(0.05, 5.0, 0.05, "suffix:s") var play_time := 0.8
## On = the bolt always reaches from the top of the screen down to the player's feet
## (Height Percent is ignored).
@export var top_to_feet := true
## Only with Top To Feet: px the bolt sticks out past the top of the screen.
@export var top_overshoot := 0.0
## Bolt height as % of screen height, when Top To Feet is off. 1 = full screen tall.
@export_range(0.1, 2.0, 0.05) var height_percent := 1.0
## px nudge: x + right / - left, y + down / - up (0, 0 = bottom of bolt at the player's feet)
@export var offset := Vector2.ZERO
@export var pixel_art := false
## Where the ground (the bolt's impact point) is inside one frame: 0 = top edge,
## 1 = bottom edge. This point lands on the player's feet. KERCHOW.png: about 0.82.
@export_range(0.0, 1.0, 0.01) var ground_line := 0.82

@export_group("Repeat (adjust here)")
## Seconds between the hit landing and the FIRST bolt.
@export_range(0.0, 3.0, 0.01, "suffix:s") var start_delay := 0.0
## How many bolts strike, one after the other.
@export_range(1, 10, 1) var strike_count := 3
## Seconds between the bolts. Shorter than Play Time = they overlap (more violent).
@export_range(0.0, 2.0, 0.01, "suffix:s") var strike_delay := 0.2
## Random left/right shift (px) for the 2nd, 3rd... bolt, so they don't stack exactly. 0 = same spot.
@export var bolt_spread := 25.0
## Randomly mirror the 2nd, 3rd... bolt for variety.
@export var random_mirror := true

@export_group("When")
## The strike plays when ONE hit takes away MORE than this much HP.
@export var damage_threshold := 40
## On = the normal hit / crit effect from Combat_VFX is removed for that hit.
@export var replace_normal_hit_effect := true
## If the strike kills you: extra seconds after the bolt before the defeat starts.
@export_range(0.0, 3.0, 0.05, "suffix:s") var pause_before_defeat := 0.2

@export_group("Extras")
@export var sound: AudioStream                 # thunder sound. Empty = none
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db := 0.0
## Quick white flash over the whole screen when the bolt lands.
@export var screen_flash := true
@export var flash_color := Color(1, 1, 1, 0.7)
@export var flash_time := 0.25
## Test: press L while the battle runs to play the strike (picture only, no damage).
@export var test_key := false

@export_group("Debug")
## Press Backspace in battle: the player takes a REAL hit of Debug Damage, exactly like
## an enemy attack would do it. Over 40 = lightning, and if it kills you, the defeat
## plays after the bolt. Turn this off before you ship the game.
@export var debug_backspace := true
## 45 = the Dean's biggest hit. Set it to the player's HP or more to test dying.
@export var debug_damage := 45

var _root
var _stage
var _vfx
var _flash: ColorRect
var _bolts: Array[Dictionary] = []   # bolts on screen right now
var _to_spawn := 0         # bolts of this strike still waiting for their turn
var _busy := false         # true from the strike until `finished` is sent
var _finishing := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root = get_parent()

	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(flash_color, 0.0)
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	await _root.ready
	for c in _root.get_children():
		var s = c.get_script()
		if s == null:
			continue
		match s.get_global_name():
			"CombatStage": _stage = c
			"CombatVFX": _vfx = c
	var student = _root.get("student")
	if student and student.has_signal("hp_changed"):
		var last := [int(student.hp)]   # array so the lambda below can change it
		var on_hp := func(current: int, _maximum: int) -> void:
			if last[0] - current > damage_threshold:
				strike()
			elif current <= 0 and current < last[0]:
				# HP can't go below 0, so a killing blow can look smaller than it was
				# (45 damage on 20 HP only takes 20). Check the real number in the battle text.
				_busy = true   # makes control.gd wait for us before the defeat
				_check_killing_blow.call_deferred()
			last[0] = current
		student.hp_changed.connect(on_hp)


## Plays the strike. You can call this from other scripts too.
func strike() -> void:
	if sheet == null:
		push_warning("CombatLightning: no Sheet set, nothing to play")
		if _busy and _bolts.is_empty() and _to_spawn <= 0:
			_busy = false
			finished.emit()   # never keep the defeat waiting
		return
	var pad := float(padding)
	print("[Lightning] sheet %d x %d, %d columns x %d rows, padding %d -> each frame %.1f x %.1f px" % [
		sheet.get_width(), sheet.get_height(), columns, rows, padding,
		(sheet.get_width() - pad * (columns + 1)) / maxi(columns, 1),
		(sheet.get_height() - pad * (rows + 1)) / maxi(rows, 1)])
	_busy = true
	for k in strike_count:
		_to_spawn += 1
		var wait := start_delay + strike_delay * k
		if wait <= 0.0:
			_spawn_bolt(k == 0)
		else:
			get_tree().create_timer(wait).timeout.connect(_spawn_bolt.bind(k == 0))
	if replace_normal_hit_effect:
		_remove_normal_effect()


# Reads "... for 45 damage." from the battle text, which shows the full hit.
func _check_killing_blow() -> void:
	var re := RegEx.new()
	re.compile("(\\d+) damage")
	var m := re.search(str(_root.label.text))
	if m and int(m.get_string(1)) > damage_threshold:
		strike()
		return
	_busy = false
	finished.emit()   # not big enough: let the defeat start


# One bolt: its own picture, thunder sound and flash.
func _spawn_bolt(first: bool) -> void:
	_to_spawn -= 1
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel_art \
			else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	var atlas := AtlasTexture.new()
	rect.texture = atlas
	if not first:
		rect.flip_h = random_mirror and randf() < 0.5
	add_child(rect)
	move_child(_flash, -1)   # the screen flash stays on top of every bolt
	var bolt := {
		"rect": rect, "atlas": atlas, "time": 0.0,
		"shift": 0.0 if first else randf_range(-bolt_spread, bolt_spread),
	}
	_bolts.append(bolt)
	_show_frame(bolt)
	if sound:
		var p := AudioStreamPlayer.new()
		p.stream = sound
		p.volume_db = volume_db
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()
	if screen_flash:
		_flash.color = flash_color
		create_tween().tween_property(_flash, "color:a", 0.0, maxf(flash_time, 0.01))


# Combat_VFX starts its hit effect a moment later, so wait one frame, then take it away.
func _remove_normal_effect() -> void:
	if _vfx == null:
		return
	await get_tree().process_frame
	var playing = _vfx.get("_playing")
	if not (playing is Array):
		return
	for fx in playing.duplicate():
		if fx.on_player and (fx.kind == "hit" or fx.kind == "crit"):
			fx.rect.queue_free()
			playing.erase(fx)


func _process(delta: float) -> void:
	for bolt in _bolts.duplicate():
		bolt.time += delta
		if bolt.time >= play_time:
			bolt.rect.queue_free()
			_bolts.erase(bolt)
		else:
			_show_frame(bolt)
	if _busy and not _finishing and _bolts.is_empty() and _to_spawn <= 0:
		_finish()


## True while the strike is playing (control.gd asks this before starting the defeat).
func is_playing() -> bool:
	return _busy


func _finish() -> void:
	_finishing = true
	var dead = _root.get("student") and _root.student.is_defeated()
	if dead and pause_before_defeat > 0.0:
		await get_tree().create_timer(pause_before_defeat).timeout
	_finishing = false
	if not _bolts.is_empty() or _to_spawn > 0:
		return   # a new strike started meanwhile, it will finish instead
	_busy = false
	finished.emit()


func _show_frame(bolt: Dictionary) -> void:
	var cols := maxi(columns, 1)
	var rws := maxi(rows, 1)
	var first := clampi(first_frame, 0, cols * rws - 1)
	var count := frame_count if frame_count > 0 else cols * rws - first
	count = clampi(count, 1, cols * rws - first)
	var i := first + clampi(int(bolt.time / maxf(play_time, 0.01) * count), 0, count - 1)
	# padding sits around the edge and between frames: pad, frame, pad, frame, ..., pad
	var pad := float(padding)
	var cell := Vector2((sheet.get_width() - pad * (cols + 1)) / cols,
			(sheet.get_height() - pad * (rws + 1)) / rws)
	var slot := Vector2(i % cols, i / cols)
	if frames_go_down:
		slot = Vector2(i / rws, i % rws)
	var corner := Vector2(pad, pad) + slot * (cell + Vector2(pad, pad))
	var atlas: AtlasTexture = bolt.atlas
	atlas.atlas = sheet
	atlas.region = Rect2(corner, cell)

	# bottom-center of the bolt = bottom-center of the player sprite
	var vp := get_viewport_rect().size
	var feet := Vector2(vp.x * 0.25, vp.y * 0.62)
	var player = _stage.get("_player") if _stage else null
	if player is Control and player.size.y > 0.0:
		var r: Rect2 = player.get_global_rect()
		feet = Vector2(r.get_center().x, r.end.y) - global_position
	var h := vp.y * height_percent
	if top_to_feet:
		# top of the screen down to the feet (the ground line sits on the feet)
		h = (feet.y + offset.y + top_overshoot) / maxf(ground_line, 0.05)
	var w := h * cell.x / maxf(cell.y, 1.0)
	var rect: TextureRect = bolt.rect
	rect.size = Vector2(w, h)
	rect.position = feet - Vector2(w / 2.0, h * ground_line) + offset + Vector2(bolt.shift, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if test_key and key.keycode == KEY_L:
		strike()
	elif debug_backspace and key.keycode == KEY_BACKSPACE:
		get_viewport().set_input_as_handled()
		_debug_hit()


# A real hit on the player, so the lightning, HP orb, hit effects and death all react
# the way they do in a real fight.
func _debug_hit() -> void:
	var student = _root.get("student")
	if student == null or _root._battle_over or student.is_defeated():
		return
	print("[Lightning debug] player takes %d damage" % debug_damage)
	student.lose_hp(debug_damage)   # straight HP loss, no Guard / Intelligence dodge
	_root.label.text = "DEBUG: you take %d damage." % debug_damage
	if student.is_defeated():
		_root._end_battle(false)       # same call the enemy turn makes when you fall
