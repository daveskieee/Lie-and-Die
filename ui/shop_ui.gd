extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")
const PlayerScene := preload("res://player/Player.tscn")
const ParticleFxKit := preload("res://visuals/particle_fx_kit.gd")
const BillingManagerScript := preload("res://autoload/billing_manager.gd")

var _billing_ref: Node = null

var _active_tab: int = 0
var _filter_mode: int = 0 # 0=All, 1=Unowned, 2=Owned
var _preview_cache: Dictionary = {}

# Live 3D Dressing Room state
var _preview_turntable: Node3D
var _preview_player: Player
var _preview_loadout_lbl: Label
var _pv_skin: String = ""
var _pv_hat: String = ""
var _pv_back: String = ""
var _pv_trail: String = ""
var _pv_burst: String = ""
var _selected_slot: String = ""
var _selected_id: String = ""
var _topup_status_text: String = ""
var _topup_status_col: Color = Color(0.76, 0.84, 0.94, 0.95)
var _receipt_row: HBoxContainer
var _receipt_input: LineEdit

# Offscreen 3D Icon Studio (renders real 3D thumbnails for every item!)
var _icon_svp: SubViewport
var _icon_cam: Camera3D
var _icon_player: Player
var _icon_prop_root: Node3D
var _bake_queue: Array[Dictionary] = []
var _baking: bool = false
var _refresh_token: int = 0

@onready var panel: PanelContainer = $Center/ShopPanel
@onready var title_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/Title
@onready var coins_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/CoinsLabel
@onready var skins_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/SkinsTab
@onready var hats_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/HatsTab
@onready var back_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/BackTab
@onready var trails_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/TrailsTab
@onready var bursts_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/BurstsTab
@onready var gear_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/GearTab
@onready var topup_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/TopUpTab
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
	topup_tab.pressed.connect(_select_tab.bind(6))
	all_filter.pressed.connect(_select_filter.bind(0))
	unowned_filter.pressed.connect(_select_filter.bind(1))
	owned_filter.pressed.connect(_select_filter.bind(2))
	close_btn.pressed.connect(_on_close_pressed)

	GameManager.coins_changed.connect(func(_c): refresh())
	GameManager.cosmetics_changed.connect(func():
		_reset_preview_to_equipped()
		refresh()
	)
	GameManager.helmet_changed.connect(func(_a, _s): refresh())
	var bm := _get_billing()
	if bm != null:
		bm.products_updated.connect(func(_prods):
			if visible and _active_tab == 6:
				refresh()
		)
		bm.purchase_status_changed.connect(_on_billing_status_changed)

	_build_3d_dressing_room()
	_build_3d_icon_studio()
	_reset_preview_to_equipped()
	refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	if _preview_turntable != null:
		_preview_turntable.rotate_y(0.65 * delta)
	if _preview_player != null:
		if _preview_player._propeller_node != null:
			_preview_player._propeller_node.rotate_y(14.0 * delta)
		if _preview_player._clockwork_key_node != null:
			_preview_player._clockwork_key_node.rotate_x(3.6 * delta)
		if _preview_player._wing_left_node != null and _preview_player._wing_right_node != null:
			var flap := sin(Time.get_ticks_msec() * 0.005) * 10.0
			_preview_player._wing_left_node.rotation_degrees.y = flap
			_preview_player._wing_right_node.rotation_degrees.y = -flap


func _build_3d_dressing_room() -> void:
	var scroll := grid.get_parent() as ScrollContainer
	if scroll == null:
		return
	var vbox := scroll.get_parent() as VBoxContainer
	if vbox == null or vbox.get_node_or_null("ShopBodyRow") != null:
		return

	# Eliminate horizontal scrollbar & add clean right padding so 3 columns fit edge-to-edge
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var scroll_pad := MarginContainer.new()
	scroll_pad.name = "ScrollPad"
	scroll_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_pad.add_theme_constant_override("margin_left", 2)
	scroll_pad.add_theme_constant_override("margin_top", 2)
	scroll_pad.add_theme_constant_override("margin_right", 14)
	scroll_pad.add_theme_constant_override("margin_bottom", 4)
	scroll.remove_child(grid)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll_pad.add_child(grid)
	scroll.add_child(scroll_pad)

	var scroll_idx := scroll.get_index()
	var body_row := HBoxContainer.new()
	body_row.name = "ShopBodyRow"
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 14)

	# Left column: Live 3D Dressing Room turntable + Preview controls
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(236, 0)
	left_col.add_theme_constant_override("separation", 7)
	body_row.add_child(left_col)

	var vp_frame := PanelContainer.new()
	vp_frame.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(Color(0.05, 0.06, 0.10, 0.98), ParchmentTheme.WAX_GOLD, 8, 2))
	left_col.add_child(vp_frame)

	var vpc := SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(228, 268)
	vpc.stretch = true
	vp_frame.add_child(vpc)

	var svp := SubViewport.new()
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svp.size = Vector2i(228, 268)
	vpc.add_child(svp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.08, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.65, 0.82)
	env.ambient_light_energy = 0.95
	env_node.environment = env
	svp.add_child(env_node)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30.0, 28.0, 0.0)
	key.light_energy = 1.65
	svp.add_child(key)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	rim.light_color = Color(0.55, 0.88, 1.0)
	rim.light_energy = 0.85
	svp.add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.position = Vector3(0.0, 1.15, 4.15)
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
	_preview_player.is_preview_dummy = true
	_preview_player.position = Vector3(0.0, 0.0, 0.0)
	_preview_player.rotation_degrees.y = -32.0
	_preview_turntable.add_child(_preview_player)

	var test_burst_btn := Button.new()
	test_burst_btn.custom_minimum_size = Vector2(0, 34)
	test_burst_btn.text = "TEST DEATH BURST"
	ParchmentTheme.style_parchment_button(test_burst_btn, ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.ACCENT_CYAN)
	test_burst_btn.pressed.connect(_on_test_burst_pressed)
	left_col.add_child(test_burst_btn)

	var reset_pv_btn := Button.new()
	reset_pv_btn.custom_minimum_size = Vector2(0, 30)
	reset_pv_btn.text = "RESET TO EQUIPPED"
	ParchmentTheme.style_parchment_button(reset_pv_btn, ParchmentTheme.PARCHMENT_CARD, ParchmentTheme.WAX_GOLD)
	reset_pv_btn.pressed.connect(_reset_preview_to_equipped)
	left_col.add_child(reset_pv_btn)

	_preview_loadout_lbl = Label.new()
	_preview_loadout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_loadout_lbl.add_theme_font_size_override("font_size", 12)
	_preview_loadout_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 0.92))
	left_col.add_child(_preview_loadout_lbl)

	vbox.remove_child(scroll)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_row.add_child(scroll)
	vbox.add_child(body_row)
	vbox.move_child(body_row, scroll_idx)

	# PC Web Checkout Receipt / Order Code bar (shown on TOP-UP tab)
	_receipt_row = HBoxContainer.new()
	_receipt_row.name = "ReceiptRow"
	_receipt_row.add_theme_constant_override("separation", 8)
	_receipt_row.visible = false
	_receipt_input = LineEdit.new()
	_receipt_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_receipt_input.placeholder_text = "PC Order / Receipt Code (e.g. PayMongo/Stripe receipt or TEST-500)"
	_receipt_row.add_child(_receipt_input)
	var redeem_btn := Button.new()
	redeem_btn.custom_minimum_size = Vector2(150, 34)
	redeem_btn.text = "REDEEM RECEIPT"
	ParchmentTheme.style_wax_button(redeem_btn)
	redeem_btn.pressed.connect(func():
		var bm := _get_billing()
		if bm != null:
			bm.call("redeem_receipt_code", _receipt_input.text)
		_receipt_input.text = ""
	)
	_receipt_row.add_child(redeem_btn)
	vbox.add_child(_receipt_row)
	vbox.move_child(_receipt_row, scroll_idx + 1)


func _build_3d_icon_studio() -> void:
	_icon_svp = SubViewport.new()
	_icon_svp.name = "IconStudioVP"
	_icon_svp.own_world_3d = true
	_icon_svp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_icon_svp.size = Vector2i(144, 112)
	add_child(_icon_svp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.08, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.70, 0.86)
	env.ambient_light_energy = 1.05
	env_node.environment = env
	_icon_svp.add_child(env_node)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28.0, 32.0, 0.0)
	key.light_energy = 1.75
	_icon_svp.add_child(key)

	_icon_cam = Camera3D.new()
	_icon_cam.fov = 38.0
	_icon_cam.position = Vector3(0.0, 0.95, 3.35)
	_icon_svp.add_child(_icon_cam)

	_icon_player = PlayerScene.instantiate() as Player
	_icon_player.is_preview_dummy = true
	_icon_player.position = Vector3.ZERO
	_icon_svp.add_child(_icon_player)

	_icon_prop_root = Node3D.new()
	_icon_svp.add_child(_icon_prop_root)


func _reset_preview_to_equipped() -> void:
	_pv_skin = GameManager.equipped_skin
	_pv_hat = GameManager.equipped_hat
	_pv_back = GameManager.equipped_back
	_pv_trail = GameManager.equipped_trail
	_pv_burst = GameManager.equipped_burst
	_selected_slot = ""
	_selected_id = ""
	_sync_live_preview()
	refresh()


func _select_card_preview(slot: String, item_id: String) -> void:
	_selected_slot = slot
	_selected_id = item_id
	_preview_item(slot, item_id)
	GameManager.play_sfx("ui_click", 0.05, 0.75)
	refresh()


func _preview_item(slot: String, item_id: String) -> void:
	match slot:
		"skin":
			_pv_skin = item_id
		"hat":
			_pv_hat = item_id
		"back":
			_pv_back = item_id
			if _preview_turntable != null:
				_preview_turntable.rotation_degrees.y = 145.0 # Show Trix's back clearly!
		"trail":
			_pv_trail = item_id
		"burst":
			_pv_burst = item_id
			_sync_live_preview()
			_on_test_burst_pressed()
			return
	_sync_live_preview()


func _sync_live_preview() -> void:
	if _preview_player != null:
		_preview_player.apply_preview_cosmetics(_pv_skin, _pv_hat, _pv_back, _pv_trail)
	if _preview_loadout_lbl != null:
		_preview_loadout_lbl.text = "LIVE 3D PREVIEW (Tap card to select)\n• Skin: %s\n• Hat: %s\n• Back: %s\n• Trail: %s\n• Burst: %s" % [
			_pv_skin.replace("trix_", "").capitalize(),
			_pv_hat.replace("hat_", "").capitalize(),
			_pv_back.replace("back_", "").capitalize(),
			_pv_trail.replace("trail_", "").capitalize(),
			_pv_burst.replace("burst_", "").capitalize()
		]


func _on_test_burst_pressed() -> void:
	if _preview_turntable != null and _preview_player != null:
		var bid := _pv_burst if not _pv_burst.is_empty() else GameManager.equipped_burst
		ParticleFxKit.spawn_death_burst(
			_preview_turntable,
			Vector3(0.0, 0.85, 0.0),
			bid,
			GameManager.effects_quality,
			0.42
		)
		GameManager.play_sfx("death", 0.08, 0.75)


func _get_billing() -> Node:
	if _billing_ref != null and is_instance_valid(_billing_ref):
		return _billing_ref
	var auto_bm := get_node_or_null("/root/BillingManager")
	if auto_bm != null:
		_billing_ref = auto_bm
		return _billing_ref
	# Fallback if Godot Editor hasn't reloaded project.godot autoloads yet
	var local_bm: Node = BillingManagerScript.new()
	local_bm.name = "LocalBillingManager"
	add_child(local_bm)
	_billing_ref = local_bm
	return _billing_ref


func _on_billing_status_changed(status_text: String, status_kind: String) -> void:
	_topup_status_text = status_text
	if status_kind == "success":
		_topup_status_col = ParchmentTheme.WAX_GREEN
	elif status_kind == "pending":
		_topup_status_col = ParchmentTheme.WAX_GOLD
	elif status_kind == "error":
		_topup_status_col = Color(1.0, 0.44, 0.42)
	else:
		_topup_status_col = Color(0.76, 0.84, 0.94, 0.95)
	if visible:
		refresh()


func open_shop() -> void:
	visible = true
	_reset_preview_to_equipped()
	refresh()


func _select_tab(idx: int) -> void:
	_active_tab = idx
	refresh()


func _select_filter(mode: int) -> void:
	_filter_mode = mode
	refresh()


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
	_refresh_token += 1
	_bake_queue.clear()

	coins_label.text = "COINS: %d" % GameManager.coins
	skins_tab.text = "SKINS (%d)" % GameManager.SHOP_SKINS.size()
	hats_tab.text = "HATS (%d)" % GameManager.SHOP_HATS.size()
	back_tab.text = "BACK (%d)" % GameManager.SHOP_BACKS.size()
	trails_tab.text = "TRAILS (%d)" % GameManager.SHOP_TRAILS.size()
	bursts_tab.text = "BURSTS (%d)" % GameManager.SHOP_BURSTS.size()
	gear_tab.text = "GEAR (4)"
	topup_tab.text = "TOP-UP (₱)"

	var tabs := [skins_tab, hats_tab, back_tab, trails_tab, bursts_tab, gear_tab, topup_tab]
	for ti in range(tabs.size()):
		if ti == _active_tab:
			ParchmentTheme.style_wax_button(tabs[ti])
		else:
			ParchmentTheme.style_parchment_button(tabs[ti])

	var filters := [all_filter, unowned_filter, owned_filter]
	var show_filters := _active_tab < 5
	if _receipt_row != null:
		_receipt_row.visible = (_active_tab == 6)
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
	loadout_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 0.92))
	loadout_label.text = "COLLECTION: %d / %d  |  SLOTS: 5 ACTIVE" % [total_owned, total_cosmetics]
	_sync_live_preview()

	for c in grid.get_children():
		c.queue_free()

	if _active_tab == 0:
		for skin in GameManager.SHOP_SKINS:
			var sid := str(skin["id"])
			var owned := GameManager.is_skin_owned(sid)
			if not _passes_filter(owned):
				continue
			_add_item_card(
				"skin", sid, str(skin["name"]), str(skin["desc"]), int(skin["price"]),
				str(skin.get("tier", "STARTER")), skin["accent"], owned,
				GameManager.equipped_skin == sid,
				func(): GameManager.buy_or_equip_skin(sid)
			)
	elif _active_tab == 1:
		for hat in GameManager.SHOP_HATS:
			var hid := str(hat["id"])
			var owned := GameManager.is_hat_owned(hid)
			if not _passes_filter(owned):
				continue
			_add_item_card(
				"hat", hid, str(hat["name"]), str(hat["desc"]), int(hat["price"]),
				str(hat.get("tier", "STARTER")), hat["color"], owned,
				GameManager.equipped_hat == hid,
				func(): GameManager.buy_or_equip_hat(hid)
			)
	elif _active_tab == 2:
		for bk in GameManager.SHOP_BACKS:
			var bkid := str(bk["id"])
			var owned := GameManager.is_back_owned(bkid)
			if not _passes_filter(owned):
				continue
			_add_item_card(
				"back", bkid, str(bk["name"]), str(bk["desc"]), int(bk["price"]),
				str(bk.get("tier", "STARTER")), bk["color"], owned,
				GameManager.equipped_back == bkid,
				func(): GameManager.buy_or_equip_back(bkid)
			)
	elif _active_tab == 3:
		for tr in GameManager.SHOP_TRAILS:
			var tid := str(tr["id"])
			var owned := GameManager.is_trail_owned(tid)
			if not _passes_filter(owned):
				continue
			_add_item_card(
				"trail", tid, str(tr["name"]), str(tr["desc"]), int(tr["price"]),
				str(tr.get("tier", "STARTER")), tr["color"], owned,
				GameManager.equipped_trail == tid,
				func(): GameManager.buy_or_equip_trail(tid)
			)
	elif _active_tab == 4:
		for br in GameManager.SHOP_BURSTS:
			var bid := str(br["id"])
			var owned := GameManager.is_burst_owned(bid)
			if not _passes_filter(owned):
				continue
			_add_item_card(
				"burst", bid, str(br["name"]), str(br["desc"]), int(br["price"]),
				str(br.get("tier", "STARTER")), br["color"], owned,
				GameManager.equipped_burst == bid,
				func():
					if GameManager.buy_or_equip_burst(bid):
						_preview_item("burst", bid)
			)
	elif _active_tab == 5:
		_add_item_card(
			"gear", "gear_helmet", "Safety Helmet (x%d)" % GameManager.safety_helmets,
			"Single-run shield! Survives 1 spike or trap hit per stage automatically.",
			GameManager.SAFETY_HELMET_PRICE, "PERK", Color(0.28, 0.96, 0.52),
			false, false, func(): GameManager.buy_safety_helmet()
		)
		_add_item_card(
			"gear", "gear_pack", "Helmet 5-Pack (x%d)" % GameManager.safety_helmets,
			"Bulk discount! Stock up +5 Safety Helmets for brutal boss gauntlets.",
			GameManager.HELMET_PACK_PRICE, "RARE", Color(0.22, 0.88, 1.0),
			false, false, func(): GameManager.buy_helmet_pack()
		)
		_add_item_card(
			"gear", "gear_charm", "Coin Magnet Charm (x%d)" % GameManager.coin_charms,
			"Single-run charm! +50% bonus coins on your next stage clear.",
			GameManager.COIN_CHARM_PRICE, "PERK", Color(1.0, 0.84, 0.18),
			false, false, func(): GameManager.buy_coin_charm()
		)
		_add_item_card(
			"gear", "gear_tip", "Architect's Tip Jar (%d)" % GameManager.architect_tips,
			"High-roller coin sink! Donate 500 coins to fund even meaner traps.",
			GameManager.ARCHITECT_TIP_PRICE, "FLEX", Color(1.0, 0.36, 0.68),
			false, false, func(): GameManager.buy_architect_tip()
		)
	else:
		# Top-Up (Google Play Billing / PC Web Checkout / Sandbox) Tab
		var bm := _get_billing()
		var status_msg := _topup_status_text if not _topup_status_text.is_empty() else (
			"%s  |  Cosmetics & gear only — rankings stay 100%% skill-based." % (str(bm.call("get_store_status_label")) if bm != null else "Store Unavailable")
		)
		loadout_label.text = status_msg
		loadout_label.add_theme_color_override("font_color", _topup_status_col)
		var prods: Array = bm.call("get_products") if bm != null else []
		for prod in prods:
			var pid := str(prod["product_id"])
			var disp_price := str(prod["display_price"])
			_add_item_card(
				"topup", pid, "%s (%d COINS)" % [str(prod["name"]), int(prod["coins"])],
				str(prod["desc"]), int(prod["coins"]), str(prod["tier"]),
				prod["color"], false, false,
				func():
					var b := _get_billing()
					if b != null:
						b.call("purchase_product", pid),
				disp_price
			)

	if visible and not _bake_queue.is_empty() and not _baking:
		_process_icon_bake_queue(_refresh_token)


func _add_item_card(
	slot: String, item_id: String, item_name: String, desc: String, price: int, tier: String,
	accent_col: Color, owned: bool, equipped: bool, on_action: Callable, custom_price_label: String = ""
) -> void:
	var is_selected := (_selected_slot == slot and _selected_id == item_id)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 248)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var border_col := ParchmentTheme.ACCENT_CYAN if is_selected else (ParchmentTheme.WAX_GREEN if equipped else (ParchmentTheme.WAX_GOLD if owned else ParchmentTheme.INK_BORDER))
	card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, border_col, 0, 3 if is_selected else 2))
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_select_card_preview(slot, item_id)
		elif ev is InputEventScreenTouch and ev.pressed:
			_select_card_preview(slot, item_id)
	)

	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_bottom", 8)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.add_theme_constant_override("separation", 4)
	m.add_child(vb)

	var badge_row := HBoxContainer.new()
	badge_row.mouse_filter = Control.MOUSE_FILTER_PASS
	var tier_lbl := Label.new()
	tier_lbl.text = "[%s]" % tier
	tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_lbl.add_theme_font_size_override("font_size", 11)
	tier_lbl.add_theme_color_override("font_color", _tier_color(tier))
	badge_row.add_child(tier_lbl)

	if is_selected or equipped or owned:
		var st_lbl := Label.new()
		if is_selected:
			st_lbl.text = "SELECTED"
			st_lbl.add_theme_color_override("font_color", ParchmentTheme.ACCENT_CYAN)
		elif equipped:
			st_lbl.text = "EQUIPPED"
			st_lbl.add_theme_color_override("font_color", ParchmentTheme.WAX_GREEN)
		else:
			st_lbl.text = "OWNED"
			st_lbl.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD)
		st_lbl.add_theme_font_size_override("font_size", 11)
		badge_row.add_child(st_lbl)
	vb.add_child(badge_row)

	# Real 3D Rendered Item Icon!
	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(0, 96)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var cache_key := "%s_%s" % [slot, item_id]
	if _preview_cache.has(cache_key):
		preview.texture = _preview_cache[cache_key]
	else:
		_bake_queue.append({"key": cache_key, "slot": slot, "id": item_id, "color": accent_col, "rect": preview})
	vb.add_child(preview)

	var nl := Label.new()
	nl.text = item_name.to_upper()
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.add_theme_font_override("font", ParchmentTheme.get_ui_font())
	nl.add_theme_font_size_override("font_size", 14)
	nl.add_theme_color_override("font_color", ParchmentTheme.WAX_GOLD if equipped else ParchmentTheme.INK_DARK)
	vb.add_child(nl)

	var dl := Label.new()
	dl.text = desc
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.add_theme_font_size_override("font_size", 11)
	dl.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
	vb.add_child(dl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 34)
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
	elif not custom_price_label.is_empty():
		btn.text = "TOP-UP (%s)" % custom_price_label
		ParchmentTheme.style_wax_button(btn)
		btn.pressed.connect(on_action)
	else:
		btn.text = "BUY (%d COINS)" % price
		if GameManager.coins >= price:
			ParchmentTheme.style_wax_button(btn)
		else:
			ParchmentTheme.style_parchment_button(btn, Color(0.14, 0.11, 0.13, 0.8), Color(0.35, 0.25, 0.28, 0.7))
		btn.pressed.connect(on_action)
	vb.add_child(btn)

	grid.add_child(card)


func _process_icon_bake_queue(token: int) -> void:
	if _icon_svp == null or _icon_player == null:
		return
	_baking = true
	while not _bake_queue.is_empty():
		if token != _refresh_token or not is_inside_tree():
			break
		var job: Dictionary = _bake_queue.pop_front()
		var key: String = str(job["key"])
		var slot: String = str(job["slot"])
		var item_id: String = str(job["id"])
		var col: Color = job["color"]
		var rect: TextureRect = job["rect"]

		if not _preview_cache.has(key):
			_setup_icon_stage(slot, item_id, col)
			_icon_svp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not is_inside_tree():
				break
			var img := _icon_svp.get_texture().get_image()
			if img != null and not img.is_empty():
				_preview_cache[key] = ImageTexture.create_from_image(img)

		if is_instance_valid(rect) and _preview_cache.has(key):
			rect.texture = _preview_cache[key]
	_baking = false


func _setup_icon_stage(slot: String, item_id: String, accent: Color) -> void:
	for c in _icon_prop_root.get_children():
		c.queue_free()

	if slot == "skin":
		_icon_player.visible = true
		_icon_player.rotation_degrees = Vector3(0.0, -32.0, 0.0)
		_icon_player.apply_preview_cosmetics(item_id, "hat_none", "back_none", "trail_none")
		_icon_cam.position = Vector3(0.0, 0.92, 3.15)
		_icon_cam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	elif slot == "hat":
		_icon_player.visible = true
		_icon_player.rotation_degrees = Vector3(0.0, -28.0, 0.0)
		_icon_player.apply_preview_cosmetics("trix_default", item_id, "back_none", "trail_none")
		_icon_cam.position = Vector3(0.0, 1.48, 2.25)
		_icon_cam.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	elif slot == "back":
		_icon_player.visible = true
		_icon_player.rotation_degrees = Vector3(0.0, 138.0, 0.0)
		_icon_player.apply_preview_cosmetics("trix_default", "hat_none", item_id, "trail_none")
		_icon_cam.position = Vector3(0.0, 0.92, 2.85)
		_icon_cam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	elif slot == "trail":
		_icon_player.visible = true
		_icon_player.rotation_degrees = Vector3(0.0, -25.0, 0.0)
		_icon_player.apply_preview_cosmetics("trix_default", "hat_none", "back_none", item_id)
		_icon_cam.position = Vector3(0.0, 1.05, 3.25)
		_icon_cam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
		_spawn_3d_fx_prop(item_id, accent, true)
	elif slot == "burst":
		_icon_player.visible = false
		_icon_cam.position = Vector3(0.0, 0.85, 2.85)
		_icon_cam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
		_spawn_3d_fx_prop(item_id, accent, false)
	elif slot == "topup":
		_icon_player.visible = false
		_icon_cam.position = Vector3(0.0, 0.80, 2.65)
		_icon_cam.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
		_spawn_3d_topup_prop(item_id, accent)
	else:
		# Real 3D Gear items (Safety Helmet, 5-Pack, Coin Charm, Tip Jar)
		_icon_player.visible = false
		_icon_cam.position = Vector3(0.0, 0.80, 2.55)
		_icon_cam.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
		_spawn_3d_gear_prop(item_id, accent)


func _spawn_3d_fx_prop(item_id: String, accent: Color, is_trail: bool) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 1.6
	var offsets := [
		Vector3(-0.75, 0.72, 0.0), Vector3(-0.35, 1.15, 0.2), Vector3(0.35, 1.25, -0.1),
		Vector3(0.75, 0.80, 0.15), Vector3(0.0, 0.88, 0.35), Vector3(-0.45, 0.45, 0.1), Vector3(0.45, 0.45, -0.1)
	]
	for idx in range(offsets.size()):
		var mi := MeshInstance3D.new()
		if item_id == "trail_plasma":
			var tm := TorusMesh.new()
			tm.inner_radius = 0.14
			tm.outer_radius = 0.22
			tm.material = mat
			mi.mesh = tm
		elif item_id == "burst_coins":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.22
			cm.height = 0.06
			cm.material = mat
			mi.mesh = cm
			mi.rotation_degrees = Vector3(65.0, idx * 35.0, 20.0)
		elif item_id == "trail_stars" or item_id == "trail_shadow" or item_id == "burst_smoke":
			var sm := SphereMesh.new()
			sm.radius = 0.22 if ("shadow" in item_id or "smoke" in item_id) else 0.14
			sm.height = sm.radius * 2.0
			sm.material = mat
			mi.mesh = sm
		elif item_id == "burst_confetti" or item_id == "trail_rainbow" or item_id == "trail_sakura":
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.04, 0.18)
			var cmat := mat.duplicate() as StandardMaterial3D
			var cols := [Color(1.0, 0.26, 0.56), Color(1.0, 0.84, 0.18), Color(0.24, 0.96, 0.58), Color(0.20, 0.88, 1.0)]
			cmat.albedo_color = cols[idx % cols.size()]
			cmat.emission = cmat.albedo_color
			bm.material = cmat
			mi.mesh = bm
			mi.rotation_degrees = Vector3(idx * 25.0, idx * 40.0, idx * 30.0)
		else:
			var pm := PrismMesh.new()
			pm.size = Vector3(0.22, 0.34, 0.18)
			pm.material = mat
			mi.mesh = pm
			mi.rotation_degrees = Vector3(idx * 22.0, idx * 35.0, idx * 42.0)
		mi.position = offsets[idx] + (Vector3(-0.35, 0.0, -0.25) if is_trail else Vector3.ZERO)
		_icon_prop_root.add_child(mi)


func _spawn_3d_topup_prop(pack_id: String, accent: Color) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.84, 0.18)
	gold.metallic = 0.88
	gold.roughness = 0.18
	gold.emission_enabled = true
	gold.emission = accent
	gold.emission_energy_multiplier = 0.45

	var stacks := 1 if pack_id == "coins_500" else (2 if pack_id == "coins_1500" else 4)
	for s in range(stacks):
		var sx := (float(s) - float(stacks - 1) * 0.5) * 0.48
		var coins_high := 2 + s
		for c in range(coins_high):
			var coin := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.24
			cm.bottom_radius = 0.24
			cm.height = 0.10
			cm.radial_segments = 14
			cm.material = gold
			coin.mesh = cm
			coin.position = Vector3(sx, 0.32 + float(c) * 0.13, -absf(sx) * 0.25)
			_icon_prop_root.add_child(coin)


func _spawn_3d_gear_prop(item_id: String, accent: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.metallic = 0.45
	mat.roughness = 0.25
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 0.55

	if item_id == "gear_helmet" or item_id == "gear_pack":
		var count := 1 if item_id == "gear_helmet" else 3
		for i in range(count):
			var off_x := (float(i) - float(count - 1) * 0.5) * 0.55
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.42
			sm.height = 0.52
			sm.is_hemisphere = true
			sm.material = mat
			dome.mesh = sm
			dome.position = Vector3(off_x, 0.65, -absf(off_x) * 0.3)
			_icon_prop_root.add_child(dome)
			var brim := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.50
			bm.bottom_radius = 0.52
			bm.height = 0.08
			bm.material = mat
			brim.mesh = bm
			brim.position = Vector3(off_x, 0.65, -absf(off_x) * 0.3)
			_icon_prop_root.add_child(brim)
	elif item_id == "gear_charm":
		var coin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.54
		cm.bottom_radius = 0.54
		cm.height = 0.16
		cm.material = mat
		coin.mesh = cm
		coin.position = Vector3(0.0, 0.78, 0.0)
		coin.rotation_degrees = Vector3(82.0, 24.0, 0.0)
		_icon_prop_root.add_child(coin)
	else:
		var jar := MeshInstance3D.new()
		var jm := CylinderMesh.new()
		jm.top_radius = 0.38
		jm.bottom_radius = 0.46
		jm.height = 0.82
		jm.material = mat
		jar.mesh = jm
		jar.position = Vector3(0.0, 0.75, 0.0)
		_icon_prop_root.add_child(jar)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
