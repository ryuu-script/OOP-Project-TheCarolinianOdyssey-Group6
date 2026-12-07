class_name Secretary
extends NPC
## The department secretary. You pick who you are trying to find (every professor
## is listed as "Name (Type)", e.g. "Sir Bobby (Chill)", plus your coordinator and the
## Dean) and she tells you which building they are in. Their rooms come from Faculty.
##
## Asking her where your coordinator is completes an Arc 1 requirement.

const CHOICE_ID := "secretary_ask"


func _init() -> void:
	super("Secretary")


func interact(_student: Student) -> Array:
	var options: Array = []
	var say: Array = []
	var branches: Array = []
	for id in Faculty.ids():
		options.append(Faculty.label(id))
		say.append("I'm looking for %s." % Faculty.name_of(id))
		branches.append([_line(_where(id))])
	options.append("My coordinator")
	say.append("I'm looking for my coordinator.")
	branches.append([_line("Your %s coordinator is in the department office, here in the Lawrence Bunzel Building." % GameState.course)])
	options.append("Never mind")
	say.append("Never mind.")
	branches.append([_line("Come back anytime, {player}.")])
	return [
		_line("Good morning, {player}! Who are you trying to find?"),
		Story.choice(CHOICE_ID, options, branches, say),
	]


## Only asking about your coordinator counts for the Arc 1 requirement.
func get_quest_key() -> String:
	if GameState.get_choice(CHOICE_ID) == Faculty.ids().size():
		return "secretary"
	return ""


func _where(id: String) -> String:
	var info := Faculty.get_info(id)
	if GameState.arc < int(info["from_arc"]):
		return "%s? Oh, %s doesn't take visitors. Focus on your classes for now." % [info["name"], info["name"]]
	return "%s should be in %s." % [info["name"], info["building"]]
