class_name Secretary
extends NPC
## Department secretary: knows where each professor or coordinator can be found.
## Appears only once per game (the scene handles that with GameState.has_seen()).

var _locations := {}  # person name -> room


func _init() -> void:
	super("Secretary")


func register_person(person: String, room: String) -> void:
	_locations[person] = room


func where_is(person: String) -> String:
	if _locations.has(person):
		return "%s is in %s." % [person, _locations[person]]
	return "I don't know where %s is." % person


func interact(_student: Student) -> Array:
	if _locations.is_empty():
		return _say("Nobody is on the schedule today.")
	var lines: Array = [_line("Looking for someone, {player}? Let me check the schedule.")]
	for person in _locations:
		lines.append(_line(where_is(person)))
	return lines
