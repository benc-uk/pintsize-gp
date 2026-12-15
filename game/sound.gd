extends Node

var music := AudioStreamPlayer.new()
var motor := AudioStreamPlayer.new()
var effects: Array[AudioStreamPlayer] = []
var next_voice := 0


func _ready() -> void:
	for i in range(5):
		effects.append(AudioStreamPlayer.new())
	for voice in effects + [motor, music]:
		add_child(voice)
		voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		voice.volume_db = -8.0


func _loop(voice: AudioStreamPlayer, clip: String) -> void:
	var wav: AudioStreamWAV = load("res://audio/%s.wav" % clip)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	voice.stream = wav
	voice.play()


func theme(name: String) -> void:
	motor.stop()
	if name != "menu":
		_loop(motor, "propeller" if name == "bath" else "motor")
		motor.volume_db = -30
	_loop(music, name)
	music.volume_db = -15 if name == "menu" else -18


func play(clip: String) -> void:
	var voice := effects[next_voice]
	next_voice = (next_voice + 1) % effects.size()
	voice.stream = load("res://audio/%s.wav" % clip)
	voice.play()


func engine(speed: float) -> void:
	motor.pitch_scale = 0.85 + 1.55 * speed
	motor.volume_db = -31.0 + 8.0 * minf(1, speed)


func pause(on: bool) -> void:
	motor.stream_paused = on
	music.stream_paused = on
