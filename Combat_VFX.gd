class_name CombatVFX
extends Control
## Plays a sprite-sheet effect on top of the player or enemy sprite for:
##   Hit    - whoever loses HP (player or enemy)
##   Heal   - whoever gains HP (player or enemy)
##   Defend - on the player when Guard goes up
##   Crit   - optional: replaces Hit when the battle text contains a Crit Word
##
## Put it on a Control node, child of the battle root, BELOW Timer (and below
## Combat_DefeatBoom if you have it) and ABOVE Combat_Symbol. That way the effects
## draw over the sprites but under the wheel and menus. No other script needs changes.
##
## Godot can't play .gif files: give each effect as a sprite sheet PNG
## (frames in a grid, read left to right, top to bottom). Empty sheet = that effect is off.

@export_group("Hit (someone loses HP)")
@export var hit_sheet: Texture2D
@export var hit_columns := 4                  # frames across in the sheet
@export var hit_rows := 1                     # frames down in the sheet
@export var hit_frame_count := 0              # frames actually used. 0 = columns x rows
@export var hit_play_time := 0.4              # seconds the whole effect takes
@export var hit_scale := 1.0                  # 1 = as tall as the sprite it plays on
@export var hit_offset := Vector2.ZERO        # px nudge: x + right / - left, y + down / - up
## Random shift each hit, in px (x = left/right, y = up/down). 0, 0 = always the same spot
@export var hit_random_spread := Vector2(30, 20)
@export var hit_on_player := true             # play when the player gets hit
@export var hit_on_enemy := true              # play when the enemy gets hit

@export_group("Heal (someone gains HP)")
@export var heal_sheet: Texture2D
@export var heal_columns := 4
@export var heal_rows := 1
@export var heal_frame_count := 0
@export var heal_play_time := 0.8
@export var heal_scale := 1.0
@export var heal_offset := Vector2.ZERO
@export var heal_on_player := true
@export var heal_on_enemy := true

@export_group("Defend (player's Guard goes up)")
@export var defend_sheet: Texture2D
@export var defend_columns := 4
@export var defend_rows := 1
@export var defend_frame_count := 0
@export var defend_play_time := 0.6
@export var defend_scale := 1.0
@export var defend_offset := Vector2.ZERO

@export_group("Crit (plays instead of Hit)")
@export var crit_sheet: Texture2D             # empty = crits just use the Hit effect
@export var crit_columns := 4
@export var crit_rows := 1
@export var crit_frame_count := 0
@export var crit_play_time := 0.6
@export var crit_scale := 0.8
@export var crit_offset := Vector2.ZERO
@export var crit_random_spread := Vector2(20, 15)
## A hit counts as a crit when the battle text (the Label) contains one of these.
@export var crit_words: PackedStringArray = ["extra heavy"]
## A hit also counts as a crit when it deals MORE than this much damage. 0 = off
@export var crit_damage_threshold := 15
@export var crit_sound: AudioStream           # drag a .wav/.ogg/.mp3 here. Empty = no crit sound
@export var crit_volume_db := 0.0             # loudness: 0 = as recorded, -6 = quieter, +6 = louder
@export var crit_pitch_variation := 0.05      # small random pitch change (0 = off)
## On = the normal hit sound from Combat_Stage is cut off when a crit plays
@export var crit_replaces_hit_sound := true

@export_group("Other")
@export var pixel_art := false                # on = crisp pixels, no smoothing
## Test keys while the battle runs: 1 hit enemy, 2 hit player, 3 heal player,
## 4 heal enemy, 5 defend, 6 crit on player. Turn off when done.
@export var test_keys := false

var _battle: Node
var _stage: Node
var _student
var _last_guard   # the guard effect we last saw, to spot a new Defend
var _playing: Array[Dictionary] = []   # effects on screen right now


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # never blocks clicks
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle = get_parent()
	_stage = _battle.get_node_or_null("Combat_Stage")
	if _stage == null:
		push_warning("CombatVFX: no Combat_Stage found next to me, effects will be off")
	# wait for the battle root, so the student and enemies exist
	await _battle.ready
	_student = _battle.get("student")
	_watch_hp(_student, true)
	var list = _battle.get("enemies")
	if list is Array and not list.is_empty():
		_watch_hp(list[0], false)   # the main enemy (the one Combat_Stage draws)
	if _student and _student.has_signal("effects_changed"):
		_student.effects_changed.connect(_check_guard)
		_last_guard = _find_guard()


# --- Spotting the events --------------------------------------------------------

func _watch_hp(fighter, on_player: bool) -> void:
	if fighter == null or not fighter.has_signal("hp_changed"):
		return
	var last := [int(fighter.hp)]   # array so the lambda below can change it
	var on_hp := func(current: int, _maximum: int) -> void:
		if current < last[0]:
			_on_hit.call_deferred(on_player, last[0] - current)   # deferred: the battle text is set right after
		elif current > last[0]:
			# winning refills the student's HP; no heal effect for that
			if (heal_on_player if on_player else heal_on_enemy) and _battle.get("_battle_over") != true:
				play("heal", on_player)
		last[0] = current
	fighter.hp_changed.connect(on_hp)


func _on_hit(on_player: bool, damage: int) -> void:
	var big_hit := crit_damage_threshold > 0 and damage > crit_damage_threshold
	if crit_sheet and (big_hit or _is_crit()):
		play("crit", on_player)
		_play_crit_sound()
	elif (hit_on_player if on_player else hit_on_enemy):
		play("hit", on_player)


# A fresh player each time, so quick crits overlap instead of cutting each other off.
func _play_crit_sound() -> void:
	if crit_sound == null:
		return
	if crit_replaces_hit_sound and _stage:
		var hit_audio = _stage.get("_hit_audio")   # Combat_Stage played it a moment ago
		if hit_audio is AudioStreamPlayer:
			hit_audio.stop()
	var player := AudioStreamPlayer.new()
	player.stream = crit_sound
	player.volume_db = crit_volume_db
	player.pitch_scale = 1.0 + randf_range(-crit_pitch_variation, crit_pitch_variation)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _is_crit() -> bool:
	var label = _battle.get("label")
	if label == null:
		return false
	var text := str(label.text).to_lower()
	for w in crit_words:
		if w.strip_edges() != "" and text.contains(w.to_lower()):
			return true
	return false


func _find_guard():
	for effect in _student.get_effects():
		if effect.kind == StatusEffect.Kind.GUARD:
			return effect
	return null


# A different guard effect than before = Defend was just used.
func _check_guard() -> void:
	var guard = _find_guard()
	if guard != null and guard != _last_guard:
		play("defend", true)
	_last_guard = guard


# --- Playing an effect ----------------------------------------------------------

## Plays an effect by name ("hit", "heal", "defend", "crit") on the player or enemy.
## You can call this from other scripts too.
func play(kind: String, on_player: bool) -> void:
	var sheet: Texture2D = get(kind + "_sheet")
	if sheet == null or _stage == null:
		return
	var columns := maxi(int(get(kind + "_columns")), 1)
	var rows := maxi(int(get(kind + "_rows")), 1)
	var count := int(get(kind + "_frame_count"))
	if count <= 0:
		count = columns * rows
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture = atlas
	if pixel_art:
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rect)
	# pick a random spot once, so the effect stays put while it plays
	var jitter := Vector2.ZERO
	var spread = get(kind + "_random_spread")   # only Hit and Crit have one
	if spread is Vector2:
		jitter = Vector2(randf_range(-spread.x, spread.x), randf_range(-spread.y, spread.y))
	var fx := {
		"jitter": jitter,
		"rect": rect, "atlas": atlas, "kind": kind, "on_player": on_player,
		"columns": columns, "rows": rows, "count": count, "time": 0.0,
	}
	_playing.append(fx)
	_show_frame(fx)


func _process(delta: float) -> void:
	for fx in _playing.duplicate():
		fx.time += delta
		var length := maxf(float(get(fx.kind + "_play_time")), 0.01)
		if fx.time >= length:
			fx.rect.queue_free()
			_playing.erase(fx)
		else:
			_show_frame(fx)


# Cuts the current frame out of the sheet and centers it on the sprite.
func _show_frame(fx: Dictionary) -> void:
	var sheet: Texture2D = fx.atlas.atlas
	var length := maxf(float(get(fx.kind + "_play_time")), 0.01)
	var i := clampi(int(fx.time / length * fx.count), 0, fx.count - 1)
	var cell := Vector2(sheet.get_width() / float(fx.columns), sheet.get_height() / float(fx.rows))
	fx.atlas.region = Rect2(Vector2(i % fx.columns, i / fx.columns) * cell, cell)

	var sprite = _stage.get("_player" if fx.on_player else "_enemy")
	var target := Rect2(get_viewport_rect().size * Vector2(0.5, 0.5), Vector2(200, 200))
	if sprite is Control:
		target = sprite.get_global_rect()
	var h: float = target.size.y * float(get(fx.kind + "_scale"))
	var w: float = h * cell.x / maxf(cell.y, 1.0)
	fx.rect.size = Vector2(w, h)
	var offset: Vector2 = get(fx.kind + "_offset")
	fx.rect.global_position = target.get_center() - fx.rect.size / 2.0 + offset + fx.jitter


func _unhandled_input(event: InputEvent) -> void:
	if not test_keys or not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_1: play("hit", false)
		KEY_2: play("hit", true)
		KEY_3: play("heal", true)
		KEY_4: play("heal", false)
		KEY_5: play("defend", true)
		KEY_6:
			play("crit", true)
			_play_crit_sound()
