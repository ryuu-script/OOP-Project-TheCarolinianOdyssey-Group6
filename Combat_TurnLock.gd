class_name CombatTurnLock
extends Node
## Locks the selector wheel and the submenu while it is NOT your turn,
## and dims the wheel a little until your turn starts.
##
## How it works: it only watches control.gd's _player_turn and _battle_over
## (control.gd is not changed). While it isn't your turn it swallows the
## wheel / submenu keys before anything else sees them, so:
##  - the wheel can't turn (and its select sound doesn't play)
##  - Enter can't open the submenu (and the confirm sound doesn't play)
## It never touches the wheel's or submenu's input_enabled, so it can't
## fight with Combat_Submenu or Combat_TargetSelect, which use that.
 
 
# ---------------------------------------------------------------- Links
@export_group("Links")
## Optional. Found automatically if left empty.
@export var symbol_node: CombatSymbol
## Optional. Found automatically if left empty.
@export var submenu: CombatSubmenu
 
 
# ---------------------------------------------------------------- Lock
@export_group("Lock")
## Turn the whole lock on/off (handy for testing).
@export var lock_enabled := true
## Also lock everything once the battle is over.
@export var lock_when_battle_over := true
 
 
# ---------------------------------------------------------------- Dim
@export_group("Dim")
## How much darker the wheel gets when it's not your turn.
## 0 = no dimming, 1 = fully black. 0.35 = slightly dim.
@export_range(0.0, 1.0, 0.01) var dim_amount := 0.35
## Also make the wheel a bit see-through while dimmed. 0 = off.
@export_range(0.0, 1.0, 0.01) var dim_transparency := 0.0
## Seconds the fade takes (both ways).
@export_range(0.0, 2.0, 0.01, "suffix:s") var fade_time := 0.25
 
 
var _root   # the battle root (control.gd)
var _locked := true
var _tween: Tween
var _block_actions: Array[StringName] = []
 
 
func _ready() -> void:
	_root = get_parent()
	if not ("_player_turn" in _root):
		push_warning("CombatTurnLock: put me directly under the battle root (the node with control.gd)")
		set_process(false)
		set_process_input(false)
		return
 
	for n in _root.get_children():
		if symbol_node == null and n is CombatSymbol:
			symbol_node = n
		if submenu == null and n is CombatSubmenu:
			submenu = n
	if symbol_node == null:
		push_warning("CombatTurnLock: no CombatSymbol (wheel) found")
 
	# every key the wheel and submenu listen to
	for a in [&"ui_up", &"ui_down", &"ui_accept"]:
		_add_action(a)
	if symbol_node:
		_add_action(symbol_node.action_right)
		_add_action(symbol_node.action_left)
	if submenu:
		_add_action(submenu.action_confirm)
		_add_action(submenu.action_up)
		_add_action(submenu.action_down)
 
	# start dimmed straight away (enemies go first), no fade
	_locked = _should_lock()
	_apply_dim(_locked, true)
 
 
func _add_action(a: StringName) -> void:
	if a != &"" and not _block_actions.has(a):
		_block_actions.append(a)
 
 
func _should_lock() -> bool:
	if not lock_enabled:
		return false
	if lock_when_battle_over and _root._battle_over:
		return true
	return not _root._player_turn
 
 
func _process(_delta: float) -> void:
	var now := _should_lock()
	if now != _locked:
		_locked = now
		_apply_dim(_locked, false)
 
 
# _input runs before every _unhandled_input in the scene,
# so the wheel, submenu and target select never see these keys.
func _input(event: InputEvent) -> void:
	if not _locked:
		return
	for a in _block_actions:
		if InputMap.has_action(a) and event.is_action(a):
			get_viewport().set_input_as_handled()
			return
	# the submenu's back key (Shift)
	if submenu and event is InputEventKey and event.keycode == submenu.back_key:
		get_viewport().set_input_as_handled()
 
 
func _apply_dim(dim: bool, instant: bool) -> void:
	if symbol_node == null or symbol_node.symbol == null:
		# the wheel builds its picture in its own _ready; try again next frame
		await get_tree().process_frame
		if symbol_node == null or symbol_node.symbol == null:
			return
	var b := 1.0 - dim_amount if dim else 1.0
	var a := 1.0 - dim_transparency if dim else 1.0
	var target := Color(b, b, b, a)
	# only the wheel picture is dimmed, not Combat_EnemyBar (a child of Combat_Symbol)
	var pic: CanvasItem = symbol_node.symbol
	if _tween and _tween.is_valid():
		_tween.kill()
	if instant or fade_time <= 0.0:
		pic.modulate = target
		return
	_tween = create_tween()
	_tween.tween_property(pic, "modulate", target, fade_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 
