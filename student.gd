class_name Student
extends Character
## The player's character. Adds levels and the stat point system on top of Character.
##
## INHERITANCE:  extends Character.
## POLYMORPHISM: implements get_attack_damage() its own way (see Professor and Dean).

enum Stat { HEALTH, STRENGTH, INTELLIGENCE }

const MAX_LEVEL := 5
const STARTING_POINTS := 10  # to be tuned after a few test games
const POINTS_PER_ARC := 5
const HP_PER_POINT := 5
## The level each move unlocks at (Attack and Block are there from level 1).
const HEAVY_STRIKE_LEVEL := 2
const FOCUS_LEVEL := 3
const REST_LEVEL := 4

var level := 1
var skill_points := STARTING_POINTS


func _init(p_name: String = "Student") -> void:
	super(p_name, 50, 5, 5)


func get_attack_damage() -> int:
	return _standard_attack()


## Fresh Move objects for a battle (cooldowns and uses start over each battle).
## Moves unlock with level, so finishing story arcs gives the player new options:
##   Level 1: Attack, Block      Level 2: Heavy Strike
##   Level 3: Focus              Level 4: Rest
## unlock_all is only for debug testing.
func create_moves(unlock_all := false) -> Array[Move]:
	var moves: Array[Move] = [DamageMove.new("Attack"), BlockMove.new()]
	if level >= HEAVY_STRIKE_LEVEL or unlock_all:
		moves.append(DamageMove.new("Heavy Strike", 2.0, 3))
	if level >= FOCUS_LEVEL or unlock_all:
		moves.append(FocusMove.new())
	if level >= REST_LEVEL or unlock_all:
		moves.append(RestMove.new("Rest", 15, 1))
	return moves


## The level a move unlocks at, for the "unlocks at Level X" message in battle.
static func unlock_level(move_name: String) -> int:
	match move_name:
		"Heavy Strike":
			return HEAVY_STRIKE_LEVEL
		"Focus":
			return FOCUS_LEVEL
		"Rest":
			return REST_LEVEL
	return 1


## Called when the player finishes a story arc: next level and 5 more skill points.
func complete_arc() -> bool:
	if level >= MAX_LEVEL:
		return false
	level += 1
	skill_points += POINTS_PER_ARC
	return true


## Spends one skill point on any stat. Returns false if there are no points left.
## Used for the 10 starting points and the points earned per arc.
func allocate_point(stat: Stat) -> bool:
	if skill_points <= 0:
		return false
	skill_points -= 1
	match stat:
		Stat.HEALTH:
			add_max_hp(HP_PER_POINT)
		Stat.STRENGTH:
			_strength += 1
		Stat.INTELLIGENCE:
			_intelligence += 1
	return true


## Permanent HP buff (cafeteria burger).
func add_max_hp(amount: int) -> void:
	_max_hp += amount
	hp += amount


## Temporary strength buff (cafeteria). Replaces any current strength buff.
func add_strength_buff(amount: int, battles: int, source := "Cafeteria", icon_path := "") -> void:
	var effect := StatusEffect.new(StatusEffect.Kind.STRENGTH, amount, battles, true, source)
	effect.icon_path = icon_path
	add_effect(effect)


## Temporary intelligence buff (cafeteria). Does not stack, it replaces.
func add_intelligence_buff(amount: int, battles: int, source := "Cafeteria", icon_path := "") -> void:
	var effect := StatusEffect.new(StatusEffect.Kind.INTELLIGENCE, amount, battles, true, source)
	effect.icon_path = icon_path
	add_effect(effect)


## Snapshot used by the checkpoint (and later by save files). Temporary buffs are not saved.
func to_dict() -> Dictionary:
	return {
		"name": display_name,
		"level": level,
		"skill_points": skill_points,
		"max_hp": _max_hp,
		"hp": _hp,
		"strength": _strength,
		"intelligence": _intelligence,
	}


func from_dict(data: Dictionary) -> void:
	display_name = data["name"]
	level = data["level"]
	skill_points = data["skill_points"]
	_max_hp = data["max_hp"]
	_strength = data["strength"]
	_intelligence = data["intelligence"]
	clear_effects()
	hp = data["hp"]
