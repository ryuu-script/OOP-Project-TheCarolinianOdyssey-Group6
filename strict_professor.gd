class_name StrictProfessor
extends Professor
## Middle HP and stats. Alternates a normal question with a heavy surprise exam,
## so every second turn is the one to Block.


func _init(p_name: String = "Strict Professor") -> void:
	super(p_name, 50, 5, 5)
	_pattern = [
		DamageMove.new("Question"),
		DamageMove.new("Surprise Exam", 1.8),
	]


func get_class_label() -> String:
	return "strict"
