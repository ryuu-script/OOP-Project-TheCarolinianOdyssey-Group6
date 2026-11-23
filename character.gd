@abstract
class_name Character
extends RefCounted
## Abstract base class for everything that can fight (Student, Professors, Dean).
##
## ABSTRACTION:   get_attack_damage() is declared here but implemented by subclasses.
## ENCAPSULATION: stats are private (_hp, _strength, ...). Other code uses hp, max_hp,
##                take_damage(), heal() and the getters, never the fields directly.

signal hp_changed(current: int, maximum: int)
signal effects_changed  # a buff or debuff was added, ran out or was cleared
signal defeated

var display_name: String

var _max_hp: int
var _hp: int
var _strength: int
var _intelligence: int
var _effects: Array[StatusEffect] = []

## Current HP. The setter keeps it between 0 and max HP and notifies listeners.
var hp: int:
	get:
		return _hp
	set(value):
		_hp = clampi(value, 0, _max_hp)
		hp_changed.emit(_hp, _max_hp)
		if _hp == 0:
			defeated.emit()

## Read-only from outside the class.
var max_hp: int:
	get:
		return _max_hp


func _init(p_name: String, p_max_hp: int, p_strength: int, p_intelligence: int) -> void:
	display_name = p_name
	_max_hp = p_max_hp
	_hp = p_max_hp
	_strength = p_strength
	_intelligence = p_intelligence


## Every subclass decides how much damage one of its attacks deals.
@abstract func get_attack_damage() -> int


# The getters include active buffs and debuffs, so the rest of the game never
# has to know about them.
func get_strength() -> int:
	return _strength + _effect_total(StatusEffect.Kind.STRENGTH)


func get_intelligence() -> int:
	return _intelligence + _effect_total(StatusEffect.Kind.INTELLIGENCE)


# --- Buffs and debuffs ---------------------------------------------------------

## A copy of the active effects (callers can't change the real list).
func get_effects() -> Array[StatusEffect]:
	return _effects.duplicate()


## Adds an effect. A new one replaces an old one of the same kind and direction
## (buffs don't stack).
func add_effect(effect: StatusEffect) -> void:
	for i in range(_effects.size() - 1, -1, -1):
		var old := _effects[i]
		if old.kind == effect.kind and old.is_buff() == effect.is_buff():
			_effects.remove_at(i)
	_effects.append(effect)
	effects_changed.emit()


func clear_effects() -> void:
	_effects.clear()
	effects_changed.emit()


## Call at the end of this character's turn: turn-based effects count down.
func end_turn() -> void:
	var changed := false
	for i in range(_effects.size() - 1, -1, -1):
		var effect := _effects[i]
		if effect.per_battle:
			continue
		changed = true
		if effect.tick():
			_effects.remove_at(i)
	if changed:
		effects_changed.emit()


## Call when a battle is over: per-battle effects count down one battle,
## turn-based effects end with the battle.
func end_battle() -> void:
	var changed := false
	for i in range(_effects.size() - 1, -1, -1):
		var effect := _effects[i]
		changed = true
		if not effect.per_battle or effect.tick():
			_effects.remove_at(i)
	if changed:
		effects_changed.emit()


# A Guard effect (Block move) reduces the next hit that actually lands, then is used up.
func _apply_guard(amount: int) -> int:
	if amount <= 0:
		return amount
	for i in range(_effects.size() - 1, -1, -1):
		if _effects[i].kind == StatusEffect.Kind.GUARD:
			var percent := _effects[i].amount
			_effects.remove_at(i)
			effects_changed.emit()
			return roundi(amount * (100 - percent) / 100.0)
	return amount


func _effect_total(kind: StatusEffect.Kind) -> int:
	var total := 0
	for effect in _effects:
		if effect.kind == kind:
			total += effect.amount
	return total


func is_defeated() -> bool:
	return _hp <= 0


func heal(amount: int) -> void:
	hp += amount


## Direct HP loss with no defense roll (coffee cost, security guard penalty).
func lose_hp(amount: int) -> void:
	hp -= amount


## Applies an incoming attack. Returns the damage actually taken (0 = nullified).
func take_damage(amount: int) -> int:
	var dealt := _apply_guard(_mitigate(amount))
	hp -= dealt
	return dealt


# Intelligence gives a chance to nullify the hit, and a larger chance to halve it.
func _mitigate(amount: int) -> int:
	var roll := randi_range(1, 100)
	var intelligence := get_intelligence()
	if roll <= intelligence:
		return 0
	if roll <= intelligence * 3:
		return roundi(amount * 0.5)
	return amount


# Strength gives a chance of dealing bonus damage.
func _roll_bonus() -> bool:
	return randi_range(1, 100) <= get_strength() * 3


func _bonus_damage() -> int:
	return maxi(1, roundi(get_strength() * 0.5))


# Shared attack formula: base damage = strength, plus a bonus when the roll succeeds.
func _standard_attack() -> int:
	var damage := get_strength()
	if _roll_bonus():
		damage += _bonus_damage()
	damage += _effect_total(StatusEffect.Kind.ATTACK_DAMAGE)
	return maxi(0, damage)
