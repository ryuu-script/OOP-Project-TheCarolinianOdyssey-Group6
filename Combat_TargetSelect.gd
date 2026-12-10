class_name CombatTargetSelect
extends Control
## Dean fight: after you pick an attack in the submenu, you choose who to hit.
##  - Up / Down (W / S, arrows) cycles the enemies that are still standing: Dean, Guard A, Guard B
##  - the enemy HP box in the top right swaps to the highlighted enemy (each keeps its own HP)
##  - Enter attacks that enemy, Shift goes back to the attack list
## Fights with only one enemy (or once both guards are down) skip this step.
##
## HOW TO USE: add a Control node as the LAST child of the battle root and attach this script.
## No other script needs changes: it catches the Enter in the submenu, lets you pick the
## target, then sends the submenu's normal option_chosen signal (so Combat_UI runs the move).

@export var submenu: CombatSubmenu            # leave empty: found by itself
@export var enemy_bar: CombatEnemyBar         # leave empty: found by itself

@export_group("Input")
@export var action_up := &"ui_up"
@export var action_down := &"ui_down"
@export var action_confirm := &"ui_accept"    # Enter
@export var back_key := KEY_SHIFT             # back to the attack list

@export_group("HP box")
## The HP box glows on and off while you are choosing.
@export var pulse_box := true
@export_range(0.0, 1.0, 0.01) var pulse_strength := 0.35
@export var pulse_speed := 6.0
## After you attack a guard, the box keeps showing that guard this many seconds
## (so you see their HP drop), then goes back to the Dean.
@export_range(0.0, 10.0, 0.1, "suffix:s") var show_target_after_hit := 1.5

@export_group("HP box swap animation")
## The HP box rolls like a carousel when it swaps to another enemy:
## the old one rolls away and the new one rolls in from the other side.
@export var roll_animation := true
@export_range(0.05, 1.0, 0.01, "suffix:s") var roll_time := 0.25
## How far (px) the box travels while rolling. HIGHER = bigger roll.
@export var roll_distance := 40.0
## How flat the box gets at the edge of the roll (1 = no squash, 0.2 = very flat).
@export_range(0.1, 1.0, 0.05) var roll_squash := 0.4

@export_group("Dean box color")
## Inner color of the HP box while it shows the Dean (Dean fight only).
## The guards keep the box's normal Panel Color.
@export var use_dean_panel_color := true
@export var dean_panel_color := Color(0.35, 0.06, 0.1, 0.9)
## On = the "Next:" panel under the box gets the Dean color too.
@export var color_intent_panel_too := false

@export_group("Text")
## Typed in the bottom text box when the target step opens. Empty = leave the text alone.
@export var prompt_text := "Who do you want to attack?"
@export var show_hint := true
@export var hint_text := "Up/Down: choose target    Enter: attack    Shift: back"
@export var hint_font_size := 18
@export var hint_color := Color(1, 1, 1, 0.85)
## Hint position: under the HP box, right aligned. x + right / - left, y + down / - up
@export var hint_offset := Vector2(-24, 44)

@export_group("Old UI")
## Hides the old grey bars, names and "Target:" buttons the battle script makes for the guards.
@export var hide_side_panel := true

var picking := false

var _root
var _hover := 0           # enemy index highlighted right now
var _shown_index := 0     # enemy index the HP box shows
## The enemy the box is turning to (Combat_Guards' carousel follows this).
var focus_index := 0
var _roll := 0.0          # -1..1, 0 = box in place
var _roll_tween: Tween
var _base_offset := Vector2.ZERO
var _intent_panel   # CombatIntentPanel, if the scene has one
var _normal_panel_color := Color.BLACK
var _normal_intent_color := Color.BLACK
var _item := 0            # submenu item that was picked
var _hold := 0.0
var _t := 0.0
var _bars: Array[ProgressBar] = []   # one per enemy, the HP box reads these
var _hint: Label
var _ui   # CombatUI (combatUI.gd): says which submenu items need a target


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 100    # runs after the HP box each frame, so the name we set wins
	_root = get_parent()

	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	_hint.add_theme_font_size_override("font_size", hint_font_size)
	_hint.add_theme_color_override("font_color", hint_color)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	add_child(_hint)

	await _root.ready
	if submenu == null:
		submenu = _find(_root, "CombatSubmenu")
	if enemy_bar == null:
		enemy_bar = _find(_root, "CombatEnemyBar")
	if submenu == null:
		push_warning("CombatTargetSelect: no CombatSubmenu found, target select is off")
	if enemy_bar == null:
		push_warning("CombatTargetSelect: no CombatEnemyBar found, the HP box won't swap")
	else:
		_base_offset = enemy_bar.offset
		if enemy_bar.font:
			_hint.add_theme_font_override("font", enemy_bar.font)
	_intent_panel = _find(_root, "CombatIntentPanel")
	_ui = _find(_root, "CombatUI")
	if enemy_bar:
		_normal_panel_color = enemy_bar.panel_color
	if _intent_panel:
		_normal_intent_color = _intent_panel.panel_color

	# one HP bar per enemy. The main enemy keeps the scene's bar, the others get a hidden copy.
	var enemies: Array = _root.enemies
	for i in enemies.size():
		if i == 0:
			_bars.append(_root.teacher_bar)
		else:
			var bar := ProgressBar.new()
			bar.visible = false
			add_child(bar)
			_root._bind_bar(bar, enemies[i])
			_bars.append(bar)

	if hide_side_panel and enemies.size() > 1:
		_hide_old_side_panel()


# Finds the first node of the given class anywhere under `node`.
func _find(node: Node, cls: String) -> Node:
	for c in node.get_children():
		var s = c.get_script()
		if s and s.get_global_name() == cls:
			return c
		var found := _find(c, cls)
		if found:
			return found
	return null


func _hide_old_side_panel() -> void:
	for i in range(1, _root._name_labels.size()):
		_root._name_labels[i].visible = false
		_root._intent_labels[i].visible = false
	if not _root._target_buttons.is_empty():
		_root._target_buttons[0].get_parent().visible = false   # the "Target:" row
	var buff_bars := 0
	for c in _root.get_children():
		if c is ProgressBar and c != _root.student_bar and c != _root.teacher_bar:
			c.visible = false
		elif c is BuffBar:
			buff_bars += 1
			if buff_bars > 2:   # 1st = student, 2nd = main enemy, the rest = guards
				c.visible = false


# --- When is the target step needed ---------------------------------------------

func _alive() -> Array[int]:
	var list: Array[int] = []
	for i in _root.enemies.size():
		if not _root.enemies[i].is_defeated():
			list.append(i)
	return list


func _needed() -> bool:
	return _root._player_turn and not _root._battle_over and _alive().size() > 1


# --- Input ----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _root == null or submenu == null:
		return

	if picking:
		if event.is_action_pressed(action_up):
			_step(-1)
		elif event.is_action_pressed(action_down):
			_step(1)
		elif event.is_action_pressed(action_confirm):
			_confirm()
		elif event is InputEventKey and event.pressed and not event.echo \
				and event.keycode == back_key:
			_back()
		get_viewport().set_input_as_handled()   # nothing else reacts while choosing
		return

	# Catch the Enter that picks an attack in the submenu, before the submenu sees it.
	# Focus (or a locked / recharging attack) needs no target, so it skips this step.
	if submenu.is_open and event.is_action_pressed(submenu.action_confirm) and _needed() \
			and (_ui == null or _ui.needs_target(submenu.selected)):
		get_viewport().set_input_as_handled()
		_start()


func _start() -> void:
	picking = true
	_item = submenu.selected
	if submenu.sound_on_confirm:
		submenu._play_sound(submenu.confirm_sound)
	submenu.close()
	_lock_wheel(true)

	# start on the last target if it is still standing, otherwise the first one standing
	var alive := _alive()
	_hover = _root.enemies.find(_root._target)
	if not alive.has(_hover):
		_hover = alive[0]
	_show(_hover)
	if prompt_text != "":
		_root.label.text = prompt_text


func _step(dir: int) -> void:
	var alive := _alive()
	var pos := alive.find(_hover)
	_hover = alive[posmod(pos + dir, alive.size())]
	_show(_hover)
	if submenu.sound_on_submenu:
		submenu._play_select()


func _confirm() -> void:
	picking = false
	_lock_wheel(false)
	if submenu.sound_on_confirm:
		submenu._play_sound(submenu.confirm_sound)
	_root._select_target(_root.enemies[_hover])
	_hold = show_target_after_hit
	# same signal the submenu sends, so Combat_UI runs the move as usual
	submenu.item_selected.emit(_item)
	submenu.option_chosen.emit(submenu.attack_slot, _item)


func _back() -> void:
	picking = false
	if submenu.sound_on_back:
		submenu._play_sound(submenu.back_sound)
	_show(0)
	submenu.open()               # locks the wheel again
	submenu.selected = _item     # stay on the attack you had picked
	submenu._refresh()


func _lock_wheel(locked: bool) -> void:
	if submenu.symbol:
		submenu.symbol.input_enabled = not locked


# --- HP box swap ----------------------------------------------------------------

# Turns the HP box to another enemy, with the carousel roll.
func _show(index: int) -> void:
	if index == focus_index:
		return
	var n: int = _root.enemies.size()
	var d := posmod(index - focus_index, n)
	var dir := 1 if d <= n / 2 else -1   # the short way round, same as the sprite carousel
	focus_index = index
	if not roll_animation or enemy_bar == null:
		_swap(index)
		return
	if _roll_tween and _roll_tween.is_valid():
		_roll_tween.kill()
	var half := roll_time / 2.0
	_roll_tween = create_tween()
	# old box rolls away (down key: up and out), then the new one rolls in from the other side
	_roll_tween.tween_method(_set_roll, _roll, -float(dir), half) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_roll_tween.tween_callback(_swap.bind(index))
	_roll_tween.tween_method(_set_roll, float(dir), 0.0, half) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_roll(v: float) -> void:
	_roll = v
	enemy_bar.offset = _base_offset + Vector2(0.0, v * roll_distance)


# Puts the new enemy's HP, name and "Next:" text in the box.
func _swap(index: int) -> void:
	_shown_index = index
	if enemy_bar == null or enemy_bar._bar == null or index >= _bars.size():
		return
	var bar := _bars[index]
	enemy_bar._bar = bar
	# jump straight to this enemy's HP instead of draining from the last one
	enemy_bar._shown = clampf(bar.value / maxf(bar.max_value, 1.0), 0.0, 1.0)
	if index == 0:
		_root._update_intents()   # puts the Dean's "Next: ..." text back


func _process(delta: float) -> void:
	if _root == null or enemy_bar == null or _bars.is_empty():
		return
	_t += delta

	# after an attack, go back to the main enemy once the hold time is over
	if not picking and _shown_index != 0:
		_hold -= delta
		if _hold <= 0.0:
			_show(0)

	if _shown_index != 0:
		var enemy = _root.enemies[_shown_index]
		enemy_bar._name_label.text = enemy.display_name
		if not _root._intent_labels.is_empty():
			var text := "Defeated" if enemy.is_defeated() else "Next: %s" % enemy.next_move.intent_text()
			_root._intent_labels[0].text = text

	# Dean color while the box shows the Dean (only when there are guards)
	if _root.enemies.size() > 1:
		var dean_shown := use_dean_panel_color and _shown_index == 0
		enemy_bar.panel_color = dean_panel_color if dean_shown else _normal_panel_color
		if _intent_panel:
			var tint_panel := dean_shown and color_intent_panel_too
			_intent_panel.panel_color = dean_panel_color if tint_panel else _normal_intent_color

	var k := 1.0
	if picking and pulse_box:
		k = 1.0 + pulse_strength * (0.5 + 0.5 * sin(_t * pulse_speed))
	var a := 1.0 - absf(_roll)
	enemy_bar.modulate = Color(k, k, k, a)
	# squash the box flat at the edge of the roll, around its own middle
	var box_h: float = enemy_bar.name_height + enemy_bar.bar_height + enemy_bar.padding
	enemy_bar.pivot_offset = Vector2(0.0, enemy_bar._origin.y + box_h / 2.0)
	enemy_bar.scale = Vector2(1.0, lerpf(1.0, roll_squash, absf(_roll)))
	# the "Next:" panel and text roll along
	if _intent_panel:
		_intent_panel.modulate.a = a
	if not _root._intent_labels.is_empty():
		_root._intent_labels[0].modulate.a = a

	_hint.visible = picking and show_hint
	if _hint.visible:
		_hint.text = hint_text
		var vp := get_viewport_rect().size
		# minus the roll, so the hint stays still while the box rolls
		var roll_y: float = enemy_bar.offset.y - _base_offset.y
		var box_bottom: float = enemy_bar._origin.y - roll_y + enemy_bar.name_height \
				+ enemy_bar.bar_height + enemy_bar.padding
		var w := _hint.get_minimum_size().x
		_hint.position = Vector2(vp.x - w, box_bottom) + hint_offset
