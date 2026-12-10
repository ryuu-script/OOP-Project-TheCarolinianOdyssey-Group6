class_name CombatStage
extends Control
## Bottom layer of the battle scene: background + player sprite + enemy sprite.
## The enemy uses the same animated sprite sheet as the professor in the room (from Faculty).
## Moves itself to the bottom of the tree, so it can be added anywhere under the battle root.
 
@export_group("Timing (adjust here)")
@export var appear_delay := 2.1                 # seconds after the scene starts before the sprites + background show
@export var fade_time := 0.3                    # fade-in length (0 = pop in instantly)
 
@export_group("Background (small image, top right)")
@export var background_texture: Texture2D
@export var bg_width := 0.2                     # image width as % of screen width (SIZE). Height follows the image's ratio
@export var bg_margin := Vector2(24, 24)        # gap from the corner in px: x = from the right edge, y = from the top. Bigger = further in
@export var fill_screen_with_color := true      # solid color behind everything (shows right away)
@export var background_color := Color(0.12, 0.12, 0.18)
 
@export_group("Player sprite (adjust here)")
@export var player_texture: Texture2D
@export var player_frames: SpriteFrames          # the room player's Sprite Frames (wins over Player Texture)
@export var player_animation := "idle"          # which animation from it to play
@export var player_anim_speed := 0.6           # 1 = same speed as in the rooms, LOWER = slower (0.5 = half speed)
@export var player_pos := Vector2(0.25, 0.62)   # x, y as % of the screen. Point = bottom-center of the sprite
@export var player_height := 0.35               # sprite height as % of screen height (size)
@export var player_offset := Vector2.ZERO       # px nudge: x + right / - left, y + down / - up
@export var flip_player := false
 
@export_group("Enemy sprite (adjust here)")
@export var enemy_texture: Texture2D
@export var enemy_pos := Vector2(0.75, 0.62)
@export var enemy_height := 0.35
@export var enemy_offset := Vector2.ZERO
@export var flip_enemy := false
@export var enemy_textures: Array[Texture2D] = []   # index = opponent type: 0 Chill, 1 Strict, 2 Terror, 3 Dean
 
@export_group("Sprite sheets (adjust here)")
@export var use_professor_sheet := true         # on = enemy uses the professor's own sheet from Faculty
@export var sheet_frames := 2                   # frames side by side in the professors' sheets
@export var sheet_fps := 3.0                    # animation speed, same as in the rooms
@export var enemy_columns := 1                  # for a sheet you put in the Inspector yourself (1 = plain png)
@export var player_columns := 1                 # same, for the player picture
 
@export_group("Hit effect (adjust here)")
@export var hit_effect := true                  # off = no flash or shake when someone takes damage
@export var flash_color := Color(1.0, 0.25, 0.25) # tint while hit. Lower green/blue = redder
@export var flash_time := 0.25                  # seconds the red takes to fade back to normal
@export var shake_strength := 8.0               # px the sprite jumps around. 0 = no shake
@export var shake_time := 0.25                  # seconds the shake lasts
@export var hit_sound: AudioStream              # drag a .wav/.ogg/.mp3 here. Empty = no sound
@export var hit_volume_db := 0.0                # loudness: 0 = as recorded, -6 = quieter, +6 = louder
@export var hit_pitch_variation := 0.1          # small random pitch change so repeated hits don't sound identical (0 = off)
 
@export_group("Heal sound (adjust here)")
@export var heal_sound: AudioStream             # plays when the teacher's HP goes up. Empty = no sound
@export var heal_volume_db := 0.0               # loudness: 0 = as recorded, -6 = quieter, +6 = louder
 
@export_group("Rendering")
@export var pixel_art := false                  # on = crisp pixels, no smoothing
 
var _bg_color: ColorRect
var _items: Control          # holds everything that waits for appear_delay
var _bg_tex: TextureRect
var _player: TextureRect
var _enemy: TextureRect
var _player_frame := AtlasTexture.new()   # the frame of the sheet currently on screen
var _enemy_frame := AtlasTexture.new()
var _time := 0.0
var _shake := {}             # sprite -> seconds of shake left
var _flash_tweens := {}      # sprite -> its running flash, so a new hit restarts it
var _hit_audio: AudioStreamPlayer
var _heal_audio: AudioStreamPlayer
var _battle: Node            # the battle root (control.gd)
# the ids from professor_npc.gd's professor_id list
const PROFESSOR_IDS := ["khent", "bobby", "gran", "karen", "filo", "pena", "godwynn", "dean"]
 
 
func _ready() -> void:
	var t: int = GameState.opponent_type
	if t >= 0 and t < enemy_textures.size() and enemy_textures[t] != null:
		enemy_texture = enemy_textures[t]
	# runs after the battle script has set its picture, so the professor's sheet wins
	_use_professor_sheet.call_deferred()
	# runs after the battle script made the student and enemies, so we can listen to their HP
	_connect_hits.call_deferred()
	_hit_audio = AudioStreamPlayer.new()
	add_child(_hit_audio)
	_heal_audio = AudioStreamPlayer.new()   # its own player, so a heal never cuts off a hit sound
	add_child(_heal_audio)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
 
	_bg_color = ColorRect.new()
	_bg_color.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_color)
	_bg_color.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 
	_items = Control.new()
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_items)
	_items.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 
	_bg_tex = _make_rect()
	_items.add_child(_bg_tex)
	_enemy = _make_rect()
	_items.add_child(_enemy)
	_player = _make_rect()      # added last, so the player draws in front of the enemy
	_items.add_child(_player)
 
	# hidden until the delay is over
	_items.visible = false
	_items.modulate.a = 0.0
 
	# go to the very bottom of the tree (deferred, since the parent is still setting up)
	get_parent().move_child.call_deferred(self, 0)
 
	await get_tree().create_timer(appear_delay).timeout
	_items.visible = true
	if fade_time > 0.0:
		create_tween().tween_property(_items, "modulate:a", 1.0, fade_time)
	else:
		_items.modulate.a = 1.0
 
 
func _make_rect() -> TextureRect:
	var r := TextureRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	return r
 
 
func _process(delta: float) -> void:
	_time += delta
	for r in _shake.keys():
		_shake[r] = maxf(_shake[r] - delta, 0.0)
	_layout()
 
 
func _layout() -> void:
	var vp := get_viewport_rect().size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel_art else CanvasItem.TEXTURE_FILTER_PARENT_NODE
 
	_bg_color.visible = fill_screen_with_color
	_bg_color.color = background_color
 
	# small background image, top right corner
	_bg_tex.texture = background_texture
	_bg_tex.visible = background_texture != null
	if background_texture:
		var w := vp.x * bg_width
		var h := w * background_texture.get_height() / maxf(background_texture.get_width(), 1.0)
		_bg_tex.size = Vector2(w, h)
		_bg_tex.position = Vector2(vp.x - w - bg_margin.x, bg_margin.y)
 
	_place(_player, _player_tex(), player_pos, player_height, player_offset + _shake_offset(_player), flip_player, vp)
	_place(_enemy, _frame(_enemy_frame, enemy_texture, enemy_columns), enemy_pos, enemy_height, enemy_offset + _shake_offset(_enemy), flip_enemy, vp)
 
 
func _place(rect: TextureRect, tex: Texture2D, pos: Vector2, height: float,
		offset: Vector2, flip: bool, vp: Vector2) -> void:
	rect.texture = tex
	rect.visible = tex != null
	if tex == null:
		return
	var h := vp.y * height
	var w := h * tex.get_width() / maxf(tex.get_height(), 1.0)   # keeps the sprite's aspect ratio
	rect.size = Vector2(w, h)
	rect.position = Vector2(vp.x * pos.x - w / 2.0, vp.y * pos.y - h) + offset
	rect.flip_h = flip
	rect.queue_redraw()   # the frame changes even when the texture object stays the same
 
 
func set_player_texture(tex: Texture2D) -> void:
	player_texture = tex
 
func set_enemy_texture(tex: Texture2D) -> void:
	enemy_texture = tex
 
 
# Finds the professor we're fighting (by name) and shows their sheet from Faculty.
# If nothing matches, or the sheet file is missing, the Inspector pictures stay.
func _use_professor_sheet() -> void:
	if not use_professor_sheet:
		return
	var scene := get_tree().current_scene
	var test = scene.get("test_opponent") if scene else null
	if test != null and test > 0:
		return   # testing from the dropdown: no professor picked, keep the Inspector picture
	for id in PROFESSOR_IDS:
		var info: Dictionary = Faculty.get_info(id)
		if str(info.get("name", "")) != GameState.opponent_name:
			continue
		var path := str(info.get("sprite", ""))
		if path != "" and ResourceLoader.exists(path):
			enemy_texture = load(path)
			enemy_columns = sheet_frames
		else:
			push_warning("CombatStage: no sprite sheet for '%s', using the Inspector picture" % id)
		return
	push_warning("CombatStage: no professor named '%s' in Faculty, using the Inspector picture" % GameState.opponent_name)
 
 
# Cuts the current animation frame out of a sheet whose frames sit side by side.
# A plain png (1 column) is returned as it is.
func _frame(frame: AtlasTexture, sheet: Texture2D, columns: int) -> Texture2D:
	if sheet == null or columns <= 1:
		return sheet
	var w := float(sheet.get_width()) / columns
	var f := int(_time * sheet_fps) % columns
	frame.atlas = sheet
	frame.region = Rect2(f * w, 0.0, w, sheet.get_height())
	return frame
 
 
# The player's picture: the room version's animation if Player Frames is set,
# otherwise Player Texture (cut into frames when Player Columns > 1).
func _player_tex() -> Texture2D:
	if player_frames and player_frames.has_animation(player_animation):
		var count := player_frames.get_frame_count(player_animation)
		if count > 0:
			var speed := player_frames.get_animation_speed(player_animation) * player_anim_speed
			var i := int(_time * speed) % count
			return player_frames.get_frame_texture(player_animation, i)
	return _frame(_player_frame, player_texture, player_columns)
 
 
# --- Hit effect: red flash + shake on whoever loses HP ---------------------------
 
# Call these yourself if you ever want the effect without HP changing.
func hit_player() -> void:
	_hit(_player)
 
func hit_enemy() -> void:
	_hit(_enemy)
 
 
func _hit(rect: TextureRect) -> void:
	if not hit_effect or rect == null:
		return
	_shake[rect] = shake_time
	if _flash_tweens.has(rect) and _flash_tweens[rect].is_valid():
		_flash_tweens[rect].kill()
	rect.modulate = flash_color
	var tw := create_tween()
	tw.tween_property(rect, "modulate", Color.WHITE, maxf(flash_time, 0.01))
	_flash_tweens[rect] = tw
	if hit_sound and _hit_audio:
		_hit_audio.stream = hit_sound
		_hit_audio.volume_db = hit_volume_db
		_hit_audio.pitch_scale = 1.0 + randf_range(-hit_pitch_variation, hit_pitch_variation)
		_hit_audio.play()
 
 
# Random jitter that gets smaller as the shake runs out.
func _shake_offset(rect: TextureRect) -> Vector2:
	var left: float = _shake.get(rect, 0.0)
	if left <= 0.0 or shake_time <= 0.0:
		return Vector2.ZERO
	var s := shake_strength * left / shake_time
	return Vector2(randf_range(-s, s), randf_range(-s, s))
 
 
# Finds the battle script (the node that has `student` and `enemies`) above us
# and listens to their HP. Only the main enemy (the one drawn here) is watched.
func _connect_hits() -> void:
	var battle: Node = get_parent()
	while battle != null and battle.get("student") == null:
		battle = battle.get_parent()
	if battle == null:
		push_warning("CombatStage: no battle script with 'student' found, hit effect is off")
		return
	_battle = battle
	_watch_hp(battle.get("student"), _player, true)   # true: Rest plays the heal sound
	var list = battle.get("enemies")
	if list is Array and not list.is_empty():
		_watch_hp(list[0], _enemy, true)
 
 
func _watch_hp(fighter, rect: TextureRect, heal_sound_on := false) -> void:
	if fighter == null or not fighter.has_signal("hp_changed"):
		return
	var last := [int(fighter.hp)]   # array so the lambda below can change it
	var on_hp := func(current: int, _maximum: int) -> void:
		if current < last[0]:
			_hit(rect)
		elif current > last[0] and heal_sound_on and not _battle_over():
			_play_heal()
		last[0] = current
	fighter.hp_changed.connect(on_hp)
 
 
# Winning refills the student's HP; that shouldn't sound like a heal.
func _battle_over() -> bool:
	return _battle != null and _battle.get("_battle_over") == true


func _play_heal() -> void:
	if heal_sound == null or _heal_audio == null:
		return
	_heal_audio.stream = heal_sound
	_heal_audio.volume_db = heal_volume_db
	_heal_audio.play()
 
