extends Area2D
## A professor standing in a room. Click on them to talk, then the battle starts.
## Drop professor_npc.tscn into any room and set these in the Inspector.
##
## The name and sprite come from the professor type (Professor.create()):
## Chill = Sir Khent, Strict = Fr. Filo, Terror = Ms. Peña, Dean = The Dean (no art yet).

## Leave empty to use the type's own name.
@export var professor_name := ""
@export_enum("Chill", "Strict", "Terror", "Dean") var opponent_type := 0
## Leave empty to use the professor's sprite as the dialogue portrait.
@export_file("*.png") var portrait_path := ""
@export var intro_lines: Array[String] = [
	"So you want to pass my class, {player}?",
	"Let's see what you've got.",
]

@onready var label: Label = $Label
@onready var sprite: CharacterSprite = $Sprite2D

var _name := ""
var _portrait := ""


func _ready() -> void:
	var professor := Professor.create(opponent_type)
	_name = professor_name if professor_name != "" else professor.display_name
	_portrait = portrait_path if portrait_path != "" else professor.get_sprite_path()
	label.text = _name
	sprite.show_sheet(professor.get_sprite_path())


# Called by the player (character_body_2d.gd) when they click on this area.
func interact() -> void:
	if Dialogue.is_active:
		return
	var lines: Array = []
	for text in intro_lines:
		lines.append({"speaker": _name, "text": text, "portrait": _portrait})
	await Dialogue.play(lines)
	GameState.start_battle(opponent_type, _name)
