class_name TerrorProfessor
extends Professor
## Highest HP and stats of the regular professors. The Dean extends this class.

const BASE_HP := 80
const BASE_STRENGTH := 8
const BASE_INTELLIGENCE := 8


# The two scale arguments let Dean reuse these numbers (2x HP, 1.2x stats).
func _init(p_name: String = "Terror Professor", hp_scale: float = 1.0, stat_scale: float = 1.0) -> void:
	super(
		p_name,
		roundi(BASE_HP * hp_scale),
		roundi(BASE_STRENGTH * stat_scale),
		roundi(BASE_INTELLIGENCE * stat_scale)
	)


func get_class_label() -> String:
	return "terror"
