class_name CombatFreeze
extends CanvasLayer
## Shows the last frame from before combat until the intro animation takes over.

@export var transition_node: CanvasLayer       # optional, found automatically if empty

@export_group("Timing (adjust here)")
@export var hold_time := 1.0     # seconds the old frame stays up. SET THIS TO WHEN THE ANIMATION STARTS COVERING THE SCREEN
@export var fade_time := 0.15    # fade-out at the end (0 = instant)
@export var fallback_layer := 5  # draw layer if no transition is found

var _rect: TextureRect


func _ready() -> void:
	layer = fallback_layer
	var freezer := get_node_or_null("/root/ScreenFreeze")
	if freezer == null or freezer.image_tex == null:
		queue_free()   # nothing captured (e.g. running the battle scene alone with F6)
		return

	_rect = TextureRect.new()
	_rect.texture = freezer.image_tex
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	freezer.image_tex = null   # so an old picture never shows up next time

	# sit just below the transition, so its animation draws over the old frame
	var t := transition_node
	if t == null:
		for n in get_parent().get_children():
			if n is CanvasLayer and n != self and not n is CombatSymbolWipe:
				t = n
				break
	if t:
		layer = t.layer
		_order_below.call_deferred(t)

	await get_tree().create_timer(hold_time).timeout
	if fade_time > 0.0:
		var tw := create_tween()
		tw.tween_property(_rect, "modulate:a", 0.0, fade_time)
		await tw.finished
	queue_free()


func _order_below(t: Node) -> void:
	if get_index() > t.get_index():
		get_parent().move_child(self, t.get_index())
