extends Node

## Pure-GDScript procedural SFX synthesizer (pre-bakes AudioStreamWAV clips once on startup).
## Zero external audio files required; respects GameManager.sfx_volume & master_volume.

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_bake_all_clips()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _synth_sweep(dur: float, f_start: float, f_end: float, amp: float = 0.4, wave: String = "sine") -> AudioStreamWAV:
	var count := int(dur * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.4) * minf(1.0, t * 28.0)
		var s := 0.0
		if wave == "triangle":
			s = (2.0 / PI) * asin(sin(phase))
		elif wave == "square":
			s = 0.65 if sin(phase) >= 0.0 else -0.65
		elif wave == "noise":
			s = randf_range(-1.0, 1.0) * 0.6 + sin(phase) * 0.4
		else:
			s = sin(phase)
		buf[i] = s * env * amp
	return _make_wav(buf)


func _synth_chord(dur: float, freqs: Array[float], amp: float = 0.35, stagger: float = 0.045) -> AudioStreamWAV:
	var count := int(dur * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(count)
	for n_idx in range(freqs.size()):
		var f := freqs[n_idx]
		var start_i := int(float(n_idx) * stagger * float(SAMPLE_RATE))
		for i in range(start_i, count):
			var local_t := float(i - start_i) / float(maxi(1, count - start_i))
			var env := pow(1.0 - local_t, 1.6) * minf(1.0, local_t * 35.0)
			var phase := TAU * f * float(i - start_i) / float(SAMPLE_RATE)
			buf[i] += (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * (amp / float(freqs.size()))
	return _make_wav(buf)


func _bake_all_clips() -> void:
	_clips["jump"] = _synth_sweep(0.14, 290.0, 620.0, 0.38, "triangle")
	_clips["double_jump"] = _synth_chord(0.20, [523.25, 783.99], 0.42, 0.04)
	_clips["land"] = _synth_sweep(0.08, 150.0, 65.0, 0.30, "sine")
	_clips["trap_warn"] = _synth_chord(0.14, [660.0, 880.0], 0.32, 0.05)
	_clips["trap_mutate"] = _synth_sweep(0.18, 420.0, 980.0, 0.36, "square")
	_clips["slam"] = _synth_sweep(0.24, 140.0, 42.0, 0.55, "noise")
	_clips["spring"] = _synth_sweep(0.32, 180.0, 760.0, 0.42, "triangle")
	_clips["gravity"] = _synth_chord(0.36, [392.0, 587.33, 880.0], 0.36, 0.05)
	_clips["checkpoint"] = _synth_chord(0.34, [523.25, 659.25, 1046.5], 0.44, 0.055)
	_clips["coin"] = _synth_chord(0.18, [987.77, 1318.51], 0.36, 0.035)
	_clips["achievement"] = _synth_chord(0.52, [659.25, 783.99, 1046.5, 1318.51], 0.44, 0.06)
	_clips["note"] = _synth_chord(0.26, [587.33, 880.0], 0.36, 0.05)
	_clips["death"] = _synth_sweep(0.30, 520.0, 110.0, 0.44, "triangle")
	_clips["victory"] = _synth_chord(0.55, [523.25, 659.25, 783.99, 1046.5], 0.50, 0.07)
	_clips["ui_hover"] = _synth_sweep(0.04, 520.0, 640.0, 0.14, "sine")
	_clips["ui_click"] = _synth_sweep(0.07, 460.0, 320.0, 0.26, "triangle")
	_clips["secret"] = _synth_chord(0.48, [783.99, 987.77, 1174.66, 1567.98], 0.44, 0.055)


func play(sfx_name: String, pitch_jitter: float = 0.06, volume_scale: float = 1.0) -> void:
	if not _clips.has(sfx_name):
		return
	var eff_vol := GameManager.sfx_volume * GameManager.master_volume * volume_scale
	if eff_vol <= 0.005:
		return

	var p := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	p.stream = _clips[sfx_name]
	p.volume_db = linear_to_db(clampf(eff_vol, 0.001, 1.0))
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()
