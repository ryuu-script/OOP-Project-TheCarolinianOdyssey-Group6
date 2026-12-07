class_name DefeatQuest
extends Quest
## "Pass someone's class" quests: win a battle against a professor.
## target is a Faculty id ("khent", "filo"...) or "" for any professor.


func _init(p_description: String, p_target := "", p_count := 1) -> void:
	super(p_description, p_target, p_count)


func get_event() -> String:
	return "defeat"


## A professor beaten in an earlier arc already counts.
func sync() -> void:
	if target != "" and GameState.has_defeated(target):
		set_progress(count)
