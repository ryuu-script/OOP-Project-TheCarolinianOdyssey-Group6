class_name Story
extends RefCounted
## Helpers for writing story scripts. Every helper returns one entry for Dialogue.play().
##
##   Story.say("Sam", "Hey! Did you just finish enrolling?")   # someone speaks
##   Story.me("Yes!")                                           # the player speaks
##   Story.narrate("The coordinator begins typing.")            # stage direction
##   Story.choice("arc1_promise", ["Option A", "Option B"], [
##       [ ...lines for branch A... ],
##       [ ...lines for branch B... ],
##   ])
##
## Choices: the player picks an option, says it out loud, then only that branch plays.
## After the branch, the dialogue continues with whatever comes after the choice
## (the "common dialogue" where all branches merge).
##
## Placeholders that work in any text: {player}, {player_name}, {course}, {chosen_course}.


static func say(speaker: String, text: String, portrait := "") -> Dictionary:
	return {"speaker": speaker, "text": text, "portrait": portrait}


## A line spoken (or thought, in parentheses) by the player.
static func me(text: String) -> Dictionary:
	return {"speaker": "{player}", "text": text, "portrait": ""}


## A stage direction, shown in italics with no speaker.
static func narrate(text: String) -> Dictionary:
	return {"narration": text}


## A choice. id is optional (use "" for none); when given, the answer is remembered in
## GameState.choices[id] so a later arc can react to it.
## branches[i] is the list of lines that plays when options[i] is picked.
## say (optional): what the player says for each option, if it should differ from the
## button text ("" = the player says nothing).
static func choice(id: String, options: Array, branches: Array, say: Array = []) -> Dictionary:
	return {"choice": options, "branches": branches, "id": id, "say": say}
