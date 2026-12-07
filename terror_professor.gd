class_name TerrorProfessor
extends Professor
## Terror type (Ma'am Peña, Sir Godwynn). Highest HP and stats of the regular professors. The Dean extends this class.
## Pattern: a normal hit, then a wind-up turn, then a huge final exam.

const BASE_HP := 80
const BASE_STRENGTH := 8
const BASE_INTELLIGENCE := 8
const SPRITE := "res://assets/characters/professor/png/prof_ms-pena_terror.png"


# The two scale arguments let Dean reuse these numbers (2x HP, 1.2x stats).
func _init(p_name: String = "Ma'am Peña", hp_scale: float = 1.0, stat_scale: float = 1.0) -> void:
	super(
		p_name,
		roundi(BASE_HP * hp_scale),
		roundi(BASE_STRENGTH * stat_scale),
		roundi(BASE_INTELLIGENCE * stat_scale)
	)
	_pattern = [
		DamageMove.new("Interrogation"),
		WindUpMove.new("Preparing the Final Exam"),
		DamageMove.new("Final Exam", 2.5),
	]


func get_class_label() -> String:
	return "terror"


func get_sprite_path() -> String:
	return SPRITE
