extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")
const PlayerScene := preload("res://player/Player.tscn")
const ParticleFxKit := preload("res://visuals/particle_fx_kit.gd")

var _active_tab: int = 0
var _filter_mode: int = 0 # 0=All, 1=Unowned, 2=Owned
var _preview_cache: Dictionary = {}
var _preview_turntable: Node3D
var _preview_player: Player
var _preview_loadout_lbl: Label

@onready var panel: PanelContainer = $Center/ShopPanel
@onready var title_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/Title
@onready var coins_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/CoinsLabel
@onready var skins_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/SkinsTab
@onready var hats_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/HatsTab
@onready var back_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/BackTab
@onready var trails_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/TrailsTab
@onready var bursts_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/BurstsTab
@onready var gear_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/GearTab
@onready var all_filter: Button = $Center/ShopPanel/Margin/VBox/FilterRow/AllFilter
@onready var unowned_filter: Button = $Center/ShopPanel/Margin/VBox/FilterRow/UnownedFilter
@onready var owned_filter: Button = $Center/ShopPanel/Margin/VBox/FilterRow/OwnedFilter
@onready var loadout_label: Label = $Center/ShopPanel/Margin/VBox/FilterRow/LoadoutLabel
@onready var grid: GridContainer = $Center/ShopPanel/Margin/VBox/Scroll/ItemGrid
@onready var close_btn: Button = $Center/ShopPanel/Margin/VBox/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_display_label(title_label, 30, ParchmentTheme.WAX_GOLD, 6)
	ParchmentTheme.style_wax_button(close_btn)

	skins_tab.pressed.connect(_select_tab.bind(0))
	hats_tab.pressed.connect(_select_tab.bind(1))
	back_tab.pressed.connect(_select_tab.bind(2))
	trails_tab.pressed.connect(_select_tab.bind(3))
	bursts_tab.pressed.connect(_select_tab.bind(4))
	gear_tab.pressed.connect(_select_tab.bind(5))
	all_filter.pressed.connect(_select_filter.bind(0))
	unowned_filter.pressed.connect(_select_filter.bind(1))
	owned_filter.pressed.connect(_select_filter.bind(2))
	close_btn.pressed.connect(_on_close_pressed)

	GameManager.coins_changed.connect(func(_c): refresh())
	GameManager.cosmetics_changed.connect(refresh)
	GameManager.helmet_changed.connect(func(_a, _s): refresh())
	_build_3d_dressing_room()
	refresh()


func _process(delta: float) -> void:
	if visible and _preview_turntable != null:
		_preview_turntable.rotate_y(0.75 * delta)


func _build_3d_dressing_room() -> void:
	var scroll := grid.get_parent() as ScrollContainer
	if scroll == null:
		return
	var vbox := scroll.get_parent() as VBoxContainer
	if vbox == null or vbox.get_node_or_null("ShopBodyRow") != null:
		return

	var scroll_idx := scroll.get_index()
	var body_row := HBoxContainer.new()
	body_row.name = "ShopBodyRow"
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 14)

	# Left column: Live 3D Dressing Room turntable + Test Burst button
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(240, 0)
	left_col.add_theme_constant_override("separation", 8)
	body_row.add_child(left_col)

	var vp_frame := PanelContainer.new()
	vp_frame.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(Color(0.05, 0.06, 0.10, 0.98), ParchmentTheme.WAX_GOLD, 8, 2))
	left_col.add_child(vp_frame)

	var vpc := SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(232, 290)
	vpc.stretch = true
	vp_frame.add_child(vpc)

	var svp := SubViewport.new()
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svp.size = Vector2i(232, 290)
	vpc.add_child(svp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.08, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.55, 0.72)
	env.ambient_light_energy = 0.75
	env_node.environment = env
	svp.add_child(env_node)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32.0, 28.0, 0.0)
	key.light_energy = 1.45
	svp.add_child(key)

	var cam := Camera3D.new()
	cam.fov = 44.0
	cam.position = Vector3(0.0, 1.15, 4.35)
	cam.rotation_degrees.x = -7.0
	svp.add_child(cam)

	_preview_turntable = Node3D.new()
	svp.add_child(_preview_turntable)

	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.92
	pm.bottom_radius = 1.05
	pm.height = 0.24
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.18, 0.20, 0.28)
	pmat.metallic = 0.65
	pmat.roughness = 0.3
	pm.material = pmat
	ped.mesh = pm
	ped.position = Vector3(0.0, -0.12, 0.0)
	_preview_turntable.add_child(ped)

	_preview_player = PlayerScene.instantiate() as Player
	_preview_player.set_physics_process(false)
	_preview_player.position = Vector3(0.0, 0.0, 0.0)
	_preview_turntable.add_child(_preview_player)

	var test_burst_btn := Button.new()
	test_burst_btn.custom_minimum_size = Vector2(0, 36)
	test_burst_btn.text = "TEST DEATH BURST"
	ParchmentTheme.style_parchment_button(test_burst_btn, ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.ACCENT_CYAN)
	test_burst_btn.pressed.connect(_on_test_burst_pressed)
	left_col.add_child(test_burst_btn)

	_preview_loadout_lbl = Label.new()
	_preview_loadout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_loadout_lbl.add_theme_font_size_override("font_size", 12)
	_preview_loadout_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 0.92))
	left_col.add_child(_preview_loadout_lbl)

	# Reparent Scroll into the right side of ShopBodyRow
	vbox.remove_child(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_row.add_child(scroll)
	vbox.add_child(body_row)
	vbox.move_child(body_row, scroll_idx)


func _on_test_burst_pressed() -> void:
	if _preview_turntable != null and _preview_player != null:
		ParticleFxKit.spawn_death_burst(
			_preview_turntable,
			Vector3(0.0, 0.85, 0.0),
			GameManager.equipped_burst,
			GameManager.effects_quality,
			0.42
		)
		GameManager.play_sfx("death", 0.08, 0.75)


func open_shop() -> void:
	visible = true
	refresh()


func _select_tab(idx: int) -> void:
	_active_tab = idx
	refresh()


func _select_filter(mode: int) -> void:
	_filter_mode = mode
	refresh()


func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + h)):
		for x in range(maxi(0, x0), mini(iw, x0 + w)):
			img.set_pixel(x, y, col)


func _fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var r2 := r * r
	for y in range(maxi(0, cy - r), mini(ih, cy + r + 1)):
		for x in range(maxi(0, cx - r), mini(iw, cx + r + 1)):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


func _get_skin_preview(skin: Dictionary) -> ImageTexture:
	var key := "skin_%s" % str(skin["id"])
	if _preview_cache.has(key):
		return _preview_cache[key]

	const W := 112
	const H := 96
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var body_c: Color = skin["body"]
	var accent_c: Color = skin["accent"]
	var dark_c: Color = skin["dark"]
	var eye_c: Color = skin["eye"]

	# Dark studio backdrop with radial glow matching the skin's LED eye color
	var bg_base := Color(0.06, 0.07, 0.11, 1.0)
	for y in range(H):
		for x in range(W):
			var d := Vector2(float(x - W / 2), float(y - H / 2)).length() / 56.0
			var glow := clampf(1.0 - d, 0.0, 1.0)
			var c := bg_base.lerp(eye_c.darkened(0.55), glow * 0.45)
			if x < 2 or x >= W - 2 or y < 2 or y >= H - 2:
				c = accent_c.darkened(0.15)
			img.set_pixel(x, y, c)

	# Ground pedestal reflection
	_fill_rect(img, 24, 82, 64, 6, dark_c.lightened(0.18))
	_fill_rect(img, 26, 82, 60, 2, accent_c)

	# Antenna stalk + glowing bobble orb
	_fill_rect(img, 54, 14, 4, 14, dark_c.lightened(0.1))
	_fill_circle(img, 56, 12, 6, accent_c)
	_fill_circle(img, 54, 10, 2, Color(1, 1, 1, 1))

	# Ceramic square head with subtle highlight & bottom shadow
	_fill_rect(img, 34, 26, 44, 30, body_c)
	_fill_rect(img, 34, 26, 44, 4, body_c.lightened(0.18))
	_fill_rect(img, 34, 52, 44, 4, body_c.darkened(0.18))

	# Dark LED visor + glowing twin eyes
	_fill_rect(img, 39, 32, 34, 18, dark_c)
	_fill_rect(img, 45, 36, 7, 10, eye_c)
	_fill_rect(img, 60, 36, 7, 10, eye_c)

	# Torso + hazard chest plate + floating hands + boots
	_fill_rect(img, 40, 57, 32, 18, body_c.darkened(0.06))
	_fill_rect(img, 46, 61, 20, 9, accent_c)
	_fill_circle(img, 29, 66, 6, accent_c)
	_fill_circle(img, 83, 66, 6, accent_c)
	_fill_rect(img, 41, 75, 11, 7, dark_c)
	_fill_rect(img, 60, 75, 11, 7, dark_c)

	var tex := ImageTexture.create_from_image(img)
	_preview_cache[key] = tex
	return tex


func _get_trail_preview(tr: Dictionary) -> ImageTexture:
	var key := "trail_%s" % str(tr["id"])
	if _preview_cache.has(key):
		return _preview_cache[key]

	const W := 112
	const H := 96
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var col: Color = tr["color"]
	var has_trail := str(tr["id"]) != "trail_none"
	var glow_c := col if has_trail else Color(0.32, 0.36, 0.46)

	var bg_base := Color(0.06, 0.07, 0.11, 1.0)
	for y in range(H):
		for x in range(W):
			var d := Vector2(float(x - 76), float(y - 46)).length() / 68.0
			var g := clampf(1.0 - d, 0.0, 1.0)
			var c := bg_base.lerp(glow_c.darkened(0.45), g * 0.45)
			if x < 2 or x >= W - 2 or y < 2 or y >= H - 2:
				c = glow_c.darkened(0.2)
			img.set_pixel(x, y, c)

	# Action trail cubes arcing behind mini Trix silhouette
	if has_trail:
		var pts := [
			[14, 68, 5], [24, 62, 6], [34, 54, 7], [46, 48, 8],
			[22, 74, 4], [38, 66, 5], [52, 58, 6], [62, 46, 9]
		]
		for p in pts:
			_fill_rect(img, p[0], p[1], p[2], p[2], col)
			_fill_rect(img, p[0] + 1, p[1] + 1, maxi(1, p[2] - 3), maxi(1, p[2] - 3), col.lightened(0.35))
	else:
		_fill_rect(img, 20, 46, 36, 4, Color(0.35, 0.38, 0.46))

	# Mini dashing Trix silhouette on the right
	_fill_rect(img, 70, 26, 26, 20, Color(0.95, 0.96, 0.99))
	_fill_rect(img, 74, 30, 20, 12, Color(0.12, 0.14, 0.20))
	_fill_rect(img, 82, 33, 4, 6, Color(0.22, 0.98, 0.88))
	_fill_rect(img, 89, 33, 4, 6, Color(0.22, 0.98, 0.88))
	_fill_rect(img, 73, 47, 20, 14, Color(0.92, 0.94, 0.98))
	_fill_rect(img, 77, 50, 12, 6, Color(1.0, 0.78, 0.16))

	var tex := ImageTexture.create_from_image(img)
	_preview_cache[key] = tex
	return tex


func _get_badge_preview(key_id: String, accent: Color, icon_kind: String) -> ImageTexture:
	var key := "badge_%s" % key_id
	if _preview_cache.has(key):
		return _preview_cache[key]
	const W := 112
	const H := 96
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var bg_base := Color(0.06, 0.07, 0.11, 1.0)
	for y in range(H):
		for x in range(W):
			var d := Vector2(float(x - W / 2), float(y - H / 2)).length() / 56.0
			var c := bg_base.lerp(accent.darkened(0.50), clampf(1.0 - d, 0.0, 1.0) * 0.5)
			if x < 2 or x >= W - 2 or y < 2 or y >= H - 2:
				c = accent.darkened(0.15)
			img.set_pixel(x, y, c)
	if icon_kind == "hat":
		_fill_rect(img, 36, 48, 40, 26, Color(0.92, 0.94, 0.98))
		_fill_rect(img, 42, 54, 28, 12, Color(0.12, 0.14, 0.20))
		_fill_rect(img, 47, 57, 6, 6, Color(0.22, 0.98, 0.88))
		_fill_rect(img, 59, 57, 6, 6, Color(0.22, 0.98, 0.88))
		_fill_rect(img, 32, 32, 48, 16, accent)
		_fill_rect(img, 42, 22, 28, 12, accent.lightened(0.2))
	elif icon_kind == "back":
		# Mini Trix side silhouette with glowing cape/wings/pack on the left (back)
		_fill_rect(img, 20, 34, 32, 34, accent)
		_fill_rect(img, 24, 38, 22, 24, accent.lightened(0.22))
		_fill_rect(img, 50, 28, 30, 22, Color(0.92, 0.94, 0.98))
		_fill_rect(img, 60, 33, 18, 12, Color(0.12, 0.14, 0.20))
		_fill_rect(img, 69, 36, 5, 6, Color(0.22, 0.98, 0.88))
		_fill_rect(img, 52, 52, 24, 22, Color(0.88, 0.90, 0.96))
	elif icon_kind == "burst":
		for p in [[26, 26, 10], [74, 24, 11], [52, 42, 14], [24, 66, 9], [78, 64, 10], [44, 70, 8], [66, 48, 9]]:
			_fill_rect(img, p[0], p[1], p[2], p[2], accent)
			_fill_rect(img, p[0] + 2, p[1] + 2, maxi(2, p[2] - 4), maxi(2, p[2] - 4), accent.lightened(0.35))
	else:
		# Safety Helmet shield icon
		_fill_circle(img, 56, 46, 26, accent)
		_fill_rect(img, 26, 52, 60, 10, accent.lightened(0.2))
		_fill_rect(img, 52, 26, 8, 26, Color(1, 1, 1, 1))
	var tex := ImageTexture.create_from_image(img)
	_preview_cache[key] = tex
	return tex


func _tier_color(tier: String) -> Color:
	match tier:
		"FLEX":
			return Color(1.0, 0.78, 0.20)
		"EPIC":
			return Color(0.76, 0.36, 1.0)
		"RARE":
			return Color(0.22, 0.88, 1.0)
		"STARTER":
			return Color(0.32, 0.94, 0.56)
		"ACHIEVEMENT":
			return Color(1.0, 0.90, 0.34)
		"PERK":
			return Color(0.36, 0.96, 0.64)
		_:
			return Color(0.68, 0.74, 0.82)


func _passes_filter(owned: bool) -> bool:
	if _filter_mode == 1:
		return not owned
	if _filter_mode == 2:
		return owned
	return true


func refresh() -> void:
	coins_label.text = "COINS: %d" % GameManager.coins
	skins_tab.text = "SKINS (%d)" % GameManager.SHOP_SKINS.size()
	hats_tab.text = "HATS (%d)" % GameManager.SHOP_HATS.size()
	back_tab.text = "BACK (%d)" % GameManager.SHOP_BACKS.size()
	trails_tab.text = "TRAILS (%d)" % GameManager.SHOP_TRAILS.size()
	bursts_tab.text = "BURSTS (%d)" % GameManager.SHOP_BURSTS.size()
	gear_tab.text = "GEAR (4)"

	var tabs := [skins_tab, hats_tab, back_tab, trails_tab, bursts_tab, gear_tab]
	for ti in range(tabs.size()):
		if ti == _active_tab:
			ParchmentTheme.style_wax_button(tabs[ti])
		else:
			ParchmentTheme.style_parchment_button(tabs[ti])

	var filters := [all_filter, unowned_filter, owned_filter]
	var show_filters := _active_tab != 5
	for fi in range(filters.size()):
		filters[fi].visible = show_filters
		if fi == _filter_mode:
			ParchmentTheme.style_wax_button(filters[fi])
		else:
			ParchmentTheme.style_parchment_button(filters[fi])

	var total_cosmetics := (
		GameManager.SHOP_SKINS.size() + GameManager.SHOP_HATS.size()
		+ GameManager.SHOP_BACKS.size() + GameManager.SHOP_TRAILS.size()
		+ GameManager.SHOP_BURSTS.size()
	)
	var total_owned := (
		GameManager.owned_skins.size() + GameManager.owned_hats.size()
		+ GameManager.owned_backs.size() + GameManager.owned_trails.size()
		+ GameManager.owned_bursts.size()
	)
	loadout_label.text = "COLLECTION: %d / %d  |  SLOTS: 5 ACTIVE" % [total_owned, total_cosmetics]
	if _preview_loadout_lbl != null:
		_preview_loadout_lbl.text = "LIVE 3D PREVIEW\n• Skin: %s\n• Hat: %s\n• Back: %s\n• Trail: %s\n• Burst: %s" % [
			GameManager.equipped_skin.replace("trix_", "").capitalize(),
			GameManager.equipped_hat.replace("hat_", "").capitalize(),
			GameManager.equipped_back.replace("back_", "").capitalize(),
			GameManager.equipped_trail.replace("trail_", "").capitalize(),
			GameManager.equipped_burst.replace("burst_", "").capitalize()
		]

	for c in grid.get_children():
		c.queue_free()

	if _active_tab == 0:
		for skin in GameManager.SHOP_SKINS:
			var owned := GameManager.is_skin_owned(str(skin["id"]))
			if not _passes_filter(owned):
				continue
			_add_item_card(
				str(skin["name"]), str(skin["desc"]), int(skin["price"]),
				str(skin.get("tier", "STARTER")),
				_get_skin_preview(skin), owned,
				GameManager.equipped_skin == str(skin["id"]),
				func(): GameManager.buy_or_equip_skin(str(skin["id"]))
			)
	elif _active_tab == 1:
		for hat in GameManager.SHOP_HATS:
			var owned := GameManager.is_hat_owned(str(hat["id"]))
			if not _passes_filter(owned):
				continue
			_add_item_card(
				str(hat["name"]), str(hat["desc"]), int(hat["price"]),
				str(hat.get("tier", "STARTER")),
				_get_badge_preview(str(hat["id"]), hat["color"], "hat"), owned,
				GameManager.equipped_hat == str(hat["id"]),
				func(): GameManager.buy_or_equip_hat(str(hat["id"]))
			)
	elif _active_tab == 2:
		for bk in GameManager.SHOP_BACKS:
			var owned := GameManager.is_back_owned(str(bk["id"]))
			if not _passes_filter(owned):
				continue
			_add_item_card(
				str(bk["name"]), str(bk["desc"]), int(bk["price"]),
				str(bk.get("tier", "STARTER")),
				_get_badge_preview(str(bk["id"]), bk["color"], "back"), owned,
				GameManager.equipped_back == str(bk["id"]),
				func(): GameManager.buy_or_equip_back(str(bk["id"]))
			)
	elif _active_tab == 3:
		for tr in GameManager.SHOP_TRAILS:
			var owned := GameManager.is_trail_owned(str(tr["id"]))
			if not _passes_filter(owned):
				continue
			_add_item_card(
				str(tr["name"]), str(tr["desc"]), int(tr["price"]),
				str(tr.get("tier", "STARTER")),
				_get_trail_preview(tr), owned,
				GameManager.equipped_trail == str(tr["id"]),
				func(): GameManager.buy_or_equip_trail(str(tr["id"]))
			)
	elif _active_tab == 4:
		for br in GameManager.SHOP_BURSTS:
			var owned := GameManager.is_burst_owned(str(br["id"]))
			if not _passes_filter(owned):
				continue
			_add_item_card(
				str(br["name"]), str(br["desc"]), int(br["price"]),
				str(br.get("tier", "STARTER")),
				_get_badge_preview(str(br["id"]), br["color"], "burst"), owned,
				GameManager.equipped_burst == str(br["id"]),
				func():
					if GameManager.buy_or_equip_burst(str(br["id"])):
						_on_test_burst_pressed()
			)
	else:
		_add_item_card(
			"Safety Helmet (x%d)" % GameManager.safety_helmets,
			"Single-run shield! Survives 1 spike or trap hit per stage automatically.",
			GameManager.SAFETY_HELMET_PRICE, "PERK",
			_get_badge_preview("safety_helmet", Color(0.28, 0.96, 0.52), "gear"),
			false, false,
			func(): GameManager.buy_safety_helmet()
		)
		_add_item_card(
			"Helmet 5-Pack (x%d)" % GameManager.safety_helmets,
			"Bulk discount! Stock up +5 Safety Helmets for brutal boss gauntlets.",
			GameManager.HELMET_PACK_PRICE, "RARE",
			_get_badge_preview("helmet_pack", Color(0.22, 0.88, 1.0), "gear"),
			false, false,
			func(): GameManager.buy_helmet_pack()
		)
		_add_item_card(
			"Coin Magnet Charm (x%d)" % GameManager.coin_charms,
			"Single-run charm! +50% bonus coins on your next stage clear.",
			GameManager.COIN_CHARM_PRICE, "PERK",
			_get_badge_preview("coin_charm", Color(1.0, 0.84, 0.18), "gear"),
			false, false,
			func(): GameManager.buy_coin_charm()
		)
		_add_item_card(
			"Architect's Tip Jar (%d)" % GameManager.architect_tips,
			"High-roller coin sink! Donate 500 coins to fund even meaner traps.",
			GameManager.ARCHITECT_TIP_PRICE, "FLEX",
			_get_badge_preview("tip_jar", Color(1.0, 0.36, 0.68), "gear"),
			false, false,
			func(): GameManager.buy_architect_tip()
		)


func _add_item_card(
	item_name: String, desc: String, price: int, tier: String,
	preview_tex: Texture2D, owned: bool, equipped: bool, on_action: Callable
) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(252, 256)
	var border_col := ParchmentTheme.WAX_GREEN if equipped else (ParchmentTheme.WAX_GOLD if owned else ParchmentTheme.INK_BORDER)
	card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, border_col, 0, 2))

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	m.add_child(vb)

	# Tier + Status badge row
	var badge_row := HBoxContainer.new()
	var tier_lbl := Label.new()
	tier_lbl.text = "[%s]" % tier
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_lbl.add_theme_font_size_override("font_size", 11)
	tier_lbl.add_theme_color_override("font_color", _tier_color(tier))
	badge_row.add_child(tier_lbl)

	if equipped or owned:
		var st_lbl := Label.new()
		st_lbl.text = "EQUIPPED" if equipped else "OWNED"
		st_lbl.add_theme_font_size_override("font_size", 11)
		st_lbl.add_theme_color_override("font_color", ParchmentTheme.WAX_GREEN if equipped else ParchmentTheme.ACCENT_CYAN)
		badge_row.add_child(st_lbl)
	vb.add_child(badge_row)

	# Crisp procedural character / trail preview artwork
	var preview := TextureRect.new()
	preview.texture = preview_tex
	preview.custom_minimum_size = Vector2(0, 96)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(preview)

	var nl := Label.new()
	nl.text = item_name.to_upper()
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.add_theme_font_override("font", ParchmentTheme.get_ui_font())
	nl.add_theme_font_size_override("font_size", 15)
	nl.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD if equipped else ParchmentTheme.INK_DARK)
	vb.add_child(nl)

	var dl := Label.new()
	dl.text = desc
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.add_theme_font_size_override("font_size", 12)
	dl.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
	vb.add_child(dl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 36)
	if equipped:
		btn.text = "EQUIPPED"
		btn.disabled = true
		ParchmentTheme.style_parchment_button(btn, Color(0.10, 0.24, 0.16, 0.95), ParchmentTheme.WAX_GREEN)
	elif owned:
		btn.text = "EQUIP"
		ParchmentTheme.style_parchment_button(btn, ParchmentTheme.PARCHMENT_BG, ParchmentTheme.ACCENT_CYAN)
		btn.pressed.connect(on_action)
	elif price < 0:
		btn.text = "ACHIEVEMENT ONLY"
		btn.disabled = true
		ParchmentTheme.style_parchment_button(btn, Color(0.12, 0.10, 0.16, 0.85), Color(0.45, 0.35, 0.55, 0.8))
	else:
		btn.text = "BUY (%d COINS)" % price
		var can_afford := GameManager.coins >= price
		if can_afford:
			ParchmentTheme.style_wax_button(btn)
		else:
			ParchmentTheme.style_parchment_button(btn, Color(0.14, 0.11, 0.13, 0.8), Color(0.35, 0.25, 0.28, 0.7))
		btn.pressed.connect(on_action)
	vb.add_child(btn)

	grid.add_child(card)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
