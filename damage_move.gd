class_name DamageMove
extends Move
## Hits the target. The multiplier scales the user's normal attack damage:
## 1.0 is a basic attack, 2.0 a heavy one, 0.6 a weak one.

var multiplier: float


func _init(p_name: String, p_multiplier := 1.0, p_cooldown := 0, p_max_uses := 0) -> void:
	super(p_name, p_cooldown, p_max_uses)
	multiplier = p_multiplier
	description = "Deals %d%% of your normal attack damage." % roundi(multiplier * 100.0)


func use(user: Character, target: Character) -> String:
	var damage := roundi(user.get_attack_damage() * multiplier)
	var dealt := target.take_damage(damage)
	if dealt == 0:
		return "%s uses %s, but it does nothing." % [user.display_name, display_name]
	return "%s uses %s for %d damage." % [user.display_name, display_name, dealt]


func intent_text() -> String:
	if multiplier >= 1.5:
		return "%s (heavy hit!)" % display_name
	return display_name


func targets_enemy() -> bool:
	return true
