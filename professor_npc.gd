extends Area2D
## A professor standing in a room. Click on them to talk, then the battle starts.
## Drop professor_npc.tscn into any room and set these in the Inspector.

@export var professor_name := "Professor"
@export_enum("Chill", "Strict", "Terror", "Dean") var opponent_type := 0
@export_file("*.png") var portrait_path := ""
@export var intro_lines: Array[String] = [
	"So you want to pass my class, {player}?",
	"Let's see what you've got.",
]

@onready var label: Label = $Label


func _ready() -> void:
	label.text = professor_name


# Called by the player (character_body_2d.gd) when they click on this area.
func interact() -> void:
	if Dialogue.is_active:
		return
	var lines: Array = []
	for text in intro_lines:
		lines.append({"speaker": professor_name, "text": text, "portrait": portrait_path})
	await Dialogue.play(lines)
	GameState.start_battle(opponent_type)
