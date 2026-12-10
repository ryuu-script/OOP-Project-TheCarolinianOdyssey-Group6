class_name RestMove
extends Move
## Recovers some HP. Limited uses so it can't be spammed.

var heal_amount: int


func _init(p_name := "Rest", p_heal_amount := 15, p_max_uses := 1) -> void:
	super(p_name, 0, p_max_uses)
	heal_amount = p_heal_amount
	description = "Recover %d HP. Once per battle." % heal_amount if p_max_uses == 1 else "Recover %d HP." % heal_amount


func use(user: Character, _target: Character) -> String:
	var before := user.hp
	user.heal(heal_amount)
	var gained := user.hp - before
	if gained <= 0:
		return "%s uses %s, but is already in top shape." % [user.display_name, display_name]
	return "%s uses %s and recovers %d HP." % [user.display_name, display_name, gained]


## Resting at full HP would waste the once-per-battle use, so it is blocked.
func blocked_reason(user: Character) -> String:
	var reason: String = super(user)
	if reason == "" and user.hp >= user.max_hp:
		return "Already at full HP. Save %s for later." % display_name
	return reason
