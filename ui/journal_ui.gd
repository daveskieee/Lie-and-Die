extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _active_tab: int = 0

@onready var book_panel: PanelContainer = $Center/BookPanel
@onready var tab_story: Button = $Center/BookPanel/Margin/VBox/TabBar/StoryTab
@onready var tab_notes: Button = $Center/BookPanel/Margin/VBox/TabBar/NotesTab
@onready var tab_stamps: Button = $Center/BookPanel/Margin/VBox/TabBar/StampsTab
@onready var content_box: VBoxContainer = $Center/BookPanel/Margin/VBox/Scroll/ContentBox
@onready var close_button: Button = $Center/BookPanel/Margin/VBox/Footer/CloseButton
@onready var counter_label: Label = $Center/BookPanel/Margin/VBox/Footer/CounterLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	book_panel.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel())
	ParchmentTheme.style_wax_button(close_button)

	tab_story.pressed.connect(_select_tab.bind(0))
	tab_notes.pressed.connect(_select_tab.bind(1))
	tab_stamps.pressed.connect(_select_tab.bind(2))
	close_button.pressed.connect(_on_close_pressed)

	refresh()


func open_journal(initial_tab: int = 0) -> void:
	visible = true
	_select_tab(initial_tab)


func _select_tab(idx: int) -> void:
	_active_tab = idx
	refresh()


func refresh() -> void:
	var tabs := [tab_story, tab_notes, tab_stamps]
	for i in range(tabs.size()):
		if i == _active_tab:
			ParchmentTheme.style_wax_button(tabs[i])
		else:
			ParchmentTheme.style_parchment_button(tabs[i])

	counter_label.text = "Notes Uncovered: %d / %d   |   Total Deaths: %d" % [
		GameManager.discovered_notes.size(),
		GameManager.ARCHITECT_NOTES.size(),
		GameManager.total_deaths
	]

	for c in content_box.get_children():
		c.queue_free()

	match _active_tab:
		0:
			_populate_story()
		1:
			_populate_notes()
		2:
			_populate_stamps()


func _add_card(title: String, body: String, accent_col: Color = ParchmentTheme.INK_BORDER) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, accent_col, 8, 2))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	m.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 18)
	tl.add_theme_color_override("font_color", ParchmentTheme.WAX_RED if accent_col == ParchmentTheme.WAX_RED else ParchmentTheme.INK_DARK)
	vb.add_child(tl)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 15)
	bl.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
	vb.add_child(bl)

	content_box.add_child(card)


func _populate_story() -> void:
	for chap in GameManager.STORY_CHAPTERS:
		var req: int = int(chap["unlock_level"])
		if GameManager.unlocked_level >= req:
			_add_card(str(chap["title"]), str(chap["body"]), ParchmentTheme.INK_BORDER)
		else:
			_add_card("Chapter Locked", "Reach Level %d to unseal this page of the Architect's Workshop." % req, Color(0.55, 0.48, 0.40, 0.7))


func _populate_notes() -> void:
	for note in GameManager.ARCHITECT_NOTES:
		var nid := str(note["id"])
		var lvl := int(note["level"])
		var lvl_info := GameManager.get_level_info(lvl)
		if GameManager.is_note_discovered(nid):
			var text := "Signpost Lie: \"%s\"\n\n%s" % [str(note["sign_text"]).replace("\n", " "), str(note["lore"])]
			_add_card("%s — %s" % [lvl_info["code"], str(note["title"])], text, ParchmentTheme.WAX_RED)
		else:
			_add_card("%s — Undiscovered Note" % lvl_info["code"], "Inspect the Architect's wooden sign in %s %s to record this mechanism." % [lvl_info["code"], lvl_info["name"]], Color(0.55, 0.48, 0.40, 0.7))


func _populate_stamps() -> void:
	var cleared := 0
	for lvl in GameManager.LEVELS:
		if GameManager.get_best_deaths(int(lvl["num"])) >= 0:
			cleared += 1
	_add_card(
		"Courier Dossier — Wax Seal Record",
		"Levels Cleared: %d / 10\nTotal Workshop Deaths: %d\nArchitect Notes Logged: %d / %d" % [
			cleared, GameManager.total_deaths, GameManager.discovered_notes.size(), GameManager.ARCHITECT_NOTES.size()
		],
		ParchmentTheme.WAX_RED
	)

	for lvl in GameManager.LEVELS:
		var num := int(lvl["num"])
		var best := GameManager.get_best_deaths(num)
		var unlocked := num <= GameManager.unlocked_level
		var stamp_str := ""
		var col := ParchmentTheme.INK_BORDER
		if not unlocked:
			stamp_str = "Status: SEALED (Locked)"
			col = Color(0.55, 0.48, 0.40, 0.7)
		elif best >= 0:
			stamp_str = "WAX STAMPED — Best Run: %d Deaths" % best
			col = ParchmentTheme.WAX_GREEN
		else:
			stamp_str = "Status: Open — Awaiting First Clear"
		_add_card("%s %s (%s)" % [lvl["code"], lvl["name"], lvl["theme"]], stamp_str, col)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
