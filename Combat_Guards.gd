class_name CombatGuards
extends Control
## Dean fight: the Dean, Guard A and Guard B stand on a rotating carousel.
##  - the enemy in the CENTER (front) is the one you are aiming at
##  - Up / Down in the target step turns the carousel (Combat_TargetSelect tells us who)
##  - the side ones sit further back: smaller, darker, a bit higher
##  - every enemy has a small slanted HP bar above it that rides along with the carousel
##  - hits: red flash + shake + hit sound (Combat_Stage settings) and hit/crit effect (Combat_VFX)
##  - defeated guards fade out
## In fights with one enemy this node does nothing and Combat_Stage draws the enemy as usual.
##
## HOW TO USE: Control node, child of the battle root, directly BELOW Combat_Stage
## (above teacher). No other script needs changes.

@export_group("Guard pictures (adjust here)")
@export var guard_a_texture: Texture2D
## Empty = Guard B uses Guard A's picture.
@export var guard_b_texture: Texture2D
## Frames side by side in the sheet. 1 = plain png.
@export var columns := 2
@export var fps := 3.0
@export var flip_guards := false
## Guard height as % of screen height (the Dean uses Combat_Stage's Enemy Height).
@export var guard_height := 0.28

@export_group("Dean fight background (adjust here)")
## Replaces Combat_Stage's Background Texture, only in the Dean fight. Empty = keep the normal one.
@export var background_texture: Texture2D
## On = also replace Combat_Stage's background color in the Dean fight.
@export var change_background_color := false
@export var background_color := Color(0.15, 0.05, 0.08)
## Image width as % of screen width (same as Combat_Stage's Bg Width). 0 = keep Combat_Stage's.
@export_range(0.0, 1.0, 0.01) var background_width := 0.0

@export_group("Dean fight music (adjust here)")
## Boss music for the Dean fight. Replaces Combat_Music's Battle Music, only in this fight.
## Empty = the regular battle music plays. It loops by itself.
@export var boss_music: AudioStream
## Loudness of the boss music: 0 = as recorded, -6 = quieter, +6 = louder.
@export_range(-40.0, 10.0, 0.5) var boss_music_volume_db := 0.0

@export_group("Carousel (adjust here)")
## Middle of the carousel, as % of the screen. Point = bottom-center of the front sprite.
@export var center := Vector2(0.72, 0.64)
## How far the side enemies sit from the middle, as % of screen width.
@export_range(0.0, 0.5, 0.01) var radius := 0.14
## Size of the enemies at the back (1 = same as the front one).
@export_range(0.2, 1.0, 0.01) var back_scale := 0.7
## Brightness of the enemies at the back (1 = no darkening).
@export_range(0.0, 1.0, 0.01) var back_brightness := 0.55
## px the back enemies are raised, so they look further away.
@export var back_lift := 30.0
## HIGHER = the carousel turns faster.
@export var turn_speed := 10.0

@export_group("HP bars (adjust here)")
## Small HP bars above each sprite. Off by default: the big HP box rolls between enemies instead.
@export var show_bars := false
@export var bar_width := 170.0               # width of the front bar (back ones shrink)
@export var bar_height := 16.0
@export var bar_gap := 14.0                  # space between the bar and the sprite's head
@export_range(0.0, 1.0) var bar_slant := 0.6
@export var show_names := true
@export var name_font_size := 18
@export var drain_speed := 0.5               # HIGHER = bars drain faster
## Colors come from the slanted HP box (Combat_EnemyBar) when it is in the scene.

@export_group("Defeated")
## How see-through a defeated guard ends up. 0 = gone, 0.3 = faint.
@export_range(0.0, 1.0, 0.05) var defeated_alpha := 0.0
@export var defeat_fade_time := 0.6

@export_group("Hit effect")
@export var flash_and_shake := true          # uses Combat_Stage's flash color, shake and hit sound
@export var play_vfx := true                 # uses Combat_VFX's hit / crit sheets

@export_group("Old UI")
## Hides the old grey HP bars, names, "Next:" lines, buff icons and "Target:" buttons
## that the battle script makes for the guards.
@export var hide_old_guard_ui := true

var _root
var _stage
var _vfx
var _bar_box
var _target_select
var _active := false
var _set_up := false
var _sprites: Control        # holds the 3 sprites, re-ordered so the front one draws on top
var _fx_layer: Control
var _bar_layer: Control
var _rects: Array[TextureRect] = []      # one per enemy, index = enemy index (0 = Dean)
var _frames: Array[AtlasTexture] = []
var _alpha: Array[float] = []
var _shown_hp: Array[float] = []
var _depth: Array[float] = []
var _rot := 0.0              # carousel angle in "slots" (0 = Dean in front)
var _rot_goal := 0.0
var _goal_index := 0
var _shake := {}
var _flash := {}
var _effects: Array[Dictionary] = []
var _audio: AudioStreamPlayer
var _time := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root = get_parent()
	_audio = AudioStreamPlayer.new()
	add_child(_audio)
	_sprites = _layer()
	_fx_layer = _layer()
	_bar_layer = _layer()
	_bar_layer.draw.connect(_draw_bars)

	await _root.ready
	for c in _root.get_children():
		var s = c.get_script()
		if s == null:
			continue
		match s.get_global_name():
			"CombatStage": _stage = c
			"CombatVFX": _vfx = c
			"CombatTargetSelect": _target_select = c
			"CombatEnemyBar": _bar_box = c
	if _bar_box == null:
		_bar_box = _find(_root, "CombatEnemyBar")

	var n: int = _root.enemies.size()
	_active = n > 1 and _stage != null
	if n > 1 and _stage == null:
		push_warning("CombatGuards: no Combat_Stage found, carousel is off")
	if not _active:
		return
	_apply_background()
	_apply_music()
	for i in n:
		var r := TextureRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		_sprites.add_child(r)
		_rects.append(r)
		_frames.append(AtlasTexture.new())
		_alpha.append(1.0)
		_shown_hp.append(_hp_ratio(i))
		_depth.append(0.0)
		if i > 0:
			_watch(_root.enemies[i], i)   # the Dean's hits are handled by Combat_Stage
	_set_up = true


# Dean fight only: swap Combat_Stage's background (it redraws from these every frame).
func _apply_background() -> void:
	if background_texture:
		_stage.background_texture = background_texture
	if change_background_color:
		_stage.fill_screen_with_color = true
		_stage.background_color = background_color
	if background_width > 0.0:
		_stage.bg_width = background_width


# Dean fight only: swap Combat_Music's song before it starts (it waits Start Delay first).
func _apply_music() -> void:
	if boss_music == null:
		return
	for c in _root.find_children("*", "Node", true, false):   # anywhere in the battle scene
		if "battle_music" in c and c.get("_music") is AudioStreamPlayer:
			var player: AudioStreamPlayer = c.get("_music")
			var looped := boss_music.duplicate()
			if "loop" in looped:
				looped.loop = true   # works for MP3 and OGG, no import settings needed
			var was_playing := player.playing
			player.stream = looped
			player.volume_db = boss_music_volume_db
			if was_playing:
				player.play()
			return
	push_warning("CombatGuards: no Combat_Music node found, boss music is off")


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


func _find(node: Node, cls: String) -> Node:
	for c in node.get_children():
		var s = c.get_script()
		if s and s.get_global_name() == cls:
			return c
		var found := _find(c, cls)
		if found:
			return found
	return null


func _hp_ratio(i: int) -> float:
	var e = _root.enemies[i]
	return clampf(float(e.hp) / maxf(float(e.max_hp), 1.0), 0.0, 1.0)


# --- Every frame -------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _set_up:
		return
	if hide_old_guard_ui:
		_hide_old_ui()
	_time += delta
	for r in _shake.keys():
		_shake[r] = maxf(_shake[r] - delta, 0.0)

	# appear together with Combat_Stage's sprites (they fade in after a delay)
	var items = _stage.get("_items")
	if items is Control:
		visible = items.visible
		modulate.a = items.modulate.a
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _stage.pixel_art \
			else CanvasItem.TEXTURE_FILTER_PARENT_NODE

	_turn(delta)
	_place_all()
	for i in _shown_hp.size():
		_shown_hp[i] = move_toward(_shown_hp[i], _hp_ratio(i), drain_speed * delta)
	_update_effects(delta)
	_bar_layer.queue_redraw()


# Turns the carousel toward whoever the target step (or the HP box) is showing.
func _turn(delta: float) -> void:
	var n := _rects.size()
	var want := 0
	if _target_select:
		want = int(_target_select.focus_index)
	if want != _goal_index:
		var d := posmod(want - _goal_index, n)
		if d > n / 2:
			d -= n                 # the short way round
		_rot_goal += d
		_goal_index = want
	_rot = lerpf(_rot, _rot_goal, 1.0 - exp(-turn_speed * delta))


func _place_all() -> void:
	var vp := get_viewport_rect().size
	var n := _rects.size()
	var dean_src: TextureRect = _stage.get("_enemy")
	for i in n:
		var ang := (i - _rot) * TAU / n
		var front := (cos(ang) + 1.0) / 2.0           # 1 = in front, 0 = at the back
		_depth[i] = front
		var s := lerpf(back_scale, 1.0, front)
		var r := _rects[i]

		var tex: Texture2D
		var height := guard_height
		if i == 0:
			tex = dean_src.texture if dean_src else null
			height = _stage.enemy_height
		else:
			tex = guard_a_texture
			if i == 2 and guard_b_texture:
				tex = guard_b_texture
			if tex:
				tex = _frame(_frames[i], tex)
		r.visible = tex != null and _alpha[i] > 0.0
		if tex == null:
			continue

		var h := vp.y * height * s
		var w := h * tex.get_width() / maxf(tex.get_height(), 1.0)
		var x := vp.x * center.x + sin(ang) * vp.x * radius
		var bottom := vp.y * center.y - (1.0 - front) * back_lift
		var shake := _shake_offset(r)
		if i == 0 and dean_src:
			shake = _dean_shake(dean_src, vp)
		r.texture = tex
		r.size = Vector2(w, h)
		r.position = Vector2(x - w / 2.0, bottom - h) + shake
		r.flip_h = _stage.flip_enemy if i == 0 else flip_guards
		var b := lerpf(back_brightness, 1.0, front)
		r.self_modulate = Color(b, b, b, _alpha[i])
		r.queue_redraw()

		if i == 0 and dean_src:
			# Combat_Stage still owns the Dean (his flash, his hit sound, VFX position):
			# move its sprite onto our spot, make it invisible, and copy its flash.
			r.modulate = dean_src.modulate
			dean_src.position = r.position
			dean_src.size = r.size
			dean_src.self_modulate.a = 0.0

	# front one drawn last (on top)
	var order := range(n)
	order.sort_custom(func(a, b): return _depth[a] < _depth[b])
	for k in order.size():
		_sprites.move_child(_rects[order[k]], k)


# Combat_Stage puts its shake into the sprite's position. Pull it back out.
func _dean_shake(src: TextureRect, vp: Vector2) -> Vector2:
	var base: Vector2 = Vector2(vp.x * _stage.enemy_pos.x - src.size.x / 2.0,
			vp.y * _stage.enemy_pos.y - src.size.y) + _stage.enemy_offset
	var off: Vector2 = src.position - base
	# only trust it while Combat_Stage is shaking (otherwise it is our own position from last frame)
	if _stage._shake.get(src, 0.0) > 0.0 and off.length() <= _stage.shake_strength * 1.5:
		return off
	return Vector2.ZERO


func _frame(frame: AtlasTexture, sheet: Texture2D) -> Texture2D:
	if columns <= 1:
		return sheet
	var w := float(sheet.get_width()) / columns
	var f := int(_time * fps) % columns
	frame.atlas = sheet
	frame.region = Rect2(f * w, 0.0, w, sheet.get_height())
	return frame


# --- HP bars above each enemy ------------------------------------------------------

func _draw_bars() -> void:
	if not _set_up or not show_bars:
		return
	var order := range(_rects.size())
	order.sort_custom(func(a, b): return _depth[a] < _depth[b])
	var font: Font = _bar_box.font if _bar_box and _bar_box.font else ThemeDB.fallback_font
	for i in order:
		var r := _rects[i]
		if not r.visible:
			continue
		var s := lerpf(back_scale, 1.0, _depth[i])
		var b := lerpf(back_brightness, 1.0, _depth[i])
		var tint := Color(b, b, b, _alpha[i])
		var w := bar_width * s
		var h := bar_height * s
		var sl := bar_slant * h
		var pos := Vector2(r.position.x + r.size.x / 2.0 - w / 2.0, r.position.y - bar_gap * s - h)

		_bar_layer.draw_colored_polygon(_para(pos, Vector2(w, h), sl), _col("track_color", Color(0.25, 0.25, 0.3)) * tint)
		var v := _shown_hp[i]
		if v > 0.0:
			var fill_w := sl + (w - sl) * v
			_bar_layer.draw_colored_polygon(_para(pos, Vector2(fill_w, h), sl), _hp_color(v) * tint)
		var pts := _para(pos, Vector2(w, h), sl)
		pts.append(pts[0])
		_bar_layer.draw_polyline(pts, _col("bar_outline_color", Color.WHITE) * tint, 2.0, true)

		if show_names:
			var fsize := maxi(int(name_font_size * s), 8)
			var text: String = _root.enemies[i].display_name
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
			var tp := Vector2(pos.x + w / 2.0 - tw / 2.0, pos.y - 4.0)
			_bar_layer.draw_string_outline(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 4, Color(0, 0, 0, tint.a))
			_bar_layer.draw_string(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, _col("name_color", Color.WHITE) * tint)


func _para(pos: Vector2, sz: Vector2, s: float) -> PackedVector2Array:
	return PackedVector2Array([pos, pos + Vector2(sz.x - s, 0.0), pos + sz, pos + Vector2(s, sz.y)])


func _col(prop: String, fallback: Color) -> Color:
	if _bar_box:
		var c = _bar_box.get(prop)
		if c is Color:
			return c
	return fallback


func _hp_color(v: float) -> Color:
	var mid: float = _bar_box.mid_threshold if _bar_box else 0.5
	var low: float = _bar_box.low_threshold if _bar_box else 0.2
	if v > mid:
		return _col("hp_high_color", Color(0.3, 0.85, 0.35))
	if v > low:
		return _col("hp_mid_color", Color(0.95, 0.8, 0.2))
	return _col("hp_low_color", Color(0.9, 0.2, 0.2))


# --- Old side panel from the battle script ------------------------------------------

func _hide_old_ui() -> void:
	for i in range(1, _root._name_labels.size()):
		_root._name_labels[i].visible = false
	for i in range(1, _root._intent_labels.size()):
		_root._intent_labels[i].visible = false
	for b in _root._target_buttons:
		b.get_parent().visible = false   # the "Target:" row
	var buff_bars := 0
	for c in _root.get_children():
		if c is ProgressBar and c != _root.student_bar and c != _root.teacher_bar:
			c.visible = false
		elif c is BuffBar:
			buff_bars += 1
			if buff_bars > 2:   # 1st = student, 2nd = main enemy, the rest = guards
				c.visible = false


# --- Guard hits ------------------------------------------------------------------------

func _watch(guard, i: int) -> void:
	var last := [int(guard.hp)]   # array so the lambda below can change it
	var on_hp := func(current: int, _maximum: int) -> void:
		if current < last[0]:
			_on_hit.call_deferred(i, last[0] - current)   # deferred: the battle text is set right after
		last[0] = current
		if current <= 0:
			_fade_out(i)
	guard.hp_changed.connect(on_hp)


func _fade_out(i: int) -> void:
	var set_alpha := func(a: float) -> void:
		_alpha[i] = a
	create_tween().tween_method(set_alpha, _alpha[i], defeated_alpha, maxf(defeat_fade_time, 0.01))


func _on_hit(i: int, damage: int) -> void:
	var rect := _rects[i]
	var crit := _is_crit(damage)
	if flash_and_shake and _stage.hit_effect:
		_shake[rect] = _stage.shake_time
		if _flash.has(rect) and _flash[rect].is_valid():
			_flash[rect].kill()
		rect.modulate = _stage.flash_color
		var tw := create_tween()
		tw.tween_property(rect, "modulate", Color.WHITE, maxf(_stage.flash_time, 0.01))
		_flash[rect] = tw
		var crit_sound_plays: bool = crit and _vfx and _vfx.crit_sound and _vfx.crit_replaces_hit_sound
		if _stage.hit_sound and not crit_sound_plays:
			_audio.stream = _stage.hit_sound
			_audio.volume_db = _stage.hit_volume_db
			_audio.pitch_scale = 1.0 + randf_range(-_stage.hit_pitch_variation, _stage.hit_pitch_variation)
			_audio.play()
	if play_vfx and _vfx:
		if crit:
			_play_effect("crit", rect)
			_vfx._play_crit_sound()
		elif _vfx.hit_on_enemy:
			_play_effect("hit", rect)


func _is_crit(damage: int) -> bool:
	if _vfx == null or _vfx.crit_sheet == null:
		return false
	var limit: int = _vfx.crit_damage_threshold
	return (limit > 0 and damage > limit) or _vfx._is_crit()


func _shake_offset(rect: TextureRect) -> Vector2:
	var left: float = _shake.get(rect, 0.0)
	if left <= 0.0 or _stage.shake_time <= 0.0:
		return Vector2.ZERO
	var s: float = _stage.shake_strength * left / _stage.shake_time
	return Vector2(randf_range(-s, s), randf_range(-s, s))


# --- Hit / crit effect on a guard, using Combat_VFX's sheets and settings ----------------

func _play_effect(kind: String, on: TextureRect) -> void:
	var sheet: Texture2D = _vfx.get(kind + "_sheet")
	if sheet == null:
		return
	var cols := maxi(int(_vfx.get(kind + "_columns")), 1)
	var rows := maxi(int(_vfx.get(kind + "_rows")), 1)
	var count := int(_vfx.get(kind + "_frame_count"))
	if count <= 0:
		count = cols * rows
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = atlas
	if _vfx.pixel_art:
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fx_layer.add_child(rect)
	var spread: Vector2 = _vfx.get(kind + "_random_spread")
	_effects.append({
		"kind": kind, "rect": rect, "atlas": atlas, "on": on, "time": 0.0,
		"cols": cols, "rows": rows, "count": count,
		"jitter": Vector2(randf_range(-spread.x, spread.x), randf_range(-spread.y, spread.y)),
	})


func _update_effects(delta: float) -> void:
	for fx in _effects.duplicate():
		fx.time += delta
		var length := maxf(float(_vfx.get(fx.kind + "_play_time")), 0.01)
		if fx.time >= length:
			fx.rect.queue_free()
			_effects.erase(fx)
			continue
		var sheet: Texture2D = fx.atlas.atlas
		var i := clampi(int(fx.time / length * fx.count), 0, fx.count - 1)
		var cell := Vector2(sheet.get_width() / float(fx.cols), sheet.get_height() / float(fx.rows))
		fx.atlas.region = Rect2(Vector2(i % fx.cols, i / fx.cols) * cell, cell)
		var target := Rect2(fx.on.position, fx.on.size)
		var h: float = target.size.y * float(_vfx.get(fx.kind + "_scale"))
		var w: float = h * cell.x / maxf(cell.y, 1.0)
		fx.rect.size = Vector2(w, h)
		var off: Vector2 = _vfx.get(fx.kind + "_offset")
		fx.rect.position = target.get_center() - fx.rect.size / 2.0 + off + fx.jitter
