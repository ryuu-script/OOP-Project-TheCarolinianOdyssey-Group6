class_name Dean
extends TerrorProfessor
## Final boss: double the HP of a terror professor and 1.2x its strength and intelligence.
##
## POLYMORPHISM: overrides get_attack_damage() to regenerate HP whenever a bonus hit lands,
## and choose_move() to switch to a nastier pattern once he is below half HP.

const REGEN_ON_BONUS := 2

var _enraged_index := 0
var _enraged_pattern: Array[Move] = [
	DamageMove.new("Reprimand"),
	DamageMove.new("Disciplinary Action", 1.8),
	WindUpMove.new("Drafting an Expulsion Notice"),
	DamageMove.new("Expulsion Notice", 3.0),
]


func _init() -> void:
	super("The Dean", 2.0, 1.2)


func get_class_label() -> String:
	return "dean"


# The Dean has his own sprite (not the one he would inherit from TerrorProfessor).
func get_sprite_path() -> String:
	return "res://assets/characters/professor/png/prof_dean.png"


func get_attack_damage() -> int:
	var damage := super.get_attack_damage()
	# Damage above plain strength means the bonus roll succeeded.
	if damage > get_strength():
		heal(REGEN_ON_BONUS)
	return damage


func choose_move() -> Move:
	if hp * 2 <= max_hp:
		var move := _enraged_pattern[_enraged_index % _enraged_pattern.size()]
		_enraged_index += 1
		return move
	return super.choose_move()
