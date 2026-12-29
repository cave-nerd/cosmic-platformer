extends Node

const VOICES = 12
const REPEAT_GAP_MS = 45

var track: String = ""
var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _fade: Tween
var _streams: Dictionary = {}
var _last_played: Dictionary = {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_music = _player("Music")
	for i in VOICES: _voices.append(_player("Effects"))

func _player(bus: String) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _stream(id: String) -> AudioStreamWAV:
	if id not in _streams:
		_streams[id] = load("res://sounds/%s.wav" % id)
	return _streams[id]

func play(id: String):
	var now = Time.get_ticks_msec()
	if now - _last_played.get(id, -REPEAT_GAP_MS) < REPEAT_GAP_MS: return
	_last_played[id] = now
	for voice in _voices:
		if not voice.playing:
			voice.stream = _stream(id)
			voice.pitch_scale = randf_range(0.96, 1.04)
			voice.play()
			return

func music(id: String):
	if id == track: return
	track = id
	var stream = _stream("music_" + id)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	_music.stream = stream
	_music.volume_linear = 0.0
	_music.play()
	if _fade: _fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_linear", 1.0, 0.8)

func hush(seconds: float = 1.5):
	track = ""
	if _fade: _fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_linear", 0.0, seconds)

func _exit_tree():
	for player in _voices + [_music]:
		player.stop()
		player.stream = null
