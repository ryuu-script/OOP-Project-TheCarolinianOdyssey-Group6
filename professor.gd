@abstract
class_name Professor
extends Character
## Abstract parent of the three professor types.
##
## Professors only use a basic attack, so the shared behavior lives here.
## Subclasses supply their fixed stats and a class label.


func _init(p_name: String, p_max_hp: int, p_strength: int, p_intelligence: int) -> void:
	super(p_name, p_max_hp, p_strength, p_intelligence)


## "chill", "strict", "terror" or "dean".
@abstract func get_class_label() -> String


func get_attack_damage() -> int:
	return _standard_attack()


## One professor turn: attack the opponent and report what happened.
func take_turn(opponent: Character) -> String:
	var dealt := opponent.take_damage(get_attack_damage())
	if dealt == 0:
		return "%s attacks, but it does nothing." % display_name
	return "%s hits you for %d damage." % [display_name, dealt]
