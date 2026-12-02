class_name StatusEffect
extends RefCounted
## A temporary buff (amount > 0) or debuff (amount < 0) on a Character.
##
## Used by the cafeteria buffs (last N battles) and by in-battle effects (last N turns).
## The buff icons and the status screen both read from this one class.

## GUARD: amount is the percent by which the next hit taken is reduced.
enum Kind { STRENGTH, INTELLIGENCE, ATTACK_DAMAGE, GUARD }

const SHORT_NAMES := {
	Kind.STRENGTH: "STR",
	Kind.INTELLIGENCE: "INT",
	Kind.ATTACK_DAMAGE: "ATK",
	Kind.GUARD: "GUARD",
}
const LONG_NAMES := {
	Kind.STRENGTH: "Strength",
	Kind.INTELLIGENCE: "Intelligence",
	Kind.ATTACK_DAMAGE: "Attack damage",
	Kind.GUARD: "Guard",
}

var kind: Kind
var amount: int
## Battles or turns left (see per_battle). -1 means "until this battle ends".
var remaining: int
## true: counts down once per battle. false: counts down once per turn of its owner.
var per_battle: bool
var source: String
## Picture shown on the buff icon (e.g. the cafeteria item), or "" for a plain box.
var icon_path := ""


func _init(p_kind: Kind, p_amount: int, p_remaining: int, p_per_battle := false, p_source := "") -> void:
	kind = p_kind
	amount = p_amount
	remaining = p_remaining
	per_battle = p_per_battle
	source = p_source


func is_buff() -> bool:
	return amount > 0


## Counts one battle or turn down. Returns true when the effect has run out.
func tick() -> bool:
	if remaining < 0:
		return false
	remaining -= 1
	return remaining <= 0


## Short text for the icon, e.g. "STR+3".
func short_text() -> String:
	if kind == Kind.GUARD:
		return "GUARD"
	return "%s%+d" % [SHORT_NAMES[kind], amount]


## How long it lasts, for the icon, e.g. "2" or "∞".
func duration_text() -> String:
	if remaining < 0:
		return "∞"
	return str(remaining)


## Full sentence for tooltips and the status screen.
func describe() -> String:
	var unit := "battle" if per_battle else "turn"
	var time := "until the battle ends"
	if remaining >= 0:
		time = "%d %s%s left" % [remaining, unit, "" if remaining == 1 else "s"]
	if kind == Kind.GUARD:
		return "Guard: the next hit taken is reduced by %d%% (%s)" % [amount, time]
	return "%+d %s (%s)" % [amount, LONG_NAMES[kind], time]
