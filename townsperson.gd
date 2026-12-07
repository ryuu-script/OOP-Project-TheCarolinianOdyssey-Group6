class_name Townsperson
extends NPC
## An NPC that just talks: students, the library staff... Its lines are set on the
## npc_actor in the room (kind "Person"), so new characters need no new script.
## If it has a quest key, talking to it is reported to the quest list
## (e.g. the library staff signs your clearance: "library_clearance").

var lines: Array = []
var quest_key := ""


func _init(p_name: String, p_lines: Array, p_quest_key := "") -> void:
	super(p_name)
	lines = p_lines
	quest_key = p_quest_key


func interact(_student: Student) -> Array:
	var out: Array = []
	for text in lines:
		out.append(_line(text))
	if out.is_empty():
		out.append(_line("..."))
	return out


func get_quest_key() -> String:
	return quest_key
