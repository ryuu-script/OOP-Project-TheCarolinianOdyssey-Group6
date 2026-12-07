@abstract
class_name NPC
extends RefCounted
## Abstract base for non-fighting characters.
##
## ABSTRACTION: callers only know "interact() gives me dialogue lines".
## POLYMORPHISM: the game only calls interact(). Each NPC answers it its own way.

var display_name: String
var portrait_path := ""  # shown by the dialogue box, set by the scene


func _init(p_name: String) -> void:
	display_name = p_name


## Returns dialogue lines for Dialogue.play(): [{"speaker", "text", "portrait"}, ...]
@abstract func interact(student: Student) -> Array


## True if the last interact() threw the player out of the building.
## Only the security guard overrides this.
func should_eject() -> bool:
	return false


## What to report to the quest list after a conversation ("" = nothing).
## For example the secretary reports "secretary", the cafeteria "cafeteria".
func get_quest_key() -> String:
	return ""


## For NPCs that appear only once per game: true when they are done for good
## and can leave. The coordinator stays until it has actually enrolled you.
func is_finished() -> bool:
	return true


## One line of dialogue spoken by this NPC.
func _line(text: String) -> Dictionary:
	return {"speaker": display_name, "text": text, "portrait": portrait_path}


## A single-line conversation.
func _say(text: String) -> Array:
	return [_line(text)]
