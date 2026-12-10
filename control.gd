extends Control
## Battle controller. It owns no stats: it connects the UI to Character objects.
##
## The Student comes from GameState, so HP and buffs carry over between battles.
## Normal fights have one enemy. The Dean fight has the Dean plus two security guards.
## The first enemy in the list is the main one: the battle is won when they are defeated.
##
## POLYMORPHISM: enemies can be any Enemy (Chill/Strict/Terror professor, Dean, guard)
## and every button is a Move. This script only calls Enemy and Move methods and
## never checks which kind it got.

# Pick an opponent here to test a battle without going through the game.
# "From game" uses GameState.opponent_type, which professor_npc.gd sets.
# "Dean" also brings the two guards.
@export_enum("From game", "Chill", "Strict", "Terror", "Dean") var test_opponent: int = 0

const GUARD_NAMES := ["Guard A", "Guard B"]
const SIDE_PANEL_X := 530.0  # where the extra enemies' bars go
const SIDE_PANEL_SPACING := 105.0

@onready var student_bar: ProgressBar = $student
@onready var teacher_bar: ProgressBar = $teacher
@onready var attack_button: Button = $attack  # replaced by the generated move buttons
@onready var block_button: Button = $block  # replaced by the generated move buttons
@onready var label: Label = $Label
@onready var timer: Timer = $Timer

var student: Student
var enemies: Array[Enemy] = []
var moves: Array[Move] = []

var _target: Enemy  # who the student's attacks hit
var _enemy_index := 0  # next enemy to act in the current round
var _name_labels: Array[Label] = []
var _intent_labels: Array[Label] = []
var _move_row: HBoxContainer
var _move_buttons: Array[Button] = []
var _target_buttons: Array[Button] = []
var _debug_row: HBoxContainer
var _debug_buttons: Array[Button] = []
var _debug_unlock_all := false
var _player_turn := false  # academic staff always attack first
var _battle_over := false


func _ready() -> void:
	student = GameState.student
	enemies = _create_enemies()

	var type: int = GameState.opponent_type if test_opponent == 0 else test_opponent - 1
	var stage := get_node_or_null("Combat_Stage")
	if stage and type < stage.enemy_textures.size():
		stage.set_enemy_texture(stage.enemy_textures[type])

	_target = enemies[0]

	_bind_bar(student_bar, student)
	_add_buff_bar(student_bar.offset_left, student_bar.offset_bottom, student)
	for i in enemies.size():
		_build_enemy_panel(i)

	attack_button.visible = false
	block_button.visible = false
	_build_move_row()
	_rebuild_moves()
	_build_target_row()
	_add_debug_buttons()
	GameState.debug_mode_changed.connect(_on_debug_mode_changed)

	timer.timeout.connect(_on_enemy_step)

	# The enemies move first: the player's buttons stay locked until their turns are over.
	for enemy in enemies:
		enemy.plan_next_move()
	_update_intents()
	label.text = _challenge_text()
	_enemy_index = 0
	timer.start(1.0)


func _create_enemies() -> Array[Enemy]:
	var type: int = GameState.opponent_type if test_opponent == 0 else test_opponent - 1
	var list: Array[Enemy] = []
	var professor := Professor.create(type)
	# A name set on the professor in the room wins over the type's default name.
	if test_opponent == 0 and GameState.opponent_name != "":
		professor.display_name = GameState.opponent_name
	list.append(professor)
	if type == GameState.DEAN_OPPONENT:
		# In the Dean fight the security guards become fighters.
		for guard_name in GUARD_NAMES:
			list.append(SecurityGuard.new().to_fighter(guard_name))
	return list


func _challenge_text() -> String:
	if enemies.size() == 1:
		return "%s challenges you!" % enemies[0].display_name
	return "%s and the guards come for you!" % enemies[0].display_name


# --- Enemy panels: name, HP bar, buff icons, next move ---------------------------

func _build_enemy_panel(index: int) -> void:
	var enemy := enemies[index]
	# The first enemy uses the bar from the scene, the others get their own bar on the right.
	var bar := teacher_bar
	var origin := Vector2(teacher_bar.offset_left, teacher_bar.offset_top)
	if index > 0:
		origin = Vector2(SIDE_PANEL_X, teacher_bar.offset_top + (index - 1) * SIDE_PANEL_SPACING)
		bar = ProgressBar.new()
		bar.position = origin
		bar.custom_minimum_size = Vector2(253, 27)
		add_child(bar)
	_bind_bar(bar, enemy)

	var name_label := Label.new()
	name_label.text = enemy.display_name
	name_label.position = origin + Vector2(0, -21)
	add_child(name_label)
	_name_labels.append(name_label)

	_add_buff_bar(origin.x, origin.y + 27, enemy)

	var intent := Label.new()
	intent.position = origin + Vector2(0, 55)
	intent.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(intent)
	_intent_labels.append(intent)


# Shows what each enemy will do next, so the player can plan (Block, Rest...).
func _update_intents() -> void:
	for i in enemies.size():
		if enemies[i].is_defeated():
			_intent_labels[i].text = "Defeated"
			_intent_labels[i].modulate = Color(1, 1, 1, 0.5)
			_name_labels[i].modulate = Color(1, 1, 1, 0.5)
		else:
			_intent_labels[i].text = "Next: %s" % enemies[i].next_move.intent_text()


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


# Puts a row of buff icons at the given position (just under a HP bar).
func _add_buff_bar(x: float, bottom: float, fighter: Character) -> void:
	var buffs := BuffBar.new()
	add_child(buffs)
	buffs.position = Vector2(x, bottom + 3)
	buffs.bind(fighter)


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


# "Target:" buttons, only when there is more than one enemy.
func _build_target_row() -> void:
	if enemies.size() < 2:
		return
	var row := HBoxContainer.new()
	row.position = Vector2(7, 330)
	row.add_theme_constant_override("separation", 6)
	add_child(row)

	var title := Label.new()
	title.text = "Target:"
	row.add_child(title)

	var group := ButtonGroup.new()
	for enemy in enemies:
		var button := Button.new()
		button.text = enemy.display_name
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_select_target.bind(enemy))
		row.add_child(button)
		_target_buttons.append(button)
	_refresh_targets()


func _select_target(enemy: Enemy) -> void:
	_target = enemy
	_refresh_targets()


# Keeps the target valid (a defeated enemy can't be targeted) and the buttons in sync.
func _refresh_targets() -> void:
	if _target.is_defeated():
		for enemy in enemies:
			if not enemy.is_defeated():
				_target = enemy
				break
	for i in _target_buttons.size():
		_target_buttons[i].disabled = enemies[i].is_defeated()
		_target_buttons[i].set_pressed_no_signal(enemies[i] == _target)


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

	label.text = move.perform(student, _target)

	# Beating the main enemy ends the fight (any guards back off).
	if enemies[0].is_defeated():
		_update_intents()
		_end_battle(true)
		return

	_refresh_targets()
	_update_intents()

	# End of the player's turn: turn effects and cooldowns count down.
	student.end_turn()
	for m in moves:
		m.tick_cooldown()
	_set_player_turn(false)
	_enemy_index = 0
	timer.start(1.0)


# --- Moves picked on the battle wheel (combatUI.gd) ------------------------------

## One of the student's unlocked moves, found by name. null = not unlocked yet.
func find_move(move_name: String) -> Move:
	for m in moves:
		if m.display_name == move_name:
			return m
	return null


## Uses a move by name. If it can't be used (locked, recharging, already used),
## the reason is shown and the player keeps their turn. Returns true if it was used.
func try_move(move_name: String) -> bool:
	if not _player_turn or _battle_over:
		return false
	var move := find_move(move_name)
	if move == null:
		label.text = "%s unlocks at Level %d." % [move_name, Student.unlock_level(move_name)]
		return false
	var reason := move.blocked_reason(student)
	if reason != "":
		label.text = reason
		return false
	_on_move_pressed(move)
	return true


# --- Enemy turns: one enemy per timer tick, then it is the player's turn ---------

# Index of the next enemy that can still act this round, or -1 if everyone has acted.
func _next_actor() -> int:
	for i in range(_enemy_index, enemies.size()):
		if not enemies[i].is_defeated():
			return i
	return -1


func _on_enemy_step() -> void:
	if _battle_over:
		return

	var index := _next_actor()
	if index == -1:
		_set_player_turn(true)
		return

	var enemy := enemies[index]
	label.text = enemy.take_turn(student)

	if student.is_defeated():
		_end_battle(false)
		return

	enemy.end_turn()
	_update_intents()
	_enemy_index = index + 1
	if _next_actor() == -1:
		_set_player_turn(true)
	else:
		timer.start(1.0)


# --- Debug buttons (hidden until the ` key turns debug mode on) -------------------

func _add_debug_buttons() -> void:
	_debug_row = HBoxContainer.new()
	var row := _debug_row
	row.position = Vector2(7, 292)
	row.add_theme_constant_override("separation", 6)
	row.visible = GameState.debug_mode
	add_child(row)

	var power := Button.new()
	power.text = "debug +1000"
	power.tooltip_text = "Free action: your attack +1000, every enemy's attack -1000."
	power.pressed.connect(_on_debug_power)
	row.add_child(power)

	var unlock := Button.new()
	unlock.text = "debug unlock moves"
	unlock.tooltip_text = "Free action: show every move, whatever your level."
	unlock.pressed.connect(_on_debug_unlock)
	row.add_child(unlock)

	_debug_buttons = [power, unlock]
	_refresh_buttons()


func _on_debug_mode_changed(enabled: bool) -> void:
	_debug_row.visible = enabled


func _on_debug_power() -> void:
	if not _player_turn or _battle_over:
		return
	student.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, 1000, -1, false, "Debug"))
	for enemy in enemies:
		enemy.add_effect(StatusEffect.new(StatusEffect.Kind.ATTACK_DAMAGE, -1000, -1, false, "Debug"))
	label.text = "DEBUG: your attack +1000, enemy attacks -1000. Your turn continues."


func _on_debug_unlock() -> void:
	if not _player_turn or _battle_over:
		return
	_debug_unlock_all = true
	_rebuild_moves()
	label.text = "DEBUG: all moves unlocked. Your turn continues."


# --- End of battle ---------------------------------------------------------------

func _end_battle(won: bool) -> void:
	# A killing lightning strike plays first, then the defeat starts.
	var lightning = get_node_or_null("Combat_Lightning")
	if lightning and lightning.is_playing():
		await lightning.finished
	_battle_over = true
	_refresh_buttons()
	if won:
		label.text = "%s gives in. You win!" % enemies[0].display_name
	else:
		label.text = "You collapsed. Game over."
	# Short pause so the result can be read, then GameState decides where to go next.
	await get_tree().create_timer(2.0).timeout
	var transition_out := get_node_or_null("Combat_TransitionOut")
	if transition_out:
		await transition_out.play()
	GameState.finish_battle(won)
