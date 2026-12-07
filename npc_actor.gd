extends Area2D
## Puts any NPC into a room. Click on it to talk.
## Drop npc_actor.tscn into a room and pick the kind in the Inspector.
##
## This scene is the "view"; the NPC subclasses (CafeteriaStaff, SecurityGuard, ...)
## hold the behaviour. The scene never cares which kind it has: it just calls
## interact() on whatever NPC it built, which is polymorphism.
##
## Kind "Person" is a simple talking NPC: set its name, sprite, lines and (optionally)
## a quest key here in the Inspector.

## COURSE_COORDINATOR becomes the IT, CS or IS coordinator, whichever course the player picked.
enum Kind { CAFETERIA, SECURITY_GUARD, SECRETARY, IT_COORDINATOR, CS_COORDINATOR, IS_COORDINATOR, COURSE_COORDINATOR, PERSON, SAM }

## These kinds appear only once per game (they leave once they are done with you).
const ALWAYS_ONCE := [Kind.IT_COORDINATOR, Kind.CS_COORDINATOR, Kind.IS_COORDINATOR, Kind.COURSE_COORDINATOR]
const SPRITES := {
	Kind.CAFETERIA: "res://assets/characters/cafeteria/png/shopkeeper.png",
	Kind.SECURITY_GUARD: "res://assets/characters/staff/png/security_guard.png",
	Kind.SECRETARY: "res://assets/characters/staff/png/secretary.png",
	Kind.IT_COORDINATOR: "res://assets/characters/staff/png/coordinator_it.png",
	Kind.CS_COORDINATOR: "res://assets/characters/staff/png/coordinator_cs.png",
	Kind.IS_COORDINATOR: "res://assets/characters/staff/png/coordinator_is.png",
	Kind.SAM: "res://assets/characters/student/png/npc_sam.png",
}
const COORDINATOR_SPRITES := {
	"IT": "res://assets/characters/staff/png/coordinator_it.png",
	"CS": "res://assets/characters/staff/png/coordinator_cs.png",
	"IS": "res://assets/characters/staff/png/coordinator_is.png",
}

@export_enum("Cafeteria", "Security Guard", "Secretary", "IT Coordinator", "CS Coordinator", "IS Coordinator", "Course Coordinator", "Person", "Sam") var kind := 0
## Leave empty to use the NPC's default name. Required for kind "Person".
@export var display_name := ""
## Leave empty to use the character's sprite as the dialogue portrait.
@export_file("*.png") var portrait_path := ""
## Make any NPC vanish after its first conversation. Coordinators always do.
@export var once_per_game := false
## Only appear from this arc on (e.g. Sam appears from Arc 2).
@export var appears_from_arc := 1

@export_group("Person")
## Sprite sheet for kind "Person" (2 frames side by side, like the professors).
@export_file("*.png") var sprite_path := ""
## What a "Person" says, one line per entry. {player} and {course} work here.
@export var lines: Array[String] = []
## Reported to the quest list after talking, e.g. "library_clearance". Leave empty for none.
@export var quest_key := ""

@onready var label: Label = $Label
@onready var sprite: CharacterSprite = $Sprite2D

var _npc: NPC
var _busy := false


func _ready() -> void:
	if GameState.arc < appears_from_arc:
		queue_free()
		return
	if _is_once() and GameState.has_seen(_seen_key()):
		queue_free()
		return
	_npc = _make_npc()
	if display_name != "":
		_npc.display_name = display_name
	var sheet := _sheet()
	# No portrait set: use the character's sprite in the dialogue box.
	_npc.portrait_path = portrait_path if portrait_path != "" else sheet
	label.text = _npc.display_name
	sprite.show_sheet(sheet)


# Called by the player (character_body_2d.gd) when they click on this area.
func interact() -> void:
	if _busy or Dialogue.is_active:
		return
	_busy = true
	await Dialogue.play(_npc.interact(GameState.student))
	var key := _npc.get_quest_key()
	if key != "":
		GameState.quest_event("talk", key)
	var leaving := _is_once() and _npc.is_finished()
	if leaving:
		GameState.mark_seen(_seen_key())
	if _npc.should_eject():
		GameState.take_action()
		get_tree().change_scene_to_file(GameState.CAMPUS_SCENE)
		return
	_busy = false
	if leaving:
		queue_free()


func _is_once() -> bool:
	return once_per_game or kind in ALWAYS_ONCE


func _seen_key() -> String:
	if kind == Kind.PERSON:
		return "npc_person_%s" % display_name
	return "npc_%d" % kind


func _sheet() -> String:
	if kind == Kind.PERSON:
		return sprite_path
	if kind == Kind.COURSE_COORDINATOR:
		return COORDINATOR_SPRITES.get(GameState.course, "")
	return SPRITES.get(kind, "")


## The cafeteria and secretary live in GameState so their state (rolls left)
## survives leaving the room. Everyone else is created fresh.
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
		Kind.PERSON:
			return Townsperson.new(display_name if display_name != "" else "Student", lines, quest_key)
		Kind.SAM:
			return SamNPC.new()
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
