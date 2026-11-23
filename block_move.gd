class_name BlockMove
extends Move
## Braces for impact: the next hit taken is reduced. Lasts until it is hit or
## until the end of the user's next turn.

const REDUCTION_PERCENT := 50


func _init() -> void:
	super("Block")
	description = "The next hit you take is reduced by %d%%." % REDUCTION_PERCENT


func use(user: Character, _target: Character) -> String:
	# remaining = 2: the user's own turn end ticks it once, so one enemy turn is covered.
	user.add_effect(StatusEffect.new(StatusEffect.Kind.GUARD, REDUCTION_PERCENT, 2, false, "Block"))
	return "%s braces for impact." % user.display_name
