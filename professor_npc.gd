extends Area2D
## A professor standing in a room. Click on them to talk, then the battle starts.
## Drop professor_npc.tscn into any room and pick who it is with professor_id.
## Their name, type (Chill/Strict/Terror/Dean), sprite and lines come from Faculty.
##
## Before the Dean fight the player is asked to confirm, because accepting it
## closes the cafeteria (no more buffs).

@export_enum("khent", "bobby", "gran", "karen", "filo", "pena", "godwynn", "dean") var professor_id: String = "khent"
## Leave empty to use the professor's sprite as the dialogue portrait.
@export_file("*.png") var portrait_path := ""

const DEAN_CHOICE := "dean_accept"
## Name color by type (Chill, Strict, Terror, Dean). The black outline is set in professor_npc.tscn.
const NAME_COLORS := [Color(0.55, 1.0, 0.55), Color(1.0, 0.75, 0.3), Color(1.0, 0.42, 0.42), Color(0.85, 0.6, 1.0)]

@onready var label: Label = $Label
@onready var sprite: CharacterSprite = $Sprite2D

var _info := {}
var _portrait := ""


func _ready() -> void:
	_info = Faculty.get_info(professor_id)
	# The Dean only shows up in the last arc.
	if GameState.arc < int(_info["from_arc"]):
		queue_free()
		return
	_portrait = portrait_path if portrait_path != "" else str(_info["sprite"])
	label.text = _info["name"]
	var type: int = _info["type"]
	if type >= 0 and type < NAME_COLORS.size():
		label.add_theme_color_override("font_color", NAME_COLORS[type])
	sprite.show_sheet(_info["sprite"])


# Called by the player (character_body_2d.gd) when they click on this area.
func interact() -> void:
	if Dialogue.is_active:
		return
	var type: int = _info["type"]
	var key := "rematch" if GameState.has_defeated(professor_id) else "intro"
	var lines: Array = []
	for text in _info[key]:
		lines.append(_say(text))
	if type == GameState.DEAN_OPPONENT:
		lines.append(Story.choice(DEAN_CHOICE, ["I'm ready.", "Not yet."], [
			[_say("Then let us begin.")],
			[_say("Come back when you are ready. But know this: once you accept, the cafeteria will not serve you anymore.")],
		]))
	await Dialogue.play(lines)
	if type == GameState.DEAN_OPPONENT and GameState.get_choice(DEAN_CHOICE) != 0:
		return
	GameState.set_meta("opponent_professor_id", professor_id)   # the battle uses this to pick the sprite
	GameState.start_battle(type, _info["name"], professor_id)


func _say(text: String) -> Dictionary:
	return {"speaker": _info["name"], "text": text, "portrait": _portrait}
