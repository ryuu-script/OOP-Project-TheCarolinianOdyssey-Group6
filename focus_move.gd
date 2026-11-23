class_name FocusMove
extends Move
## Concentrates: more intelligence (better chance to nullify or halve hits) for 2 turns.

const INTELLIGENCE_BOOST := 8
const TURNS := 2


func _init() -> void:
	super("Focus", 2)
	description = "+%d intelligence for %d turns. Cooldown 2." % [INTELLIGENCE_BOOST, TURNS]


func use(user: Character, _target: Character) -> String:
	# +1 because the user's own turn end ticks the effect once.
	user.add_effect(StatusEffect.new(StatusEffect.Kind.INTELLIGENCE, INTELLIGENCE_BOOST, TURNS + 1, false, "Focus"))
	return "%s focuses. +%d intelligence for %d turns." % [user.display_name, INTELLIGENCE_BOOST, TURNS]
