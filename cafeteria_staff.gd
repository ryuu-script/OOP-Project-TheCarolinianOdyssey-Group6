class_name CafeteriaStaff
extends NPC
## The single cafeteria stall. Every purchase rolls a random buff.
## At most 3 rolls per day so the buffs can't be abused.
## After the player accepts the Dean fight, no more buffs (GameState.buffs_available()).

const MAX_ROLLS_PER_DAY := 3
const STRENGTH_BOOST := 3
const INTELLIGENCE_BOOST := 3
const HP_BOOST := 2

var _rolls_today := 0


func _init() -> void:
	super("Cafeteria Staff")


func rolls_left() -> int:
	return MAX_ROLLS_PER_DAY - _rolls_today


func interact(student: Student) -> Array:
	if not GameState.buffs_available():
		return _say("We're closed. Go and face the Dean.")
	if _rolls_today >= MAX_ROLLS_PER_DAY:
		return _say("You've had enough for today. Come back tomorrow.")
	_rolls_today += 1
	match randi_range(0, 2):
		0:
			student.add_strength_buff(STRENGTH_BOOST, 1)
			return _say("Coffee! +%d strength for one battle." % STRENGTH_BOOST)
		1:
			student.add_intelligence_buff(INTELLIGENCE_BOOST, 1)
			return _say("Sugar rush! +%d intelligence for one battle." % INTELLIGENCE_BOOST)
		_:
			student.add_max_hp(HP_BOOST)
			return _say("Burger! +%d max HP for good." % HP_BOOST)


## Call when the calendar moves to the next day.
func new_day() -> void:
	_rolls_today = 0
