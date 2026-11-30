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


## True if finishing this conversation ends the current story arc.
## Only the course coordinators override this (end of Arc 1).
func finishes_arc() -> bool:
	return false


## One line of dialogue spoken by this NPC.
func _line(text: String) -> Dictionary:
	return {"speaker": display_name, "text": text, "portrait": portrait_path}


## A single-line conversation.
func _say(text: String) -> Array:
	return [_line(text)]
