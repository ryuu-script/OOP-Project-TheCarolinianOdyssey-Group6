extends Node
## Keyboard controls. Add this file as an Autoload named "Controls".
## WASD + arrow keys to move, Enter to interact/select. Works in battle too.

const CONTROLS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_ENTER, KEY_KP_ENTER],
}

const UI_MIRROR := {
	"move_left": "ui_left",
	"move_right": "ui_right",
	"move_up": "ui_up",
	"move_down": "ui_down",
	"interact": "ui_accept",
}


func _ready() -> void:
	_register_controls()


func _register_controls() -> void:
	for action in CONTROLS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in CONTROLS[action]:
			_add_key(action, key)
			if UI_MIRROR.has(action):
				_add_key(UI_MIRROR[action], key)


func _add_key(action: StringName, key: int) -> void:
	if _action_has_key(action, key):
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _action_has_key(action: StringName, key: int) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev.physical_keycode == key or ev.keycode == key):
			return true
	return false
