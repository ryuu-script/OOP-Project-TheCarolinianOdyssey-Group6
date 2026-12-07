class_name ChillProfessor
extends Professor
## Chill type (Sir Khent, Sir Bobby, Sir Gran, Miss Karen). Lowest HP of the three types. Unpredictable but gentle: mostly plain lectures,
## sometimes a weak pop quiz, sometimes a coffee break that heals a little.

var _lecture := DamageMove.new("Lecture")
var _pop_quiz := DamageMove.new("Pop Quiz", 0.6)
var _coffee_break := RestMove.new("Coffee Break", 4, 0)


const SPRITE := "res://assets/characters/professor/png/prof_sir-khent_chill.png"


func _init(p_name: String = "Sir Khent") -> void:
	super(p_name, 30, 3, 3)


func get_class_label() -> String:
	return "chill"


func get_sprite_path() -> String:
	return SPRITE


# Random pattern (the other professors follow a fixed cycle).
func choose_move() -> Move:
	var roll := randi_range(1, 100)
	if roll <= 20:
		return _pop_quiz
	if roll <= 35:
		return _coffee_break
	return _lecture
