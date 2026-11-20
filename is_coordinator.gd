class_name ISCoordinator
extends Coordinator
## PLACEHOLDER dialogue: teammates replace the text in get_intro_lines().


func _init() -> void:
	super("IS Coordinator")


func get_course() -> String:
	return "IS"


func get_intro_lines() -> Array[String]:
	return [
		"Hello {player}! Information Systems connects people and technology.",
		"Every good business runs on good information.",
		"Let me tell you about the road ahead.",
	]
