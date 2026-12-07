@abstract
class_name Quest
extends RefCounted
## One task on the quest list. An arc ends when every quest on its list is done.
##
## The game reports events to GameState.quest_event(event, target), for example
## ("talk", "secretary") or ("defeat", "khent"). Every quest on the list hears it
## and decides for itself whether it counts.
##
## ABSTRACTION:   the quest list only uses notify(), is_done() and progress_text().
## INHERITANCE:   TalkQuest and DefeatQuest extend Quest.
## POLYMORPHISM:  each subclass answers get_event() differently (and DefeatQuest
##                also overrides sync()).
## ENCAPSULATION: progress is private; it is read and saved through methods.

var description: String
## Who or what the quest is about: an NPC's quest key, a professor id...
## "" means "anyone" (e.g. defeat any professor).
var target: String
var count: int

var _progress := 0


func _init(p_description: String, p_target := "", p_count := 1) -> void:
	description = p_description
	target = p_target
	count = p_count


## Which kind of event this quest listens to: "talk" or "defeat".
@abstract func get_event() -> String


## Hears an event. Returns true if it moved this quest forward.
func notify(event: String, p_target: String) -> bool:
	if is_done() or event != get_event():
		return false
	if target != "" and p_target != target:
		return false
	_progress += 1
	return true


func is_done() -> bool:
	return _progress >= count


## Text for the quest list, e.g. "Pass Sir Khent's class" or "Win 3 battles (1/3)".
func progress_text() -> String:
	if count <= 1:
		return description
	return "%s (%d/%d)" % [description, mini(_progress, count), count]


## Saved in the checkpoint so a Game Over keeps the progress made before it.
func get_progress() -> int:
	return _progress


func set_progress(value: int) -> void:
	_progress = value


## Called when the quest list is created, to count things already done earlier.
func sync() -> void:
	pass
