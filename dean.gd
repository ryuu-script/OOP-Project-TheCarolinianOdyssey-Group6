class_name Dean
extends TerrorProfessor
## Final boss: double the HP of a terror professor and 1.2x its strength and intelligence.
##
## POLYMORPHISM: overrides get_attack_damage() to regenerate HP whenever a bonus hit lands.

const REGEN_ON_BONUS := 2


func _init() -> void:
	super("The Dean", 2.0, 1.2)


func get_class_label() -> String:
	return "dean"


func get_attack_damage() -> int:
	var damage := super.get_attack_damage()
	# Damage above plain strength means the bonus roll succeeded.
	if damage > get_strength():
		heal(REGEN_ON_BONUS)
	return damage
