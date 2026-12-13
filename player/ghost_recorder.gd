extends Node3D

## Personal Best Speedrun Ghost Recorder & Holographic Playback!
## Samples (t, x, y, facing) every 0.05s, saves PB to user://ghosts/level_X.dat,
## and races a glowing cyan holographic Trix beside the player on retries.

const SAMPLE_INTERVAL := 0.05
const GHOST_DIR := "user://ghosts"

var level_num: int = 1
var player: Player = null

var _rec_samples: PackedFloat32Array = PackedFloat32Array()
var _pb_samples: PackedFloat32Array = PackedFloat32Array()
var _sample_accum: float = 0.0
var _ghost_node: Node3D = null
var _pb_finish_time: float = -1.0


func setup(p_level_num: int, p_player: Player) -> void:
	level_num = p_level_num
	player = p_player
	_load_pb_ghost()
	if not _pb_samples.is_empty():
		_build_ghost_visual()
	if not GameManager.level_completed.is_connected(_on_level_completed):
		GameManager.level_completed.connect(_on_level_completed)


func has_pb_ghost() -> bool:
	return _pb_samples.size() >= 8


func get_pb_time() -> float:
	return _pb_finish_time


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or get_tree().paused:
		return
	var t := GameManager.current_run_time

	# Record current attempt
	if not player.is_dead and not player.is_level_complete and player.has_moved_since_spawn:
		_sample_accum += delta
		if _sample_accum >= SAMPLE_INTERVAL or _rec_samples.is_empty():
			_sample_accum = 0.0
			_rec_samples.append(t)
			_rec_samples.append(player.global_position.x)
			_rec_samples.append(player.global_position.y)
			_rec_samples.append(player.get_facing_dir())

	# Playback PB Ghost
	if _ghost_node != null and _pb_samples.size() >= 8:
		var count := _pb_samples.size() / 4
		if t <= 0.001:
			_ghost_node.global_position = Vector3(_pb_samples[1], _pb_samples[2], -0.25)
			return
		var last_idx := (count - 1) * 4
		if t >= _pb_samples[last_idx]:
			_ghost_node.global_position = Vector3(_pb_samples[last_idx + 1], _pb_samples[last_idx + 2], -0.25)
			return
		var idx := clampi(int(t / SAMPLE_INTERVAL), 0, count - 2)
		while idx < count - 2 and _pb_samples[(idx + 1) * 4] < t:
			idx += 1
		var i0 := idx * 4
		var i1 := (idx + 1) * 4
		var t0 := _pb_samples[i0]
		var t1 := _pb_samples[i1]
		var frac := clampf((t - t0) / maxf(0.0001, t1 - t0), 0.0, 1.0)
		var gx := lerpf(_pb_samples[i0 + 1], _pb_samples[i1 + 1], frac)
		var gy := lerpf(_pb_samples[i0 + 2], _pb_samples[i1 + 2], frac)
		var facing := _pb_samples[i0 + 3]
		_ghost_node.global_position = Vector3(gx, gy, -0.25)
		_ghost_node.rotation.y = 0.0 if facing >= 0.0 else PI


func _build_ghost_visual() -> void:
	_ghost_node = Node3D.new()
	_ghost_node.name = "PBGhostRunner"
	add_child(_ghost_node)

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.20, 0.96, 1.0, 0.38)
	mat.emission_enabled = true
	mat.emission = Color(0.20, 0.96, 1.0)
	mat.emission_energy_multiplier = 1.65
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.56, 0.62, 0.56)
	bm.material = mat
	body.mesh = bm
	body.position = Vector3(0.0, 0.55, 0.0)
	_ghost_node.add_child(body)

	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.64, 0.56, 0.66)
	hm.material = mat
	head.mesh = hm
	head.position = Vector3(0.0, 1.12, 0.0)
	_ghost_node.add_child(head)

	var tag := Label3D.new()
	tag.text = "PB"
	tag.font_size = 36
	tag.modulate = Color(0.32, 1.0, 1.0, 0.85)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 1.72, 0.0)
	_ghost_node.add_child(tag)


func _on_level_completed(completed_lvl: int, _d: int, _bd: int, _end: bool) -> void:
	if completed_lvl != level_num or _rec_samples.size() < 8:
		return
	var clear_t := GameManager.last_clear_time
	if _pb_finish_time < 0.0 or clear_t <= _pb_finish_time + 0.001:
		_save_pb_ghost()


func _ghost_path() -> String:
	return "%s/level_%d.dat" % [GHOST_DIR, level_num]


func _save_pb_ghost() -> void:
	DirAccess.make_dir_recursive_absolute(GHOST_DIR)
	var f := FileAccess.open(_ghost_path(), FileAccess.WRITE)
	if f == null:
		return
	f.store_32(_rec_samples.size())
	f.store_buffer(_rec_samples.to_byte_array())
	f.close()


func _load_pb_ghost() -> void:
	var path := _ghost_path()
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var count := f.get_32()
	if count >= 8 and count < 40000:
		var raw := f.get_buffer(count * 4)
		_pb_samples = raw.to_float32_array()
		if _pb_samples.size() >= 4:
			_pb_finish_time = _pb_samples[_pb_samples.size() - 4]
	f.close()
