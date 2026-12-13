extends Area3D

## Viral Rage-Bait Trap: "TAX COLLECTOR MEGA-COIN"!
## Disguised as a giant glowing "100" brass mega-coin; grabbing it steals 5 coins,
## flashes "-5 TAXED!", and hops away laughing!

@export var tax_amount: int = 5

var _triggered: bool = false
var _home_pos: Vector3 = Vector3.ZERO
var _visual: Node3D
var _lbl: Label3D
var _anim_t: float = 0.0


func _ready() -> void:
	add_to_group("traps")
	collision_layer = 0
	collision_mask = 2
	_home_pos = position
	_build_visuals()
	body_entered.connect(_on_body_entered)


func _build_visuals() -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.72
	cs.shape = sp
	add_child(cs)

	_visual = Node3D.new()
	add_child(_visual)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.86, 0.16)
	mat.metallic = 0.88
	mat.roughness = 0.18
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.12)
	mat.emission_energy_multiplier = 1.35

	var coin := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.62
	cm.height = 0.18
	cm.radial_segments = 16
	cm.material = mat
	coin.mesh = cm
	coin.rotation_degrees.x = 90.0
	_visual.add_child(coin)

	_lbl = Label3D.new()
	_lbl.text = "100"
	_lbl.font_size = 76
	_lbl.modulate = Color(0.18, 0.10, 0.04)
	_lbl.outline_size = 6
	_lbl.outline_modulate = Color(1.0, 0.94, 0.65)
	_lbl.position = Vector3(0.0, 0.0, 0.14)
	_visual.add_child(_lbl)


func _process(delta: float) -> void:
	_anim_t += delta
	if _visual != null and not _triggered:
		_visual.rotate_y(2.4 * delta)
		_visual.position.y = sin(_anim_t * 3.5) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if _triggered or not (body is Player):
		return
	var p := body as Player
	if p.is_dead:
		return
	_triggered = true
	var taken := GameManager.spend_coins_penalty(tax_amount)
	if _lbl != null:
		_lbl.text = "-%d!" % taken
		_lbl.modulate = Color(1.0, 0.20, 0.25)
	GameManager.play_sfx("trap_mutate", 0.08, 1.0)
	GameManager.vibrate(32)
	GameManager.request_camera_shake(0.24, 0.16)
	GameManager.trap_mutated.emit("coin_trail", "ARCHITECT TAX! -%d COINS COLLECTED!" % taken)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", _home_pos.y + 4.5, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(_visual, "scale", Vector3(0.1, 0.1, 0.1), 0.45)
	tw.chain().tween_callback(func(): visible = false)


func reset_trap() -> void:
	_triggered = false
	visible = true
	position = _home_pos
	if _visual != null:
		_visual.scale = Vector3.ONE
	if _lbl != null:
		_lbl.text = "100"
		_lbl.modulate = Color(0.18, 0.10, 0.04)
