@abstract
class_name Move
extends RefCounted
## Abstract base for everything a fighter can do on its turn (the student's buttons
## and the professors' attack patterns).
##
## ABSTRACTION:   callers know "a Move can be performed", not what it does.
## POLYMORPHISM:  DamageMove, BlockMove, FocusMove, RestMove and WindUpMove each
##                implement use() their own way; the battle never checks which one it has.
## ENCAPSULATION: cooldown and use counters are private, read through is_ready() etc.

var display_name: String
var description := ""  # tooltip text
var cooldown := 0  # turns the move can't be used after using it
var max_uses := 0  # uses per battle, 0 = unlimited

var _cooldown_left := 0
var _uses := 0


func _init(p_name: String, p_cooldown := 0, p_max_uses := 0) -> void:
	display_name = p_name
	cooldown = p_cooldown
	max_uses = p_max_uses


## Does the move's effect and returns the text to show the player.
@abstract func use(user: Character, target: Character) -> String


## Performs the move and starts its cooldown. The battle calls this, not use().
## (Template method: every move gets the same cooldown handling for free.)
func perform(user: Character, target: Character) -> String:
	_uses += 1
	if cooldown > 0:
		_cooldown_left = cooldown + 1  # +1 because the owner's turn end ticks it once
	return use(user, target)


func is_ready() -> bool:
	if _cooldown_left > 0:
		return false
	return max_uses == 0 or _uses < max_uses


func cooldown_left() -> int:
	return _cooldown_left


## Call at the end of the owner's turn.
func tick_cooldown() -> void:
	if _cooldown_left > 0:
		_cooldown_left -= 1


## Text for the button, e.g. "Heavy Strike (cd 2)".
func button_text() -> String:
	if _cooldown_left > 0:
		return "%s (cd %d)" % [display_name, _cooldown_left]
	if max_uses > 0 and _uses >= max_uses:
		return "%s (used)" % display_name
	return display_name


## What the enemy's intent label says when this is their next move.
func intent_text() -> String:
	return display_name


## Why the move can't be used right now, or "" if it can.
## The battle wheel shows this text instead of wasting the player's turn.
## POLYMORPHISM: subclasses can add their own reasons (see RestMove).
func blocked_reason(_user: Character) -> String:
	if _cooldown_left > 0:
		return "%s is recharging (%d more turn%s)." % [display_name, _cooldown_left, "" if _cooldown_left == 1 else "s"]
	if max_uses > 0 and _uses >= max_uses:
		return "%s was already used this battle." % display_name
	return ""


## True if the move hits an enemy. In the Dean fight the wheel only asks
## "who do you want to attack?" for these (Focus, Block and Rest skip it).
func targets_enemy() -> bool:
	return false
