class_name CombatUI
extends Node
## Connects the battle wheel (Combat_Symbol + Combat_Submenu) to the student's moves.
##   Wheel slot 0 = Attack -> submenu: Normal Attack / Heavy Attack / Focus
##   Wheel slot 1 = Rest
##   Wheel slot 2 = Defend
## Moves are looked up by name in control.gd (try_move), so it doesn't matter which
## moves are unlocked yet or in what order they sit in the list. A locked, recharging
## or used-up move shows why in the battle text and the player keeps their turn.

@export var submenu: CombatSubmenu

@export_group("Moves (names from student.gd)")
## The move each submenu item uses, in the same order as the submenu's Items.
@export var attack_items: Array[String] = ["Attack", "Heavy Strike", "Focus"]
@export var rest_slot := 1
@export var rest_move := "Rest"
@export var defend_slot := 2
@export var defend_move := "Block"
## Adds "(Lv 2)", "(cd 2)" or "(used)" after submenu items that can't be used right now.
@export var show_move_status := true

@export_group("Start")
@export var hide_move_row := true    # hide the game's own move buttons
@export var combat_start_delay := 3.0   # seconds before combat starts. SET THIS TO YOUR ANIMATION LENGTH

var _root
var _text: CombatText
var _base_items: Array[String] = []   # the submenu's item names without the status text


func _ready() -> void:
	_root = get_parent()
	if submenu == null:
		submenu = _find_submenu(get_tree().current_scene)
	if submenu == null:
		push_warning("No CombatSubmenu found")
		return
	_base_items.assign(submenu.items)
	submenu.option_chosen.connect(_on_option_chosen)
	submenu.opened.connect(_refresh_menu)

	await _root.ready
	for c in _root.get_children():
		if c is CombatText:
			_text = c
	if _text:
		_text.hold()
	_root.timer.stop()
	print("[UI] stopped timer, waiting ", combat_start_delay, "s")
	if hide_move_row:
		_root._move_row.visible = false

	await get_tree().create_timer(combat_start_delay).timeout
	if _text:
		_text.release()   # "Sir Khent challenges you!" starts typing now
	print("[UI] starting enemy turn now")
	_root.timer.start(1.0)
	_root.timer.stop()
	print("[UI] stopped timer, waiting ", combat_start_delay, "s")
	if hide_move_row:
		_root._move_row.visible = false

	await get_tree().create_timer(combat_start_delay).timeout
	print("[UI] starting enemy turn now")
	_root.timer.start(1.0)


func _find_submenu(node: Node) -> CombatSubmenu:
	if node is CombatSubmenu:
		return node
	for c in node.get_children():
		var found := _find_submenu(c)
		if found:
			return found
	return null


func _on_option_chosen(slot: int, item: int) -> void:
	if slot == submenu.attack_slot:
		if item >= 0 and item < attack_items.size():
			_root.try_move(attack_items[item])   # Normal / Heavy / Focus
	elif slot == rest_slot:
		_root.try_move(rest_move)
	elif slot == defend_slot:
		_root.try_move(defend_move)


## Combat_TargetSelect asks this before "Who do you want to attack?" in the Dean fight:
## only an attack that can be used right now needs a target.
func needs_target(item: int) -> bool:
	if item < 0 or item >= attack_items.size():
		return false
	var move: Move = _root.find_move(attack_items[item])
	return move != null and move.is_ready() and move.targets_enemy()


# Puts each move's status after its name when the submenu opens.
func _refresh_menu() -> void:
	if not show_move_status or _root == null or not _root.is_node_ready():
		return
	var list: Array[String] = []
	for i in _base_items.size():
		var text := _base_items[i]
		if i < attack_items.size():
			text += _status(attack_items[i])
		list.append(text)
	if list != submenu.items:
		submenu.items = list


func _status(move_name: String) -> String:
	var move: Move = _root.find_move(move_name)
	if move == null:
		return " (Lv %d)" % Student.unlock_level(move_name)
	if move.cooldown_left() > 0:
		return " (cd %d)" % move.cooldown_left()
	if not move.is_ready():
		return " (used)"
	return ""
