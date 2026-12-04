extends Node3D

const CraftMaterials := preload("res://visuals/craft_materials.gd")

@export var arc_width: float = 6.0
@export var arc_height: float = 2.2
@export var inverted: bool = false

var _items: Array[Dictionary] = []
var _triggered: bool = false
var _first_coin_paid: bool = false
var _coin_mat: StandardMaterial3D
var _saw_mat: StandardMaterial3D
var _saw_hub_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("traps")
	_build_materials()
	_build_arc()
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


func _build_arc() -> void:
	for child in get_children():
		child.queue_free()
	_items.clear()

	var sign_y := -1.0 if inverted else 1.0
	for i in range(5):
		var t := float(i) / 4.0
		var x := (t - 0.5) * arc_width
		var y := sin(t * PI) * arc_height * sign_y

		var area := Area3D.new()
		area.name = "Coin_%d" % i
		area.position = Vector3(x, y, 0.0)
		area.collision_layer = 0
		area.collision_mask = 2

		var col := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.52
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
		disc_cyl.top_radius = 0.52
		disc_cyl.bottom_radius = 0.52
		disc_cyl.height = 0.16
		disc_cyl.material = _saw_hub_mat
		disc.mesh = disc_cyl
		disc.rotation_degrees.x = 90.0
		saw_pivot.add_child(disc)

		for b in range(4):
			var blade := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.22, 0.2, 0.14)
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
			"collected": false,
			"is_saw": false
		})


func _process(delta: float) -> void:
	for item in _items:
		var coin: Node3D = item["coin"]
		var saw: Node3D = item["saw"]
		if coin.visible:
			coin.rotate_y(2.8 * delta)
		if saw.visible:
			saw.rotate_z(-11.0 * delta)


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

	if not _triggered:
		_triggered = true
		item["collected"] = true
		item["coin"].visible = false
		if not _first_coin_paid:
			_first_coin_paid = true
			GameManager.add_coins(2)
		# Turn the remaining 4 coins into spinning buzzsaws!
		for j in range(_items.size()):
			if j == idx:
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


func reset_trap() -> void:
	_triggered = false
	for item in _items:
		item["collected"] = false
		item["is_saw"] = false
		item["coin"].visible = true
		item["saw"].visible = false
		item["saw"].scale = Vector3.ONE
