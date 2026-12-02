class_name CharacterSprite
extends Sprite2D
## Shows a character sprite sheet and loops its idle animation.
##
## The team's character sheets have their frames side by side, each 1024x1024
## (e.g. assets/characters/professor/png/prof_sir-khent_chill.png is 2 frames).
## Characters without art yet (the Dean, security guards) keep the placeholder
## texture that is already on the node.

## Shrinks a 1024px frame to the same on-screen size as the player.
const SHEET_SCALE := 0.125

var _fps := 3.0
var _time := 0.0


## Returns false (and changes nothing) if the path is empty or the file is missing.
func show_sheet(path: String, frame_count := 2, fps := 3.0) -> bool:
	if path == "" or not ResourceLoader.exists(path):
		return false
	texture = load(path)
	hframes = frame_count
	frame = 0
	scale = Vector2.ONE * SHEET_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # keeps the pixel art sharp
	modulate = Color.WHITE
	_fps = fps
	return true


func _process(delta: float) -> void:
	if hframes < 2:
		return
	_time += delta
	frame = int(_time * _fps) % hframes
