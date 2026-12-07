class_name CafeteriaStaff
extends NPC
## The single cafeteria stall. Every purchase rolls a random buff.
## At most 3 rolls per day so the buffs can't be abused.
## After the player accepts the Dean fight, no more buffs (GameState.buffs_available()).

const MAX_ROLLS_PER_DAY := 3
const STRENGTH_BOOST := 3
const INTELLIGENCE_BOOST := 3
const HP_BOOST := 2
const ITEM_STRENGTH := "res://assets/items/food/png/buff_strength.png"  # iced coffee
const ITEM_INTELLIGENCE := "res://assets/items/food/png/buff_intelligence.png"  # noodles
const ITEM_HEALTH := "res://assets/items/food/png/buff_health.png"  # burger

var _rolls_today := 0
var _served := false  # did the last visit actually sell something?


func _init() -> void:
	super("Cafeteria Staff")


func rolls_left() -> int:
	return MAX_ROLLS_PER_DAY - _rolls_today


func interact(student: Student) -> Array:
	_served = false
	if not GameState.buffs_available():
		return _say("We're closed. Go and face the Dean.")
	if _rolls_today >= MAX_ROLLS_PER_DAY:
		return _say("You've had enough for today. Come back tomorrow.")
	_rolls_today += 1
	_served = true
	match randi_range(0, 2):
		0:
			student.add_strength_buff(STRENGTH_BOOST, 1, "Iced Coffee", ITEM_STRENGTH)
			return _serve(ITEM_STRENGTH, "Iced coffee! +%d strength for one battle." % STRENGTH_BOOST)
		1:
			student.add_intelligence_buff(INTELLIGENCE_BOOST, 1, "Noodles", ITEM_INTELLIGENCE)
			return _serve(ITEM_INTELLIGENCE, "Noodles! +%d intelligence for one battle." % INTELLIGENCE_BOOST)
		_:
			student.add_max_hp(HP_BOOST)
			return _serve(ITEM_HEALTH, "Burger! +%d max HP for good." % HP_BOOST)


func get_quest_key() -> String:
	return "cafeteria" if _served else ""


## A line where the item being served is shown in the portrait spot.
func _serve(item_path: String, text: String) -> Array:
	return [{"speaker": display_name, "text": text, "portrait": item_path}]


## Call when the calendar moves to the next day.
func new_day() -> void:
	_rolls_today = 0
