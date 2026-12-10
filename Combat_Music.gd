extends Node
## Battle music. Put this on a plain Node as the last child of the battle's root Control.
## It does not need any change in control.gd.
##
## 2 seconds after the battle opens, the battle music starts and loops.
## When the battle ends, the music fades out and the fanfare (win) or the
## defeat sound (loss) plays once. That sound keeps playing while the game leaves the battle scene,
## then this cleans itself up.

@export var battle_music: AudioStream  # drag Combat_Start_1.mp3 here
@export var fanfare: AudioStream  # drag Fanfare_1.mp3 here (plays when you win)
@export var defeat_sound: AudioStream  # drag your losing sound here (leave empty for silence)
@export var start_delay := 2.0  # seconds before the battle music starts
@export_range(-40.0, 10.0, 0.5) var music_volume_db := 0.0
@export_range(-40.0, 10.0, 0.5) var fanfare_volume_db := 0.0
@export_range(-40.0, 10.0, 0.5) var defeat_volume_db := 0.0
@export var fade_out_time := 0.3  # how fast the battle music fades when the fight ends

var _music: AudioStreamPlayer
var _battle: Node  # the root Control that runs control.gd
var _ended := false


func _ready() -> void:
	_battle = get_parent()

	_music = AudioStreamPlayer.new()
	_music.volume_db = music_volume_db
	if battle_music:
		# Copy it, so turning loop on here does not change the file for anything else.
		var looped := battle_music.duplicate()
		if "loop" in looped:
			looped.loop = true  # works for MP3 and OGG, no import settings needed
		_music.stream = looped
	add_child(_music)


	await get_tree().create_timer(start_delay).timeout
	if not _ended and _music.stream:
		_music.play()


func _process(_delta: float) -> void:
	# control.gd sets _battle_over when the fight is won or lost.
	if _ended or _battle == null or not _battle.get("_battle_over"):
		return
	_ended = true
	var won: bool = _battle.enemies.size() > 0 and _battle.enemies[0].is_defeated()
	_on_battle_end(won)


func _on_battle_end(won: bool) -> void:
	# Fade the battle music out, then stop it.
	if _music.playing:
		var t := create_tween()
		t.tween_property(_music, "volume_db", -40.0, fade_out_time)
		t.tween_callback(_music.stop)

	var sound: AudioStream = fanfare if won else defeat_sound
	if sound == null:
		return

	# Put the end sound at the top of the game so it is not cut off when the battle
	# scene closes. It deletes itself once it has finished.
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = fanfare_volume_db if won else defeat_volume_db
	get_tree().root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
