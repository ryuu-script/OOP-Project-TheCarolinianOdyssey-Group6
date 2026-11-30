@abstract
class_name Coordinator
extends NPC
## Abstract base for the three course coordinators (IT, CS, IS).
## Each coordinator has their own Arc 1 enrollment storyline, so subclasses supply
## the course and their own script. After it, the shared Arc 1 conclusion (meeting Sam)
## plays and Arc 1 is complete. Coordinators appear only once per game.
##
## INHERITANCE:  Coordinator extends NPC, then ITCoordinator etc. extend Coordinator.
## ABSTRACTION:  get_enrollment_lines() is declared here, written in each subclass.
## POLYMORPHISM: the scene calls interact() and gets a different conversation per subclass.


func _init(p_name: String) -> void:
	super(p_name)


## "IT", "CS" or "IS".
@abstract func get_course() -> String


## This coordinator's enrollment conversation (Arc 1), built with the helpers below.
@abstract func get_enrollment_lines() -> Array


func interact(_student: Student) -> Array:
	var lines: Array = get_enrollment_lines().duplicate()
	lines.append_array(Arc1Conclusion.get_lines())
	return lines


## Talking to your coordinator is the end of Arc 1.
func finishes_arc() -> bool:
	return true


# --- Writing helpers for the subclasses -----------------------------------------

## The coordinator speaks.
func _c(text: String) -> Dictionary:
	return _line(text)


## The player speaks (or thinks, in parentheses).
func _me(text: String) -> Dictionary:
	return Story.me(text)


## Stage direction.
func _n(text: String) -> Dictionary:
	return Story.narrate(text)


func _choice(id: String, options: Array, branches: Array) -> Dictionary:
	return Story.choice(id, options, branches)
