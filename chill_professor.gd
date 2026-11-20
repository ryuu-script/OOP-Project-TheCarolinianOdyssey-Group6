class_name ChillProfessor
extends Professor
## Lowest HP of the three professor types.


func _init(p_name: String = "Chill Professor") -> void:
	super(p_name, 30, 3, 3)


func get_class_label() -> String:
	return "chill"
