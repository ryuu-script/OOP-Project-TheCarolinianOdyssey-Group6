class_name Faculty
extends RefCounted
## Every professor in the game in one place: name, type, sprite, building and lines.
## The professors in the rooms (professor_npc.gd), the secretary and the quests all
## read from here, so a name or a room only has to be changed once.
##
## type: 0 Chill, 1 Strict, 2 Terror, 3 Dean (the same numbers as Professor.create()).
## from_arc: the professor only appears from this arc on (the Dean waits for the last arc).
## intro: what they say before the first battle. rematch: before every battle after a win.

const TYPE_NAMES := ["Chill", "Strict", "Terror", "Dean"]

## The order here is the order the secretary lists them in.
const IDS := ["khent", "bobby", "gran", "karen", "filo", "pena", "godwynn", "dean"]

const ROSTER := {
	"khent": {
		"name": "Sir Khent", "type": 0, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_sir-khent_chill.png",
		"building": "the Philip Van Engelen Building",
		"intro": ["Ah, {player}! Pull up a chair. Today's lesson is an easy one.", "Well... mostly easy. Let's see what you remember."],
		"rematch": ["Back for more practice, {player}? I like that attitude."],
	},
	"bobby": {
		"name": "Sir Bobby", "type": 0, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_sir-bobby_chill.png",
		"building": "the Lawrence Bunzel Building",
		"intro": ["Good morning, {player}! Did you bring your laptop?", "No pressure. This is just a quick hands-on exercise."],
		"rematch": ["You already passed, but practice never hurts. Let's go!"],
	},
	"gran": {
		"name": "Sir Gran", "type": 0, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_sir-gran_chill.png",
		"building": "the Joseph Baumgartner Learning Resource Center",
		"intro": ["Shh. This is the library, {player}.", "But since you're here... how about a quick review quiz?"],
		"rematch": ["Another round? Keep your voice down this time."],
	},
	"karen": {
		"name": "Miss Karen", "type": 0, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_miss-karen_chill.png",
		"building": "the SMED Building",
		"intro": ["Hi, {player}! Ready for our activity today?", "Relax, I'll go easy on you. Probably."],
		"rematch": ["Oh, you want to try again? Sure!"],
	},
	"filo": {
		"name": "Fr. Filo", "type": 1, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_fr-filo_strict.png",
		"building": "the Robert Hoeppener Building",
		"intro": ["You are three minutes late, {player}.", "Take out one whole sheet of paper. Surprise exam."],
		"rematch": ["Again? Very well. No cheat sheets this time."],
	},
	"pena": {
		"name": "Ma'am Peña", "type": 2, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_ms-pena_terror.png",
		"building": "the School of Architecture, Fine Arts and Design",
		"intro": ["...", "You think you can pass my class just by showing up, {player}?", "Prove it."],
		"rematch": ["You passed once. Don't let it go to your head."],
	},
	"godwynn": {
		"name": "Sir Godwynn", "type": 2, "from_arc": 1,
		"sprite": "res://assets/characters/professor/png/prof_sir-godwynn_terror.png",
		"building": "the Michael Richartz Center",
		"intro": ["{player}. Sit. Down.", "Phones on the table, bags at the back. The exam starts now."],
		"rematch": ["Still not satisfied with your grade? Fine."],
	},
	"dean": {
		"name": "The Dean", "type": 3, "from_arc": 4,
		"sprite": "res://assets/characters/professor/png/prof_dean.png",
		"building": "the Robert Hoeppener Building",
		"intro": ["So you are the student everyone has been talking about, {player}.", "A diploma is not given. It is earned.", "Show me everything you have learned."],
		"rematch": ["Show me everything you have learned."],
	},
}


static func ids() -> Array:
	return IDS


static func has(id: String) -> bool:
	return ROSTER.has(id)


## Everything about one professor (see ROSTER). Unknown ids fall back to Sir Khent.
static func get_info(id: String) -> Dictionary:
	return ROSTER.get(id, ROSTER["khent"])


static func name_of(id: String) -> String:
	return get_info(id)["name"]


## How the secretary lists them, e.g. "Sir Bobby (Chill)". The Dean is just "The Dean".
static func label(id: String) -> String:
	var info := get_info(id)
	var type: int = info["type"]
	if type == 3:
		return info["name"]
	return "%s (%s)" % [info["name"], TYPE_NAMES[type]]
