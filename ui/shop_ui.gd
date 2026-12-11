extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _active_tab: int = 0
var _preview_cache: Dictionary = {}

@onready var panel: PanelContainer = $Center/ShopPanel
@onready var title_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/Title
@onready var coins_label: Label = $Center/ShopPanel/Margin/VBox/HeaderRow/CoinsLabel
@onready var skins_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/SkinsTab
@onready var hats_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/HatsTab
@onready var trails_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/TrailsTab
@onready var bursts_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/BurstsTab
@onready var gear_tab: Button = $Center/ShopPanel/Margin/VBox/TabBar/GearTab
@onready var grid: GridContainer = $Center/ShopPanel/Margin/VBox/Scroll/ItemGrid
@onready var close_btn: Button = $Center/ShopPanel/Margin/VBox/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_display_label(title_label, 30, ParchmentTheme.WAX_GOLD, 6)
	ParchmentTheme.style_wax_button(close_btn)

	skins_tab.pressed.connect(_select_tab.bind(0))
	hats_tab.pressed.connect(_select_tab.bind(1))
	trails_tab.pressed.connect(_select_tab.bind(2))
	bursts_tab.pressed.connect(_select_tab.bind(3))
	gear_tab.pressed.connect(_select_tab.bind(4))
	close_btn.pressed.connect(_on_close_pressed)

	GameManager.coins_changed.connect(func(_c): refresh())
	GameManager.cosmetics_changed.connect(refresh)
	GameManager.helmet_changed.connect(func(_a, _s): refresh())
	refresh()


func open_shop() -> void:
	visible = true
	refresh()


func _select_tab(idx: int) -> void:
	_active_tab = idx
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


func refresh() -> void:
	coins_label.text = "COINS: %d" % GameManager.coins
	var tabs := [skins_tab, hats_tab, trails_tab, bursts_tab, gear_tab]
	for ti in range(tabs.size()):
		if ti == _active_tab:
			ParchmentTheme.style_wax_button(tabs[ti])
		else:
			ParchmentTheme.style_parchment_button(tabs[ti])

	for c in grid.get_children():
		c.queue_free()

	if _active_tab == 0:
		for skin in GameManager.SHOP_SKINS:
			_add_item_card(
				str(skin["name"]), str(skin["desc"]), int(skin["price"]),
				_get_skin_preview(skin),
				GameManager.is_skin_owned(str(skin["id"])),
				GameManager.equipped_skin == str(skin["id"]),
				func(): GameManager.buy_or_equip_skin(str(skin["id"]))
			)
	elif _active_tab == 1:
		for hat in GameManager.SHOP_HATS:
			_add_item_card(
				str(hat["name"]), str(hat["desc"]), int(hat["price"]),
				_get_badge_preview(str(hat["id"]), hat["color"], "hat"),
				GameManager.is_hat_owned(str(hat["id"])),
				GameManager.equipped_hat == str(hat["id"]),
				func(): GameManager.buy_or_equip_hat(str(hat["id"]))
			)
	elif _active_tab == 2:
		for tr in GameManager.SHOP_TRAILS:
			_add_item_card(
				str(tr["name"]), str(tr["desc"]), int(tr["price"]),
				_get_trail_preview(tr),
				GameManager.is_trail_owned(str(tr["id"])),
				GameManager.equipped_trail == str(tr["id"]),
				func(): GameManager.buy_or_equip_trail(str(tr["id"]))
			)
	elif _active_tab == 3:
		for br in GameManager.SHOP_BURSTS:
			_add_item_card(
				str(br["name"]), str(br["desc"]), int(br["price"]),
				_get_badge_preview(str(br["id"]), br["color"], "burst"),
				GameManager.is_burst_owned(str(br["id"])),
				GameManager.equipped_burst == str(br["id"]),
				func(): GameManager.buy_or_equip_burst(str(br["id"]))
			)
	else:
		var stock := GameManager.safety_helmets
		_add_item_card(
			"Safety Helmet (x%d)" % stock,
			"Single-run shield! Survives 1 spike or trap hit per stage automatically.",
			GameManager.SAFETY_HELMET_PRICE,
			_get_badge_preview("safety_helmet", Color(0.28, 0.96, 0.52), "gear"),
			false, false,
			func(): GameManager.buy_safety_helmet()
		)


func _add_item_card(
	item_name: String, desc: String, price: int,
	preview_tex: Texture2D, owned: bool, equipped: bool, on_action: Callable
) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(232, 238)
	var border_col := ParchmentTheme.WAX_GREEN if equipped else (ParchmentTheme.WAX_GOLD if owned else ParchmentTheme.INK_BORDER)
	card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, border_col, 0, 2))

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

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
