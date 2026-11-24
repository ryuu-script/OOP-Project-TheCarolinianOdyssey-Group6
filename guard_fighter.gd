class_name GuardFighter
extends Enemy
## A security guard in the Dean fight. In Arc 1 guards are non-combatants (SecurityGuard,
## an NPC); here the same guard becomes a fighter. Create one with SecurityGuard.to_fighter().
##
## Low HP, but two of them attack every round alongside the Dean.


func _init(p_name: String = "Security Guard") -> void:
	super(p_name, 25, 4, 3)
	_pattern = [
		DamageMove.new("Baton Strike"),
		DamageMove.new("Baton Strike"),
		DamageMove.new("Tackle", 1.5),
	]
