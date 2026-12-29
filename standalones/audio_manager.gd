extends Node

## List of audio names to help with autocomplete.
## To add sounds, you also have to add it to the
## SOUNDS dictionary in [AudioManager]
enum Audio {
	EXAMPLE,
}
const SOUNDS: Dictionary[Audio, String] = {
#Audio.EXAMPLE: "res://assets/sounds/example.wav",
}
const MUSIC_TRACKS: Array[Audio] = [
#Audio.EXAMPLE,
]

signal volume_changed(bus: StringName, volume_db: float)
#region AudioManager
var sounds: Dictionary[Audio, AudioStream] = {}
var players: Array[AudioStreamPlayer] = []
var music_player: AudioStreamPlayer


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)


func play(
	sound: Audio,
	volume: float = 0.0,
	bus: String = "SFX",
	loop: bool = false,
	pitch_variation: float = 0.
) -> void:
	if not sounds.has(sound):
		var path := SOUNDS[sound]
		var _stream := load(path) as AudioStream
		if _stream == null:
			push_error("Failed to load audio: " + path)
			return
		sounds[sound] = _stream

	var stream := sounds[sound]
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamOggVorbis:
		stream.loop = loop
	elif stream is AudioStreamMP3:
		stream.loop = loop

	var player: AudioStreamPlayer
	if sound in MUSIC_TRACKS:
		player = music_player
	else:
		player = _get_available_player()
	player.stream = stream
	player.bus = bus
	player.volume_db = volume
	player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.play()


func stop_music() -> void:
	music_player.stop()


func _get_available_player() -> AudioStreamPlayer:
	for player in players:
		if not player.playing:
			return player
	var player := AudioStreamPlayer.new()
	add_child(player)
	players.append(player)
	return player


func set_bus_volume(volume_db: float, bus: String = "Master") -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), volume_db)
#endregion
