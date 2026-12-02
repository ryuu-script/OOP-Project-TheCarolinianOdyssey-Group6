@abstract
class_name Enemy
extends Character
## Abstract parent of everyone the student fights: professors, the Dean and security guards.
##
## Every enemy follows an attack pattern made of Moves. The NEXT move is decided in
## advance and shown to the player (next_move), so Block and Rest can be timed.
## Subclasses set their own _pattern, or override choose_move() for something fancier.
##
## INHERITANCE:  Character -> Enemy -> Professor -> Chill/Strict/Terror -> Dean
##               Character -> Enemy -> GuardFighter
## POLYMORPHISM: the battle calls plan_next_move() and take_turn() on any Enemy.

var next_move: Move  # what this enemy will do on their next turn

var _pattern: Array[Move] = []
var _turn_index := 0


func _init(p_name: String, p_max_hp: int, p_strength: int, p_intelligence: int) -> void:
	super(p_name, p_max_hp, p_strength, p_intelligence)
	_pattern = [DamageMove.new("Attack")]


func get_attack_damage() -> int:
	return _standard_attack()


## Sprite sheet for this enemy, or "" while there is no art yet.
func get_sprite_path() -> String:
	return ""


## Picks the move for a turn. By default it walks through _pattern in a loop.
func choose_move() -> Move:
	var move := _pattern[_turn_index % _pattern.size()]
	_turn_index += 1
	return move


## Decides what to do next turn, so the battle can show it to the player.
func plan_next_move() -> void:
	next_move = choose_move()


## One enemy turn: do the planned move, then plan the following one.
func take_turn(opponent: Character) -> String:
	if next_move == null:
		plan_next_move()
	var text := next_move.perform(self, opponent)
	plan_next_move()
	return text
