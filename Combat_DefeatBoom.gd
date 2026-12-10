extends Control
## Plays an explosion over the player sprite when you lose a battle.
## Put this on a Control node between Timer and Combat_Symbol in the battle tree,
## so it draws over the player (Combat_Stage) but under the selector wheel.
## It does not need any change in control.gd.
##
## Godot can't play .gif files, so give it the boom as a sprite sheet:
## one PNG with the frames side by side (see Columns / Rows below).
 
@export var boom_sheet: Texture2D  # the boom sprite sheet PNG
@export var columns := 8  # frames across in the sheet
@export var rows := 1  # frames down in the sheet
@export var frame_count := 0  # how many frames are used. 0 = columns x rows
@export var play_time := 1.2  # seconds the whole boom takes
@export var size_scale := 1.0  # 1 = as tall as the player sprite. 1.5 = half as big again
@export var offset := Vector2.ZERO  # px nudge: x + right / - left, y + down / - up
@export var pixel_art := false  # on = crisp pixels, no smoothing
@export var dead_texture: Texture2D  # drag ded.png here: the player picture after the boom starts
@export var dead_swap_time := 0.0  # seconds into the boom before the player turns into ded.png
 
var _battle: Node
var _rect: TextureRect
var _atlas := AtlasTexture.new()
var _frames := 1
var _time := -1.0  # < 0 = not playing
var _swapped := false
 
 
func _ready() -> void:
	_battle = get_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # never blocks clicks
	set_anchors_preset(Control.PRESET_FULL_RECT)
 
	_rect = TextureRect.new()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _atlas
	_rect.visible = false
	if pixel_art:
		_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_rect)
 
	if boom_sheet:
		_atlas.atlas = boom_sheet
		_frames = frame_count if frame_count > 0 else columns * rows
		_set_frame(0)
 
 
func _process(delta: float) -> void:
	if _time < 0.0:
		_check_for_loss()
		return
 
	_time += delta
	if not _swapped and _time >= dead_swap_time:
		_swap_player_picture()
	if _time >= play_time:
		_rect.visible = false
		set_process(false)  # done for this battle
		return
	_set_frame(int(_time / play_time * _frames))
 
 
# Tells Combat_Stage to show ded.png instead of the player's animation.
func _swap_player_picture() -> void:
	_swapped = true
	var stage := _battle.get_node_or_null("Combat_Stage")
	if stage == null or dead_texture == null:
		return
	stage.set("player_frames", null)  # the animation would win over a plain picture
	stage.set("player_columns", 1)  # ded.png is one picture, not a sheet
	stage.set("player_texture", dead_texture)
 
 
# control.gd sets _battle_over when the fight ends. A loss = the student is defeated.
func _check_for_loss() -> void:
	if boom_sheet == null or _battle == null or not _battle.get("_battle_over"):
		return
	var student = _battle.get("student")
	if student == null or not student.is_defeated():
		set_process(false)  # the battle was won: no boom
		return
	_place_over_player()
	_rect.visible = true
	_time = 0.0
	if dead_swap_time <= 0.0:
		_swap_player_picture()
 
 
# Centers the boom on the player sprite that Combat_Stage draws.
func _place_over_player() -> void:
	var player_rect := Rect2(get_viewport_rect().size * Vector2(0.25, 0.45), Vector2(200, 200))
	var stage := _battle.get_node_or_null("Combat_Stage")
	if stage and stage.get("_player"):
		player_rect = stage.get("_player").get_global_rect()
	var h := player_rect.size.y * size_scale
	var w: float = h * (_atlas.region.size.x / maxf(_atlas.region.size.y, 1.0))
	_rect.size = Vector2(w, h)
	_rect.global_position = player_rect.get_center() - _rect.size / 2 + offset
 
 
func _set_frame(i: int) -> void:
	i = clampi(i, 0, _frames - 1)
	var cell := Vector2(boom_sheet.get_width() / float(columns), boom_sheet.get_height() / float(rows))
	_atlas.region = Rect2(Vector2(i % columns, floori(i / float(columns))) * cell, cell)
 
