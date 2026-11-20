class_name ITCoordinator
extends Coordinator
## PLACEHOLDER dialogue: teammates replace the text in get_intro_lines().


func _init() -> void:
	super("IT Coordinator")


func get_course() -> String:
	return "IT"


func get_intro_lines() -> Array[String]:
	return [
		"Welcome to the IT department, {player}.",
		"Networks, systems, support: we keep the whole campus running.",
		"If something is broken, it is probably my team's problem.",
	]
