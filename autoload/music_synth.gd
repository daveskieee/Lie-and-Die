extends Node

## Pure-GDScript procedural LittleBigPlanet-style workshop music box loop.
## Pre-bakes a warm, seamless 8-second looping AudioStreamWAV once on startup.

const SAMPLE_RATE := 22050
const LOOP_SECONDS := 8.0

var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "WorkshopMusicPlayer"
	add_child(_player)
	_player.stream = _bake_workshop_loop()
	update_volume()
	_player.play()


func update_volume() -> void:
	if _player == null:
		return
	var eff := GameManager.music_volume * GameManager.master_volume * 0.34
	if eff <= 0.004:
		_player.volume_db = -80.0
	else:
		_player.volume_db = linear_to_db(clampf(eff, 0.001, 1.0))


func _bake_workshop_loop() -> AudioStreamWAV:
	var total_samples := int(LOOP_SECONDS * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(total_samples)

	# Playful C-major / A-minor mischievous craft workshop progression (16 half-second beats)
	var melody := [
		523.25, 659.25, 783.99, 659.25,
		440.00, 523.25, 659.25, 587.33,
		349.23, 440.00, 523.25, 659.25,
		392.00, 493.88, 587.33, 493.88
	]
	var bass := [130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00]

	var beat_len := int(0.5 * float(SAMPLE_RATE))
	for b_idx in range(melody.size()):
		var freq: float = melody[b_idx]
		var start_i := b_idx * beat_len
		var end_i := mini(total_samples, start_i + beat_len)
		for i in range(start_i, end_i):
			var local_t := float(i - start_i) / float(maxi(1, beat_len))
			var env := pow(1.0 - local_t, 2.2) * minf(1.0, local_t * 36.0)
			var ph := TAU * freq * float(i - start_i) / float(SAMPLE_RATE)
			buf[i] += (sin(ph) * 0.72 + sin(ph * 2.0) * 0.22 + sin(ph * 3.0) * 0.06) * env * 0.32

	var bar_len := int(1.0 * float(SAMPLE_RATE))
	for bi in range(bass.size()):
		var bf: float = bass[bi]
		var s0 := bi * bar_len
		var s1 := mini(total_samples, s0 + bar_len)
		for i in range(s0, s1):
			var lt := float(i - s0) / float(maxi(1, bar_len))
			var env := pow(1.0 - lt, 1.3) * minf(1.0, lt * 18.0)
			var ph := TAU * bf * float(i - s0) / float(SAMPLE_RATE)
			buf[i] += (sin(ph) * 0.85 + sin(ph * 2.0) * 0.15) * env * 0.24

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
