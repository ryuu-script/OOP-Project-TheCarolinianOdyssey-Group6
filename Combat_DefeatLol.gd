extends Control
## Fades a picture (lol.png) in above the enemy when you lose a battle,
## holds it, then fades it out. Runs at the same time as the boom (Combat_DefeatBoom).
## Put this on a Control node below Combat_Text and above Combat_Transition,
## so it draws over the enemy sprite. It does not need any change in control.gd.
##
## Timing: control.gd waits 2 seconds after a loss before the end transition
## covers the screen. Start Delay + Fade In + Hold + Fade Out should stay under
## about 2 seconds if you want to see the whole thing before it gets covered.
 
@export var lol_texture: Texture2D  # drag lol.png here
 
@export_group("Timing (seconds)")
@export var start_delay := 0.0  # wait this long after you lose before it starts
@export var fade_in_time := 0.3  # how long it takes to appear
@export var hold_time := 1.2  # how long it stays fully visible
@export var fade_out_time := 0.4  # how long it takes to disappear. 0 = it stays until the screen is covered
 
@export_group("Look")
@export var size_scale := 0.5  # 1 = as tall as the enemy sprite. 0.5 = half that
@export var on_top_of_enemy := false  # off = sits above the enemy's head. on = centered on the enemy
@export var offset := Vector2.ZERO  # px nudge: x + right / - left, y + down / - up
@export var float_up := 20.0  # px it drifts upward while showing. 0 = stays still
@export var pixel_art := false  # on = crisp pixels, no smoothing
 
var _battle: Node
var _rect: TextureRect
var _time := -1.0  # < 0 = not playing
 
 
func _ready() -> void:
	_battle = get_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # never blocks clicks
	set_anchors_preset(Control.PRESET_FULL_RECT)
 
	_rect = TextureRect.new()
	_rect.texture = lol_texture
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.visible = false
	_rect.modulate.a = 0.0
	if pixel_art:
		_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_rect)
 
 
func _process(delta: float) -> void:
	if _time < 0.0:
		_check_for_loss()
		return
 
	_time += delta
	var t := _time - start_delay
	if t < 0.0:
		return  # still waiting for Start Delay
	_rect.visible = true
 
	var fade_out_start := fade_in_time + hold_time
	if fade_out_time > 0.0 and t >= fade_out_start + fade_out_time:
		_rect.visible = false
		set_process(false)  # done for this battle
		return
 
	# alpha: fade in, hold, fade out
	var a := 1.0
	if t < fade_in_time:
		a = t / fade_in_time
	elif fade_out_time > 0.0 and t > fade_out_start:
		a = 1.0 - (t - fade_out_start) / fade_out_time
	_rect.modulate.a = clampf(a, 0.0, 1.0)
 
	# slow drift upward over the whole time it shows
	var total := fade_out_start + fade_out_time
	var drift := float_up * clampf(t / maxf(total, 0.01), 0.0, 1.0)
	_place_over_enemy(drift)
 
 
# control.gd sets _battle_over when the fight ends. A loss = the student is defeated.
func _check_for_loss() -> void:
	if lol_texture == null or _battle == null or not _battle.get("_battle_over"):
		return
	var student = _battle.get("student")
	if student == null or not student.is_defeated():
		set_process(false)  # the battle was won: no lol
		return
	_time = 0.0
 
 
# Puts the picture above (or on) the enemy sprite that Combat_Stage draws.
# Runs every frame, so it follows the enemy if it moves or shakes.
func _place_over_enemy(drift: float) -> void:
	var enemy_rect := Rect2(get_viewport_rect().size * Vector2(0.65, 0.3), Vector2(200, 200))
	var stage := _battle.get_node_or_null("Combat_Stage")
	if stage and stage.get("_enemy"):
		enemy_rect = stage.get("_enemy").get_global_rect()
	var h := enemy_rect.size.y * size_scale
	var w := h * lol_texture.get_width() / maxf(lol_texture.get_height(), 1.0)
	_rect.size = Vector2(w, h)
	var spot := enemy_rect.get_center()
	if not on_top_of_enemy:
		spot.y = enemy_rect.position.y - h / 2.0  # bottom of the picture touches the top of the enemy
	_rect.global_position = spot - _rect.size / 2.0 + offset - Vector2(0, drift)
 
