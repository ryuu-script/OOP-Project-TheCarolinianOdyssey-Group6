extends Area2D
## Puts any NPC into a room. Click on it to talk.
## Drop npc_actor.tscn into a room and pick the kind in the Inspector.
##
## This scene is the "view"; the NPC subclasses (CafeteriaStaff, SecurityGuard, ...)
## hold the behaviour. The scene never cares which kind it has: it just calls
## interact() on whatever NPC it built, which is polymorphism.

## COURSE_COORDINATOR becomes the IT, CS or IS coordinator, whichever course the player picked.
enum Kind { CAFETERIA, SECURITY_GUARD, SECRETARY, IT_COORDINATOR, CS_COORDINATOR, IS_COORDINATOR, COURSE_COORDINATOR }

## These kinds appear only once per game, whatever once_per_game says.
const ALWAYS_ONCE := [Kind.SECRETARY, Kind.IT_COORDINATOR, Kind.CS_COORDINATOR, Kind.IS_COORDINATOR, Kind.COURSE_COORDINATOR]
## Sprite sheets for the kinds that have art. The others keep a tinted placeholder.
const SPRITES := {
	Kind.CAFETERIA: "res://assets/characters/cafeteria/png/shopkeeper.png",
}
const TINTS := {
	Kind.CAFETERIA: Color(1.0, 0.7, 0.3),
	Kind.SECURITY_GUARD: Color(0.4, 0.5, 1.0),
	Kind.SECRETARY: Color(1.0, 0.6, 0.8),
	Kind.IT_COORDINATOR: Color(0.4, 1.0, 0.6),
	Kind.CS_COORDINATOR: Color(0.4, 0.9, 1.0),
	Kind.IS_COORDINATOR: Color(0.9, 0.5, 1.0),
	Kind.COURSE_COORDINATOR: Color(1.0, 1.0, 0.5),
}

@export_enum("Cafeteria", "Security Guard", "Secretary", "IT Coordinator", "CS Coordinator", "IS Coordinator", "Course Coordinator") var kind := 0
## Leave empty to use the NPC's default name.
@export var display_name := ""
@export_file("*.png") var portrait_path := ""
## Make any NPC vanish after its first conversation. Secretary and coordinators always do.
@export var once_per_game := false

@onready var label: Label = $Label
@onready var sprite: CharacterSprite = $Sprite2D

var _npc: NPC
var _busy := false


func _ready() -> void:
	if _is_once() and GameState.has_seen(_seen_key()):
		queue_free()
		return
	_npc = _make_npc()
	if display_name != "":
		_npc.display_name = display_name
	var sheet: String = SPRITES.get(kind, "")
	# No portrait set: use the character's sprite in the dialogue box.
	_npc.portrait_path = portrait_path if portrait_path != "" else sheet
	label.text = _npc.display_name
	if not sprite.show_sheet(sheet):
		sprite.modulate = TINTS[kind]


# Called by the player (character_body_2d.gd) when they click on this area.
func interact() -> void:
	if _busy or Dialogue.is_active:
		return
	_busy = true
	await Dialogue.play(_npc.interact(GameState.student))
	if _is_once():
		GameState.mark_seen(_seen_key())
	if _npc.finishes_arc():
		GameState.complete_arc()
		return
	if _npc.should_eject():
		GameState.take_action()
		get_tree().change_scene_to_file(GameState.CAMPUS_SCENE)
		return
	_busy = false
	if _is_once():
		queue_free()


func _is_once() -> bool:
	return once_per_game or kind in ALWAYS_ONCE


func _seen_key() -> String:
	return "npc_%d" % kind


## The cafeteria and secretary live in GameState so their state (rolls left,
## who they know) survives leaving the room. Everyone else is created fresh.
func _make_npc() -> NPC:
	match kind:
		Kind.CAFETERIA:
			return GameState.cafeteria
		Kind.SECRETARY:
			return GameState.secretary
		Kind.IT_COORDINATOR:
			return ITCoordinator.new()
		Kind.CS_COORDINATOR:
			return CSCoordinator.new()
		Kind.IS_COORDINATOR:
			return ISCoordinator.new()
		Kind.COURSE_COORDINATOR:
			return _coordinator_for(GameState.course)
		_:
			return SecurityGuard.new()


func _coordinator_for(course: String) -> Coordinator:
	match course:
		"CS":
			return CSCoordinator.new()
		"IS":
			return ISCoordinator.new()
		_:
			return ITCoordinator.new()
