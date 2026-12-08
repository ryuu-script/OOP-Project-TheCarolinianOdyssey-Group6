extends Node
## Global game state that survives scene changes.
## Registered as the "GameState" autoload (see [autoload] in project.godot).
##
## It owns the player's Student, the day counter, the quest list of the current arc,
## the "once per game" flags, the checkpoint used for Game Over, and the scene flow
## into and out of battles.

signal day_advanced(day: int)
signal game_completed
signal debug_mode_changed(enabled: bool)
signal quests_changed
signal quest_completed(description: String)

const CAMPUS_SCENE := "res://node_2d.tscn"
const BATTLE_SCENE := "res://battle_scene.tscn"
const ALLOCATION_SCENE := "res://stat_allocation.tscn"
const NAME_ENTRY_SCENE := "res://name_entry.tscn"
const ARC_COMPLETE_SCENE := "res://arc_complete.tscn"
const ENDING_SCENE := "res://ending.tscn"
const DEAN_OPPONENT := 3  # index of the Dean in control.gd's opponent list
const ACTIONS_PER_DAY := 3  # placeholder: how many actions make a day pass
const COURSE_NAMES := {
	"IT": "BS Information Technology",
	"CS": "BS Computer Science",
	"IS": "BS Information Systems",
}
## Titles for the "Arc complete" screen. The quests of each arc are in story_arcs.gd.
const ARC_TITLES := {
	1: "A Brand New Beginning",
	2: "The First Semester",
	3: "The Second Semester",
	4: "The Final Examination",
}
## Scenes where an arc's ending must not start (it waits until you are back on campus or in a room).
const NO_STORY_SCENES := [BATTLE_SCENE, ALLOCATION_SCENE, NAME_ENTRY_SCENE, ARC_COMPLETE_SCENE, ENDING_SCENE]

var player_name := "Student"
var course := "IT"  # "IT", "CS" or "IS", picked on the name entry screen
var choices := {}  # story choices the player made: choice id -> option index
var last_arc_points := 0  # skill points the last finished arc gave (for the arc screen)
var student := Student.new()
var cafeteria := CafeteriaStaff.new()
var secretary := Secretary.new()
var day := 1
var arc := 1
var actions_today := 0
var final_battle_accepted := false
var quests: Array[Quest] = []  # the current arc's quest list
var opponent_type := 0  # read by the battle scene
var opponent_id := ""  # Faculty id of the current opponent ("" in test battles)
var last_building := ""  # scene the player last walked out of (campus spawns them at its door)
var opponent_name := ""  # name shown in battle ("" = the professor type's own name)
var allocation_next_scene := CAMPUS_SCENE  # where the allocation screen goes after Confirm
var debug_mode := false  # toggled with the ` key; shows the debug buttons in battle

var _return_scene := CAMPUS_SCENE
var _seen := {}  # keys already used by first_time()
var _defeated := {}  # Faculty ids of professors the player has beaten
var _checkpoint := {}
var _arc_pending := false  # every quest is done: the arc ends as soon as it safely can
var _finishing_arc := false


func _ready() -> void:
	_setup_controls()
	new_game(player_name)


## Key bindings, added in code so they work without editing the Input Map.
## One action can have several keys: WASD and the arrow keys both move.
const CONTROLS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_ENTER, KEY_KP_ENTER],
}


func _setup_controls() -> void:
	for action in CONTROLS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in CONTROLS[action]:
			var key := InputEventKey.new()
			key.keycode = keycode
			InputMap.action_add_event(action, key)


# Press ` (the backtick key, left of 1) anywhere to turn debug mode on or off.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_QUOTELEFT:
		debug_mode = not debug_mode
		debug_mode_changed.emit(debug_mode)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _arc_pending and not _finishing_arc and _can_tell_story_now():
		_finish_arc()


func new_game(p_name: String, p_course := "IT") -> void:
	player_name = p_name
	course = p_course
	last_building = ""
	choices.clear()
	student = Student.new(p_name)
	cafeteria = CafeteriaStaff.new()
	secretary = Secretary.new()
	day = 1
	arc = 1
	actions_today = 0
	final_battle_accepted = false
	_seen.clear()
	_defeated.clear()
	_arc_pending = false
	_finishing_arc = false
	_start_arc_quests()
	save_checkpoint()
	day_advanced.emit(day)


# --- Calendar (no UI, just the counters) -------------------------------------

## One thing the player did. Every ACTIONS_PER_DAY actions the day advances.
func take_action() -> void:
	actions_today += 1
	if actions_today >= ACTIONS_PER_DAY:
		advance_day()


func advance_day() -> void:
	day += 1
	actions_today = 0
	cafeteria.new_day()
	student.heal(student.max_hp)  # a new day means the student rested
	day_advanced.emit(day)


# --- Quests and arcs ------------------------------------------------------------

## Something happened that a quest may care about, e.g. ("talk", "secretary")
## or ("defeat", "khent"). Every quest on the list decides for itself.
func quest_event(event: String, target: String) -> void:
	if event == "defeat" and target != "":
		_defeated[target] = true
	var changed := false
	for quest in quests:
		if quest.notify(event, target):
			changed = true
			if quest.is_done():
				quest_completed.emit(quest.description)
	if changed:
		quests_changed.emit()
		_check_arc_done()


func has_defeated(id: String) -> bool:
	return _defeated.has(id)


func all_quests_done() -> bool:
	for quest in quests:
		if not quest.is_done():
			return false
	return not quests.is_empty()


## Descriptions of the unfinished quests, except the one about except_target.
## The coordinator uses this to list your missing enrollment requirements.
func missing_requirements(except_target: String) -> Array[String]:
	var missing: Array[String] = []
	for quest in quests:
		if not quest.is_done() and quest.target != except_target:
			missing.append(quest.description)
	return missing


func arc_title() -> String:
	return ARC_TITLES.get(arc, "")


func _start_arc_quests() -> void:
	quests = StoryArcs.quests_for(arc)
	for quest in quests:
		quest.sync()
	quests_changed.emit()
	_check_arc_done()


func _check_arc_done() -> void:
	# The last arc ends with the Dean fight itself (see finish_battle), not here.
	if arc < StoryArcs.FINAL_ARC and all_quests_done():
		_arc_pending = true


func _can_tell_story_now() -> bool:
	if Dialogue.is_active:
		return false
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path != "" and not (scene.scene_file_path in NO_STORY_SCENES)


## All quests done: play the arc's ending dialogue, then show the "Arc complete" screen.
func _finish_arc() -> void:
	_finishing_arc = true
	var lines := StoryArcs.conclusion(arc)
	if not lines.is_empty():
		await Dialogue.play(lines)
	_arc_pending = false
	_finishing_arc = false
	complete_arc()


## Finish a story arc: level up, earn 5 skill points, start the next arc's quests,
## save a checkpoint, then show the "Arc complete" screen (Continue opens the
## skill point screen).
func complete_arc() -> void:
	var leveled := student.complete_arc()
	last_arc_points = Student.POINTS_PER_ARC if leveled else 0
	arc += 1
	_start_arc_quests()
	save_checkpoint()
	get_tree().change_scene_to_file(ARC_COMPLETE_SCENE)


## Full course name, e.g. "BS Computer Science".
func course_name() -> String:
	return COURSE_NAMES.get(course, course)


## Remembers a story choice so later arcs can react to it (Dialogue calls this).
func record_choice(id: String, index: int) -> void:
	choices[id] = index


## The option index picked for a choice id, or -1 if it hasn't come up.
func get_choice(id: String) -> int:
	return choices.get(id, -1)


## Opens the skill point screen. After Confirm it goes to next_scene.
func open_allocation(next_scene: String) -> void:
	allocation_next_scene = next_scene
	get_tree().change_scene_to_file(ALLOCATION_SCENE)


# --- Rules from the team ----------------------------------------------------

## True the first time a key is used, false after that.
## For "appears only once per game" NPCs: if GameState.first_time("secretary"): ...
func first_time(key: String) -> bool:
	if _seen.has(key):
		return false
	_seen[key] = true
	return true


## Has this key been used already? (Does not mark it.)
func has_seen(key: String) -> bool:
	return _seen.has(key)


## Remember that this key has been used.
func mark_seen(key: String) -> void:
	_seen[key] = true


## Accepting the Dean battle locks the player out of further buffs.
func buffs_available() -> bool:
	return not final_battle_accepted


# --- Checkpoint (Game Over goes back to the start of the arc) -----------------

func save_checkpoint() -> void:
	var progress: Array[int] = []
	for quest in quests:
		progress.append(quest.get_progress())
	_checkpoint = {
		"student": student.to_dict(),
		"day": day,
		"arc": arc,
		"actions_today": actions_today,
		"seen": _seen.duplicate(),
		"choices": choices.duplicate(),
		"defeated": _defeated.duplicate(),
		"quests": progress,
	}


func load_checkpoint() -> void:
	student.from_dict(_checkpoint["student"])
	day = _checkpoint["day"]
	arc = _checkpoint["arc"]
	actions_today = _checkpoint["actions_today"]
	_seen = _checkpoint["seen"].duplicate()
	choices = _checkpoint["choices"].duplicate()
	_defeated = _checkpoint["defeated"].duplicate()
	quests = StoryArcs.quests_for(arc)
	var progress: Array = _checkpoint["quests"]
	for i in mini(quests.size(), progress.size()):
		quests[i].set_progress(progress[i])
	_arc_pending = false
	final_battle_accepted = false
	cafeteria.new_day()
	quests_changed.emit()
	_check_arc_done()
	day_advanced.emit(day)  # refresh the day counter after a Game Over


# --- Battle flow --------------------------------------------------------------

## Opens the battle scene against the given opponent (0 Chill, 1 Strict, 2 Terror, 3 Dean).
## p_id is the professor's Faculty id, used by the quests ("Pass Sir Khent's class").
func start_battle(type: int, p_name := "", p_id := "") -> void:
	opponent_type = type
	opponent_name = p_name
	opponent_id = p_id
	if type == DEAN_OPPONENT:
		final_battle_accepted = true
	var current := get_tree().current_scene
	if current != null and current.scene_file_path != "" and current.scene_file_path != BATTLE_SCENE:
		_return_scene = current.scene_file_path
	get_tree().change_scene_to_file(BATTLE_SCENE)


## Called by the battle scene when it ends.
func finish_battle(won: bool) -> void:
	if not won:
		load_checkpoint()
		get_tree().change_scene_to_file(CAMPUS_SCENE)
		return
	student.end_battle()
	student.heal(student.max_hp)  # winning a fight restores full health
	quest_event("defeat", opponent_id)
	if opponent_type == DEAN_OPPONENT:
		game_completed.emit()
		get_tree().change_scene_to_file(ENDING_SCENE)
		return
	take_action()
	get_tree().change_scene_to_file(_return_scene)
