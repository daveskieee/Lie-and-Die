extends Node

## Pure-GDScript 5-Biome Procedural Music Synthesizer for Lie & Die.
## Pre-bakes 5 lightweight seamless looping AudioStreamWAV tracks once on startup:
##   workshop, factory, crystal, cyber, boss
## Automatically muffles volume slightly while paused and respects Master & Music volume.

const SAMPLE_RATE := 11025
const LOOP_SECONDS := 4.0

var _player: AudioStreamPlayer
var _tracks: Dictionary = {}
var _current_track: String = ""
var _was_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "WorkshopMusicPlayer"
	add_child(_player)
	call_deferred("set_track", "workshop")


func _process(_delta: float) -> void:
	var paused := get_tree().paused
	if paused != _was_paused:
		_was_paused = paused
		update_volume()


func set_track_for_level(level_num: int) -> void:
	if GameManager.gauntlet_mode or GameManager.daily_mode:
		set_track("boss")
		return
	var world := ((level_num - 1) / 10) + 1
	if level_num <= 10:
		match level_num:
			1, 2, 7:
				set_track("workshop")
			3, 4:
				set_track("factory")
			5, 6:
				set_track("crystal")
			_:
				set_track("boss")
	else:
		match world:
			1, 5, 9:
				set_track("workshop")
			2:
				set_track("factory")
			3, 4, 7:
				set_track("crystal")
			8:
				set_track("cyber")
			_:
				set_track("boss")


func set_track(track_name: String) -> void:
	var target := track_name if track_name in ["workshop", "factory", "crystal", "cyber", "boss"] else "workshop"
	if target == _current_track and _player.playing:
		return
	if not _tracks.has(target):
		_tracks[target] = _bake_track_by_name(target)
	_current_track = target
	_player.stream = _tracks[target]
	update_volume()
	_player.play()


func update_volume() -> void:
	if _player == null:
		return
	var pause_mult := 0.42 if get_tree().paused else 1.0
	var eff := GameManager.music_volume * GameManager.master_volume * 0.34 * pause_mult
	if eff <= 0.004:
		_player.volume_db = -80.0
	else:
		_player.volume_db = linear_to_db(clampf(eff, 0.001, 1.0))


func _bake_track_by_name(track_name: String) -> AudioStreamWAV:
	match track_name:
		"factory":
			return _bake_loop(
				[293.66, 440.00, 349.23, 440.00, 329.63, 493.88, 392.00, 440.00],
				[110.00, 123.47, 98.00, 110.00],
				"square"
			)
		"crystal":
			return _bake_loop(
				[659.25, 783.99, 987.77, 783.99, 622.25, 783.99, 932.33, 783.99],
				[164.81, 155.56, 146.83, 130.81],
				"glass"
			)
		"cyber":
			return _bake_loop(
				[440.00, 523.25, 659.25, 880.00, 392.00, 493.88, 587.33, 783.99],
				[110.00, 110.00, 98.00, 123.47],
				"saw"
			)
		"boss":
			return _bake_loop(
				[329.63, 392.00, 493.88, 466.16, 440.00, 392.00, 329.63, 369.99],
				[82.41, 98.00, 110.00, 82.41],
				"boss"
			)
		_:
			return _bake_loop(
				[523.25, 659.25, 783.99, 659.25, 440.00, 523.25, 659.25, 587.33],
				[130.81, 110.00, 87.31, 98.00],
				"bell"
			)


func _bake_loop(melody: Array, bass: Array, voice: String) -> AudioStreamWAV:
	var total_samples := int(LOOP_SECONDS * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	var beat_len := int(0.5 * float(SAMPLE_RATE))
	for b_idx in range(melody.size()):
		var freq: float = float(melody[b_idx])
		var start_i := b_idx * beat_len
		var end_i := mini(total_samples, start_i + beat_len)
		for i in range(start_i, end_i):
			var lt := float(i - start_i) / float(maxi(1, beat_len))
			var env := pow(1.0 - lt, 2.0 if voice != "glass" else 1.4) * minf(1.0, lt * 36.0)
			var ph := TAU * freq * float(i - start_i) / float(SAMPLE_RATE)
			var s := 0.0
			if voice == "square":
				s = (0.55 if sin(ph) >= 0.0 else -0.55) * 0.55 + sin(ph) * 0.45
			elif voice == "glass":
				s = sin(ph) * 0.65 + sin(ph * 3.0) * 0.25 + sin(ph * 4.0) * 0.10
			elif voice == "saw":
				s = (2.0 * fmod(ph / TAU, 1.0) - 1.0) * 0.45 + sin(ph) * 0.55
			elif voice == "boss":
				s = (0.6 if sin(ph) >= 0.0 else -0.6) * 0.5 + sin(ph * 2.0) * 0.35 + sin(ph) * 0.15
			else:
				s = sin(ph) * 0.72 + sin(ph * 2.0) * 0.22 + sin(ph * 3.0) * 0.06
			buf[i] += s * env * 0.30

	var bar_len := int(1.0 * float(SAMPLE_RATE))
	for bi in range(bass.size()):
		var bf: float = float(bass[bi])
		var s0 := bi * bar_len
		var s1 := mini(total_samples, s0 + bar_len)
		for i in range(s0, s1):
			var lt := float(i - s0) / float(maxi(1, bar_len))
			var env := pow(1.0 - lt, 1.35) * minf(1.0, lt * 20.0)
			var ph := TAU * bf * float(i - s0) / float(SAMPLE_RATE)
			buf[i] += (sin(ph) * 0.80 + sin(ph * 2.0) * 0.20) * env * 0.24

	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)
	for i in range(total_samples):
		var v := int(clampf(buf[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	wav.data = bytes
	return wav
