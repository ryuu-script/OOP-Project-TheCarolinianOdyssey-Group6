extends Node
## Keeps a picture of the last frame before a scene change.

var image_tex: ImageTexture

func capture() -> void:
	var img := get_viewport().get_texture().get_image()
	image_tex = ImageTexture.create_from_image(img)
