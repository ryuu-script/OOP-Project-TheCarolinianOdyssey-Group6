extends Control
## Battle controller. It owns no stats: it connects the UI to two Character objects.
##
## The Student comes from GameState, so HP and buffs carry over between battles.
## POLYMORPHISM: the professor can be a Chill/Strict/Terror professor or the Dean.
## This script only calls Professor methods and never checks which one it got.

# Pick an opponent here to test a battle without going through the game.
# "From game" uses GameState.opponent_type, which professor_npc.gd sets.
@export_enum("From game", "Chill", "Strict", "Terror", "Dean") var test_opponent: int = 0

@onready var student_bar: ProgressBar = $student
@onready var teacher_bar: ProgressBar = $teacher
@onready var attack_button: Button = $attack
@onready var block_button: Button = $block
@onready var label: Label = $Label
@onready var timer: Timer = $Timer

var student: Student
var professor: Professor
var debug_button: Button
var _player_turn := false  # academic staff always attack first
var _battle_over := false


func _ready() -> void:
	student = GameState.student
	professor = _create_opponent()

	_bind_bar(student_bar, student)
	_bind_bar(teacher_bar, professor)
	_add_buff_bar(student_bar, student)
	_add_buff_bar(teacher_bar, professor)
	if OS.is_debug_build():
		_add_debug_button()

	attack_button.pressed.connect(_on_attack_pressed)
	timer.timeout.connect(_on_professor_turn)

	# The professor moves first: lock the button until their turn is over.
	attack_button.disabled = true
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


# Shows the character's HP on a ProgressBar and keeps it updated through the signal.
func _bind_bar(bar: ProgressBar, fighter: Character) -> void:
	bar.max_value = fighter.max_hp
	bar.value = fighter.hp
	fighter.hp_changed.connect(_on_hp_changed.bind(bar))


# Puts a row of buff icons right under a HP bar.
func _add_buff_bar(anchor: ProgressBar, fighter: Character) -> void:
	var buffs := BuffBar.new()
	add_child(buffs)
	buffs.position = Vector2(anchor.offset_left, anchor.offset_bottom + 3)
	buffs.bind(fighter)


# Debug-only move (hidden in exported builds): +1000 attack for you, -1000 for the enemy.
# It is a free action, so you can attack right after using it.
func _add_debug_button() -> void:
	debug_button = Button.new()
	debug_button.text = "debug +1000"
	debug_button.position = Vector2(330, 252)
	debug_button.disabled = true
	debug_button.pressed.connect(_on_debug_pressed)
	add_child(debug_button)


func _on_debug_pressed() -> void:
	if not _player_turn or _battle_over:
		return
	student.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, 1000, -1, false, "Debug"))
	professor.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, -1000, -1, false, "Debug"))
	label.text = "DEBUG: your attack +1000, enemy attack -1000. Your turn continues."


func _on_hp_changed(current: int, maximum: int, bar: ProgressBar) -> void:
	if not is_instance_valid(bar):
		return
	bar.max_value = maximum
	bar.value = current


func _on_attack_pressed() -> void:
	if not _player_turn or _battle_over:
		return

	var dealt := professor.take_damage(student.get_attack_damage())
	if dealt == 0:
		label.text = "Your attack was shrugged off."
	else:
		label.text = "You dealt %d damage." % dealt

	if professor.is_defeated():
		_end_battle(true)
		return

	student.end_turn()
	_player_turn = false
	_set_player_controls(false)
	timer.start(1.0)


func _on_professor_turn() -> void:
	if _battle_over:
		return

	label.text = professor.take_turn(student)

	if student.is_defeated():
		_end_battle(false)
		return

	professor.end_turn()
	_player_turn = true
	_set_player_controls(true)


# Locks or unlocks the buttons the player can use.
func _set_player_controls(enabled: bool) -> void:
	attack_button.disabled = not enabled
	if debug_button != null:
		debug_button.disabled = not enabled


func _end_battle(won: bool) -> void:
	_battle_over = true
	_set_player_controls(false)
	block_button.disabled = true
	if won:
		label.text = "%s gives in. You win!" % professor.display_name
	else:
		label.text = "You collapsed. Game over."
	# Short pause so the result can be read, then GameState decides where to go next.
	await get_tree().create_timer(2.0).timeout
	GameState.finish_battle(won)
