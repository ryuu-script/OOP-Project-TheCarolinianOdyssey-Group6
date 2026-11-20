class_name CSCoordinator
extends Coordinator
## PLACEHOLDER dialogue: teammates replace the text in get_intro_lines().


func _init() -> void:
	super("CS Coordinator")


func get_course() -> String:
	return "CS"


func get_intro_lines() -> Array[String]:
	return [
		"Ah, {player}. Computer Science is not about computers.",
		"It is about solving problems nobody has solved yet.",
		"Show me what you can do.",
	]
