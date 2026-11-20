@abstract
class_name Coordinator
extends NPC
## Abstract base for the three course coordinators (IT, CS, IS).
## Each coordinator has their own storyline, so subclasses supply the course
## and their own dialogue. Coordinators appear only once per game.
##
## INHERITANCE: Coordinator extends NPC, then ITCoordinator etc. extend Coordinator.
## POLYMORPHISM: the scene calls interact() and gets a different conversation per subclass.

func _init(p_name: String) -> void:
	super(p_name)


## "IT", "CS" or "IS".
@abstract func get_course() -> String


## What this coordinator says, line by line. {player} becomes the player's name.
@abstract func get_intro_lines() -> Array[String]


func interact(_student: Student) -> Array:
	var lines: Array = []
	for text in get_intro_lines():
		lines.append(_line(text))
	return lines
