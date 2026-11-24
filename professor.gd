@abstract
class_name Professor
extends Enemy
## Abstract parent of the three professor types and the Dean.
##
## The attack patterns and turn logic live in Enemy. A professor only adds a class
## label; each subclass sets its own stats and pattern.


func _init(p_name: String, p_max_hp: int, p_strength: int, p_intelligence: int) -> void:
	super(p_name, p_max_hp, p_strength, p_intelligence)


## "chill", "strict", "terror" or "dean".
@abstract func get_class_label() -> String
