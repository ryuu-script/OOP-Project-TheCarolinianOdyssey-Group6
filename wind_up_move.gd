class_name WindUpMove
extends Move
## Does no damage. The enemy spends a turn preparing something big, which gives the
## player a warning to Block or heal. Name it after what is being prepared,
## e.g. WindUpMove.new("Preparing the Final Exam").


func _init(p_name: String) -> void:
	super(p_name)
	description = "Does nothing this turn, but a big attack is coming."


func use(user: Character, _target: Character) -> String:
	return "%s starts %s..." % [user.display_name, display_name.to_lower()]


func intent_text() -> String:
	return "%s..." % display_name
