class_name SamNPC
extends NPC
## Sam, the friend from enrollment day. Says something different every arc
## (the lines are in StoryArcs.sam_lines()). Talking to Sam is an Arc 2 quest.


func _init() -> void:
	super(Arc1Conclusion.SAM)


func interact(_student: Student) -> Array:
	var out: Array = []
	for text in StoryArcs.sam_lines(GameState.arc):
		out.append(_line(text))
	return out


func get_quest_key() -> String:
	return "sam"
