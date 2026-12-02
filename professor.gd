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


## Creates the professor for an opponent type: 0 Chill, 1 Strict, 2 Terror, 3 Dean.
## The professor NPCs in the rooms and the battle scene both use this, so the name
## and sprite always match the type.
static func create(type: int) -> Professor:
	match type:
		1:
			return StrictProfessor.new()
		2:
			return TerrorProfessor.new()
		3:
			return Dean.new()
		_:
			return ChillProfessor.new()
