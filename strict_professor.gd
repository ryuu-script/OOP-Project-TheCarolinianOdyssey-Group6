class_name StrictProfessor
extends Professor
## Middle HP and stats.


func _init(p_name: String = "Strict Professor") -> void:
	super(p_name, 50, 5, 5)


func get_class_label() -> String:
	return "strict"
