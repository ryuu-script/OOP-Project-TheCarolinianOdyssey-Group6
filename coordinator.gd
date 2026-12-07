@abstract
class_name Coordinator
extends NPC
## Abstract base for the three course coordinators (IT, CS, IS).
## Each coordinator has their own Arc 1 enrollment storyline, so subclasses supply
## the course and their own script. Enrolling is the last Arc 1 requirement; after it,
## the shared Arc 1 conclusion (meeting Sam) plays. Coordinators appear only once per game.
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


var _enrolled := false


## Enrollment is the last requirement of Arc 1: until the others are done, the
## coordinator only tells you what is still missing.
func interact(_student: Student) -> Array:
	var missing := GameState.missing_requirements("coordinator")
	if not missing.is_empty():
		var lines: Array = [_c("Hello! Before I can enroll you, you still need to finish your requirements:")]
		for text in missing:
			lines.append(_c("- %s." % text))
		lines.append(_c("Come back when you're done. Next, please!"))
		return lines
	_enrolled = true
	return get_enrollment_lines().duplicate()


## Reported to the quest list once you are enrolled. The rest of Arc 1 (meeting
## Sam) plays as the arc's conclusion, see StoryArcs.
func get_quest_key() -> String:
	return "coordinator" if _enrolled else ""


## The coordinator only leaves for good after enrolling you.
func is_finished() -> bool:
	return _enrolled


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
