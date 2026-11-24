class_name SecurityGuard
extends NPC
## Examines the player. If suspicious, throws them out and takes 2 HP.
## Minigame and interrogation variants are cut for now: this is a random check.
## In the Dean fight the guards become fighters: see to_fighter().

const SUSPICION_CHANCE := 40
const HP_PENALTY := 2

var did_eject := false


func _init() -> void:
	super("Security Guard")


func interact(student: Student) -> Array:
	did_eject = randi_range(1, 100) <= SUSPICION_CHANCE
	if did_eject:
		student.lose_hp(HP_PENALTY)
		return _say("Hold on, you look suspicious. Out you go! (-%d HP)" % HP_PENALTY)
	return _say("ID checks out. Go ahead, {player}.")


func should_eject() -> bool:
	return did_eject


## The same guard as an enemy, for the Dean fight.
func to_fighter(fighter_name := "") -> GuardFighter:
	return GuardFighter.new(fighter_name if fighter_name != "" else display_name)
