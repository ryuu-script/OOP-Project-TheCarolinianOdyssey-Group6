class_name StrictProfessor
extends Professor
## Strict type (Fr. Filo). Middle HP and stats. Alternates a normal question with a heavy surprise exam,
## so every second turn is the one to Block.


const SPRITE := "res://assets/characters/professor/png/prof_fr-filo_strict.png"


func _init(p_name: String = "Fr. Filo") -> void:
	super(p_name, 50, 5, 5)
	_pattern = [
		DamageMove.new("Question"),
		DamageMove.new("Surprise Exam", 1.8),
	]


func get_class_label() -> String:
	return "strict"


func get_sprite_path() -> String:
	return SPRITE
