extends Control
## Battle controller. It owns no stats: it connects the UI to two Character objects.
##
## The Student comes from GameState, so HP and buffs carry over between battles.
## POLYMORPHISM: the professor can be a Chill/Strict/Terror professor or the Dean,
## and every button is a Move. This script only calls Professor and Move methods and
## never checks which kind it got.

# Pick an opponent here to test a battle without going through the game.
# "From game" uses GameState.opponent_type, which professor_npc.gd sets.
@export_enum("From game", "Chill", "Strict", "Terror", "Dean") var test_opponent: int = 0

@onready var student_bar: ProgressBar = $student
@onready var teacher_bar: ProgressBar = $teacher
@onready var attack_button: Button = $attack  # replaced by the generated move buttons
@onready var block_button: Button = $block  # replaced by the generated move buttons
@onready var label: Label = $Label
@onready var timer: Timer = $Timer

var student: Student
var professor: Professor
var moves: Array[Move] = []

var _move_row: HBoxContainer
var _move_buttons: Array[Button] = []
var _debug_buttons: Array[Button] = []
var _intent_label: Label
var _debug_unlock_all := false
var _player_turn := false  # academic staff always attack first
var _battle_over := false


func _ready() -> void:
	student = GameState.student
	professor = _create_opponent()

	_bind_bar(student_bar, student)
	_bind_bar(teacher_bar, professor)
	_add_buff_bar(student_bar, student)
	_add_buff_bar(teacher_bar, professor)

	attack_button.visible = false
	block_button.visible = false
	_build_intent_label()
	_build_move_row()
	_rebuild_moves()
	if OS.is_debug_build():
		_add_debug_buttons()

	timer.timeout.connect(_on_professor_turn)

	# The professor moves first: the player's buttons stay locked until their turn is over.
	professor.plan_next_move()
	_update_intent()
	label.text = "%s challenges you!" % professor.display_name
	timer.start(1.0)


func _create_opponent() -> Professor:
	var type: int = GameState.opponent_type if test_opponent == 0 else test_opponent - 1
	match type:
		1:
			return StrictProfessor.new()
		2:
			return TerrorProfessor.new()
		3:
			return Dean.new()
		_:
			return ChillProfessor.new()


# --- Bars and icons -----------------------------------------------------------

# Shows the character's HP on a ProgressBar and keeps it updated through the signal.
func _bind_bar(bar: ProgressBar, fighter: Character) -> void:
	bar.max_value = fighter.max_hp
	bar.value = fighter.hp
	fighter.hp_changed.connect(_on_hp_changed.bind(bar))


func _on_hp_changed(current: int, maximum: int, bar: ProgressBar) -> void:
	if not is_instance_valid(bar):
		return
	bar.max_value = maximum
	bar.value = current


# Puts a row of buff icons right under a HP bar.
func _add_buff_bar(anchor: ProgressBar, fighter: Character) -> void:
	var buffs := BuffBar.new()
	add_child(buffs)
	buffs.position = Vector2(anchor.offset_left, anchor.offset_bottom + 3)
	buffs.bind(fighter)


# Shows what the professor will do next, so the player can plan (Block, Rest...).
func _build_intent_label() -> void:
	_intent_label = Label.new()
	_intent_label.position = Vector2(teacher_bar.offset_left, teacher_bar.offset_bottom + 28)
	_intent_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(_intent_label)


func _update_intent() -> void:
	_intent_label.text = "Next: %s" % professor.next_move.intent_text()


# --- The player's moves ---------------------------------------------------------

func _build_move_row() -> void:
	_move_row = HBoxContainer.new()
	_move_row.position = Vector2(7, 252)
	_move_row.add_theme_constant_override("separation", 6)
	add_child(_move_row)


# One button per move the student has unlocked.
func _rebuild_moves() -> void:
	moves = student.create_moves(_debug_unlock_all)
	for button in _move_buttons:
		_move_row.remove_child(button)
		button.queue_free()
	_move_buttons.clear()
	for move in moves:
		var button := Button.new()
		button.tooltip_text = move.description
		button.pressed.connect(_on_move_pressed.bind(move))
		_move_row.add_child(button)
		_move_buttons.append(button)
	_refresh_buttons()


func _refresh_buttons() -> void:
	var can_act := _player_turn and not _battle_over
	for i in moves.size():
		_move_buttons[i].text = moves[i].button_text()
		_move_buttons[i].disabled = not (can_act and moves[i].is_ready())
	for button in _debug_buttons:
		button.disabled = not can_act


func _set_player_turn(value: bool) -> void:
	_player_turn = value
	_refresh_buttons()


func _on_move_pressed(move: Move) -> void:
	if not _player_turn or _battle_over or not move.is_ready():
		return

	label.text = move.perform(student, professor)

	if professor.is_defeated():
		_end_battle(true)
		return

	# End of the player's turn: turn effects and cooldowns count down.
	student.end_turn()
	for m in moves:
		m.tick_cooldown()
	_set_player_turn(false)
	timer.start(1.0)


func _on_professor_turn() -> void:
	if _battle_over:
		return

	label.text = professor.take_turn(student)

	if student.is_defeated():
		_end_battle(false)
		return

	professor.end_turn()
	_update_intent()
	_set_player_turn(true)


# --- Debug buttons (only when running from the editor) --------------------------

func _add_debug_buttons() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(7, 292)
	row.add_theme_constant_override("separation", 6)
	add_child(row)

	var power := Button.new()
	power.text = "debug +1000"
	power.tooltip_text = "Free action: your attack +1000, the enemy's attack -1000."
	power.pressed.connect(_on_debug_power)
	row.add_child(power)

	var unlock := Button.new()
	unlock.text = "debug unlock moves"
	unlock.tooltip_text = "Free action: show every move, whatever your level."
	unlock.pressed.connect(_on_debug_unlock)
	row.add_child(unlock)

	_debug_buttons = [power, unlock]
	_refresh_buttons()


func _on_debug_power() -> void:
	if not _player_turn or _battle_over:
		return
	student.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, 1000, -1, false, "Debug"))
	professor.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, -1000, -1, false, "Debug"))
	label.text = "DEBUG: your attack +1000, enemy attack -1000. Your turn continues."


func _on_debug_unlock() -> void:
	if not _player_turn or _battle_over:
		return
	_debug_unlock_all = true
	_rebuild_moves()
	label.text = "DEBUG: all moves unlocked. Your turn continues."


# --- End of battle ---------------------------------------------------------------

func _end_battle(won: bool) -> void:
	_battle_over = true
	_refresh_buttons()
	if won:
		label.text = "%s gives in. You win!" % professor.display_name
	else:
		label.text = "You collapsed. Game over."
	# Short pause so the result can be read, then GameState decides where to go next.
	await get_tree().create_timer(2.0).timeout
	GameState.finish_battle(won)
