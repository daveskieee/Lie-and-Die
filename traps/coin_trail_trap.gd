extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

enum Pattern { ARC, HORIZONTAL_LINE, VERTICAL_LINE, DIAMOND_CLUSTER }
enum TriggerMode { FIRST_COIN, LAST_COIN }

@export var pattern: Pattern = Pattern.ARC
@export var trigger_mode: TriggerMode = TriggerMode.FIRST_COIN
@export var item_count: int = 5
@export var spacing: float = 1.35
@export var arc_width: float = 6.0
@export var arc_height: float = 2.2
@export var inverted: bool = false

var _items: Array[Dictionary] = []
var _triggered: bool = false
var _first_coin_paid: bool = false
var _collected_count: int = 0
var _cached_solid_aabbs: Array[AABB] = []
var _coin_mat: StandardMaterial3D
var _saw_mat: StandardMaterial3D
var _saw_hub_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("traps")
	_build_materials()
	_build_formation()
	reset_trap()


func _build_materials() -> void:
	_coin_mat = CraftMaterials.make_metal_material(
		Color(1.0, 0.82, 0.20), Color(1.0, 0.72, 0.08), 0.45, Vector3(1.2, 1.2, 1.2), 0.85, 0.24
	)
	_saw_mat = CraftMaterials.make_metal_material(
		Color(0.95, 0.16, 0.18), Color(1.0, 0.14, 0.12), 0.95, Vector3(1.1, 1.1, 1.1), 0.82, 0.22
	)
	_saw_hub_mat = CraftMaterials.make_metal_material(
		Color(0.26, 0.24, 0.28), Color.BLACK, 0.0, Vector3(1.2, 1.2, 1.2), 0.88, 0.32
	)


func _compute_local_offsets(peak_h: float) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var sign_y := -1.0 if inverted else 1.0
	var count := maxi(3, item_count)

	if pattern == Pattern.HORIZONTAL_LINE:
		var total_w := float(count - 1) * spacing
		for i in range(count):
			pts.append(Vector3(-total_w * 0.5 + float(i) * spacing, 0.0, 0.0))
	elif pattern == Pattern.VERTICAL_LINE:
		var v_step := spacing * 0.92
		for i in range(count):
			pts.append(Vector3(0.0, float(i) * v_step * sign_y, 0.0))
	elif pattern == Pattern.DIAMOND_CLUSTER:
		var dx := spacing * 0.72
		var dy := spacing * 0.68
		pts.append(Vector3(0.0, 0.0, 0.0))
		pts.append(Vector3(-dx, 0.0, 0.0))
		pts.append(Vector3(dx, 0.0, 0.0))
		pts.append(Vector3(0.0, dy * sign_y, 0.0))
		pts.append(Vector3(0.0, -dy * sign_y, 0.0))
	else:
		# Pattern.ARC: natural jump parabola
		for i in range(count):
			var t := float(i) / maxf(1.0, float(count - 1))
			var x := (t - 0.5) * arc_width
			var y := sin(t * PI) * peak_h * sign_y
			pts.append(Vector3(x, y, 0.0))
	return pts


func _build_formation() -> void:
	for child in get_children():
		child.queue_free()
	_items.clear()

	var pts := _compute_local_offsets(arc_height)
	for i in range(pts.size()):
		var pt: Vector3 = pts[i]

		var area := Area3D.new()
		area.name = "Coin_%d" % i
		area.position = pt
		area.collision_layer = 0
		area.collision_mask = 2

		var col := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.50
		col.shape = sphere
		area.add_child(col)

		var coin_pivot := Node3D.new()
		coin_pivot.name = "CoinVisual"
		var coin_mesh := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.38
		cyl.bottom_radius = 0.38
		cyl.height = 0.14
		cyl.material = _coin_mat
		coin_mesh.mesh = cyl
		coin_mesh.rotation_degrees.x = 90.0
		coin_pivot.add_child(coin_mesh)
		area.add_child(coin_pivot)

		var saw_pivot := Node3D.new()
		saw_pivot.name = "SawVisual"
		saw_pivot.visible = false
		var disc := MeshInstance3D.new()
		var disc_cyl := CylinderMesh.new()
		disc_cyl.top_radius = 0.50
		disc_cyl.bottom_radius = 0.50
		disc_cyl.height = 0.16
		disc_cyl.material = _saw_hub_mat
		disc.mesh = disc_cyl
		disc.rotation_degrees.x = 90.0
		saw_pivot.add_child(disc)

		for b in range(4):
			var blade := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.18, 0.20, 0.14)
			box.material = _saw_mat
			blade.mesh = box
			blade.rotation_degrees.z = b * 45.0
			saw_pivot.add_child(blade)
		area.add_child(saw_pivot)

		add_child(area)
		area.body_entered.connect(_on_item_entered.bind(i))

		_items.append({
			"area": area,
			"coin": coin_pivot,
			"saw": saw_pivot,
			"base_pos": pt,
			"collected": false,
			"is_saw": false
		})


func enforce_clear_air(solid_aabbs: Array[AABB]) -> void:
	_cached_solid_aabbs = solid_aabbs
	if solid_aabbs.is_empty():
		return
	var margin_x := 0.50
	var margin_y := 0.62

	# Clamp ARC peak height if an overhead/underneath platform sits directly above/below the arc
	var safe_peak := arc_height
	if pattern == Pattern.ARC:
		for box in solid_aabbs:
			if box.position.z > 0.6 or box.end.z < -0.6:
				continue
			if box.end.x < global_position.x - arc_width * 0.5 - margin_x or box.position.x > global_position.x + arc_width * 0.5 + margin_x:
				continue
			if not inverted and box.position.y > global_position.y + 0.1:
				var avail := box.position.y - global_position.y - 0.78
				if avail < safe_peak:
					safe_peak = maxf(0.45, avail)
			elif inverted and box.end.y < global_position.y - 0.1:
				var avail := global_position.y - box.end.y - 0.78
				if avail < safe_peak:
					safe_peak = maxf(0.45, avail)

	var pts := _compute_local_offsets(safe_peak)
	for i in range(mini(_items.size(), pts.size())):
		var bx: float = pts[i].x
		var by: float = pts[i].y
		var gx := global_position.x + bx
		var gy := global_position.y + by

		# Push out of any overlapping solid floor/ceiling AABB at Z = 0
		for _pass in range(2):
			for box in solid_aabbs:
				if box.position.z > 0.6 or box.end.z < -0.6:
					continue
				if gx >= box.position.x - margin_x and gx <= box.end.x + margin_x:
					if gy >= box.position.y - margin_y and gy <= box.end.y + margin_y:
						var mid_y := (box.position.y + box.end.y) * 0.5
						if gy >= mid_y:
							gy = box.end.y + margin_y + 0.08
						else:
							gy = box.position.y - margin_y - 0.08

		var area: Area3D = _items[i]["area"]
		area.position = Vector3(bx, gy - global_position.y, 0.0)


func _process(delta: float) -> void:
	for item in _items:
		var coin: Node3D = item["coin"]
		var saw: Node3D = item["saw"]
		if coin.visible:
			coin.rotate_y(2.8 * delta)
		if saw.visible:
			saw.rotate_z(-11.0 * delta)


func _activate_saws(exclude_idx: int) -> void:
	_triggered = true
	for j in range(_items.size()):
		if j == exclude_idx:
			continue
		_items[j]["is_saw"] = true
		_items[j]["coin"].visible = false
		_items[j]["saw"].visible = true
		var tw := create_tween()
		_items[j]["saw"].scale = Vector3(0.2, 0.2, 0.2)
		tw.tween_property(_items[j]["saw"], "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	GameManager.play_sfx("trap_mutate", 0.06, 0.95)
	GameManager.notify_trap_mutated("coin_trail")
	GameManager.request_camera_shake(0.22, 0.15)


func _on_item_entered(body: Node3D, idx: int) -> void:
	if not (body is Player):
		return
	var player := body as Player
	if player.is_dead:
		return

	var item := _items[idx]
	if item["is_saw"]:
		player.die()
		return
	if item["collected"]:
		return

	if trigger_mode == TriggerMode.FIRST_COIN:
		if not _triggered:
			item["collected"] = true
			item["coin"].visible = false
			if not _first_coin_paid:
				_first_coin_paid = true
				GameManager.add_coins(2)
			_activate_saws(idx)
	else:
		# LAST_COIN mode: let the player greedily grab coins 1..(N-1), then spring the saws on the last coin!
		item["collected"] = true
		item["coin"].visible = false
		_collected_count += 1
		if not _first_coin_paid:
			GameManager.add_coins(1)
		GameManager.play_sfx("coin", 0.08, 0.85)
		if _collected_count >= _items.size():
			_first_coin_paid = true
			_activate_saws(idx)


func reset_trap() -> void:
	_triggered = false
	_collected_count = 0
	for item in _items:
		item["collected"] = false
		item["is_saw"] = false
		item["coin"].visible = true
		item["saw"].visible = false
		item["saw"].scale = Vector3.ONE
	if not _cached_solid_aabbs.is_empty():
		enforce_clear_air(_cached_solid_aabbs)
