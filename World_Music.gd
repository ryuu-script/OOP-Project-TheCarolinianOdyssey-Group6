extends Node
## Game world music. Add this script as an Autoload named WorldMusic
## (Project > Project Settings > Globals > Autoload). No scene or node needed.
##
## It loops lobby_1.mp3 in every room and keeps playing across room changes
## without restarting. When a battle opens it fades out. After the battle,
## it waits until the win fanfare or defeat sound has finished, then fades back
## in from where it left off.
 
## Where lobby_1.mp3 is. To check: right-click the file in the FileSystem dock
## > Copy Path, and paste it between the quotes.
const MUSIC_PATH := "res://lobby_1.mp3"
 
const VOLUME_DB := 0.0  # loudness of the world music (try -6.0 if it is too loud)
const FADE_OUT_TIME := 0.5  # seconds to fade out when a battle starts
const FADE_IN_TIME := 1.5  # seconds to fade back in after a battle
const SILENT_DB := -40.0
 
var _player: AudioStreamPlayer
var _tween: Tween
var _paused_at := 0.0
var _in_battle := false
var _waiting_to_resume := false
 
 
func _ready() -> void:
	# Keep the music going even if the game is paused (for example during dialogue).
	process_mode = Node.PROCESS_MODE_ALWAYS
 
	_player = AudioStreamPlayer.new()
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
 
	var stream: AudioStream = load(MUSIC_PATH)
	if stream == null:
		push_warning("WorldMusic: could not find " + MUSIC_PATH + ". Check MUSIC_PATH in World_Music.gd.")
		return
	# Copy it and turn looping on here, so you do not need to touch import settings.
	var looped := stream.duplicate()
	if "loop" in looped:
		looped.loop = true
	_player.stream = looped
	_player.volume_db = VOLUME_DB
 
	# Wait one frame so the first scene is loaded, then start (unless it is a battle).
	await get_tree().process_frame
	if not _battle_is_open():
		_player.play()
 
 
func _process(_delta: float) -> void:
	if _player.stream == null:
		return
	var battle := _battle_is_open()
 
	if battle and not _in_battle:
		_in_battle = true
		_waiting_to_resume = false
		_fade_out()
	elif not battle and _in_battle:
		_in_battle = false
		_waiting_to_resume = true
 
	# After a battle: wait for the fanfare / defeat sound to finish, then come back.
	if _waiting_to_resume and not _end_sound_playing():
		_waiting_to_resume = false
		_fade_in()
 
 
## Call WorldMusic.stop_music() / WorldMusic.play_music() from any script
## if you ever want silence in a room (cutscene, title screen...).
func stop_music() -> void:
	_fade_out()
 
 
func play_music() -> void:
	if not _in_battle:
		_fade_in()
 
 
# A battle is open when the battle's control.gd is somewhere in the game
# (it has _battle_over). Searches the whole tree a few times a second.
var _battle_node: Node = null
var _search_timer := 0.0
 
func _battle_is_open() -> bool:
	if is_instance_valid(_battle_node) and _battle_node.is_inside_tree():
		return true
	_battle_node = null
	_search_timer -= get_process_delta_time()
	if _search_timer > 0.0:
		return false
	_search_timer = 0.2
	_battle_node = _find_battle(get_tree().root)
	return _battle_node != null
 
 
func _find_battle(node: Node) -> Node:
	if node != self and "_battle_over" in node:
		return node
	for child in node.get_children():
		var found := _find_battle(child)
		if found:
			return found
	return null
 
 
# Combat_Music.gd puts the fanfare / defeat sound straight under the game's root.
func _end_sound_playing() -> bool:
	for child in get_tree().root.get_children():
		if child is AudioStreamPlayer and child.playing:
			return true
	return false
 
 
func _fade_out() -> void:
	if not _player.playing:
		return
	if _tween:
		_tween.kill()
	_paused_at = _player.get_playback_position()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", SILENT_DB, FADE_OUT_TIME)
	_tween.tween_callback(_player.stop)
 
 
func _fade_in() -> void:
	if _tween:
		_tween.kill()
	if not _player.playing:
		_player.volume_db = SILENT_DB
		_player.play(_paused_at)
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", VOLUME_DB, FADE_IN_TIME)
 
