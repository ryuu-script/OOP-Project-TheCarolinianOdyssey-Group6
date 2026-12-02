extends Node2D
## The campus map (node_2d.tscn).
## When you walk out of a building, you appear outside that building's door
## instead of at the default start position.
## Each door (an Area2D using area_2d.gd) has a "spawn_offset" metadata value:
## where the player stands relative to the door, e.g. Vector2(0, 36) = just below it.

@onready var player: CharacterBody2D = $CharacterBody2D


func _ready() -> void:
	var last := GameState.last_building
	if last == "":
		return
	for child in get_children():
		if child is Area2D and child.get("scene_name") == last:
			player.position = child.position + child.get_meta("spawn_offset", Vector2(0, 36))
			return
