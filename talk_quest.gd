class_name TalkQuest
extends Quest
## "Talk to someone" quests. target is the NPC's quest key, e.g. "secretary",
## "cafeteria", "library_clearance", "coordinator" or "sam".


func _init(p_description: String, p_target := "", p_count := 1) -> void:
	super(p_description, p_target, p_count)


func get_event() -> String:
	return "talk"
