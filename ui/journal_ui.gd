extends Control

signal closed

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _active_tab: int = 0

@onready var book_panel: PanelContainer = $Center/BookPanel
@onready var tab_story: Button = $Center/BookPanel/Margin/VBox/TabBar/StoryTab
@onready var tab_notes: Button = $Center/BookPanel/Margin/VBox/TabBar/NotesTab
@onready var tab_stamps: Button = $Center/BookPanel/Margin/VBox/TabBar/StampsTab
@onready var scroll: ScrollContainer = $Center/BookPanel/Margin/VBox/Scroll
@onready var content_box: VBoxContainer = $Center/BookPanel/Margin/VBox/Scroll/ScrollPad/ContentBox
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

	GameManager.note_discovered.connect(func(_id, _t):
		if visible:
			refresh()
	)
	GameManager.deaths_changed.connect(func(_ld, _td):
		if visible:
			refresh()
	)
	GameManager.level_completed.connect(func(_l, _d, _b, _e):
		if visible:
			refresh()
	)
	refresh()


func open_journal(initial_tab: int = 0) -> void:
	visible = true
	_select_tab(initial_tab)


func _select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, 2)
	if scroll != null:
		scroll.scroll_vertical = 0
	refresh()


func refresh() -> void:
	var tabs := [tab_story, tab_notes, tab_stamps]
	for i in range(tabs.size()):
		if i == _active_tab:
			ParchmentTheme.style_wax_button(tabs[i])
		else:
			ParchmentTheme.style_parchment_button(tabs[i])

	var notes_found := GameManager.get_valid_discovered_notes_count()
	var notes_total := GameManager.ARCHITECT_NOTES.size()
	counter_label.text = "Notes Uncovered: %d / %d   |   Stages Cleared: %d / %d   |   Deaths: %d" % [
		notes_found,
		notes_total,
		GameManager.get_stages_cleared_count(),
		GameManager.TOTAL_LEVELS,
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
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(ParchmentTheme.PARCHMENT_CARD, accent_col, 8, 2))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	m.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_font_size_override("font_size", 17)
	tl.add_theme_color_override("font_color", ParchmentTheme.WAX_RED if accent_col == ParchmentTheme.WAX_RED else (ParchmentTheme.WAX_GREEN if accent_col == ParchmentTheme.WAX_GREEN else ParchmentTheme.INK_DARK))
	vb.add_child(tl)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 14)
	bl.add_theme_color_override("font_color", ParchmentTheme.INK_MUTED)
	vb.add_child(bl)

	content_box.add_child(card)


func _populate_story() -> void:
	for chap in GameManager.STORY_CHAPTERS:
		var req: int = int(chap["unlock_level"])
		if GameManager.unlocked_level >= req:
			_add_card(str(chap["title"]), str(chap["body"]), ParchmentTheme.WAX_GOLD)
		else:
			var req_info := GameManager.get_level_info(req)
			_add_card("Chapter Locked", "Reach Stage %s (%s) to unseal this page of the Workshop Dossier." % [req_info["code"], req_info["name"]], Color(0.55, 0.48, 0.40, 0.7))


func _populate_notes() -> void:
	for note in GameManager.ARCHITECT_NOTES:
		var nid := str(note["id"])
		var lvl := int(note["level"])
		var lvl_info := GameManager.get_level_info(lvl)
		if GameManager.is_note_discovered(nid):
			var text := "Signpost Lie: \"%s\"\n\n%s" % [str(note["sign_text"]).replace("\n", " "), str(note["lore"])]
			_add_card("%s — %s" % [lvl_info["code"], str(note["title"])], text, ParchmentTheme.WAX_RED)
		else:
			_add_card("%s — Undiscovered Note" % lvl_info["code"], "Inspect the Architect's hazard sign in %s %s to record this mechanism." % [lvl_info["code"], lvl_info["name"]], Color(0.55, 0.48, 0.40, 0.7))


func _populate_stamps() -> void:
	var total_cleared := GameManager.get_stages_cleared_count()
	var flawless := GameManager.get_flawless_count()
	var score := GameManager.calculate_rank_score()
	var tier := GameManager.get_rank_tier(score)
	var nemesis := GameManager.get_nemesis_trap()
	var nemesis_str := "%s (%d deaths)" % [str(nemesis["label"]), int(nemesis["count"])] if int(nemesis["count"]) > 0 else "None yet"

	_add_card(
		"Courier Dossier — Live Workshop Record",
		"Stages Cleared: %d / %d  (Flawless 0-Death Clears: %d)\nRank Tier: %s (%d PTS)  |  Coins: %d\nTotal Deaths: %d  |  #1 Nemesis Trap: %s\nArchitect Notes: %d / %d  |  Secret Stashes Found: %d" % [
			total_cleared, GameManager.TOTAL_LEVELS, flawless,
			tier, score, GameManager.coins,
			GameManager.total_deaths, nemesis_str,
			GameManager.get_valid_discovered_notes_count(), GameManager.ARCHITECT_NOTES.size(),
			GameManager.found_secrets.size()
		],
		ParchmentTheme.WAX_RED
	)

	# Show live Trap Betrayal Breakdown if any trap deaths have been recorded
	if not GameManager.deaths_by_trap.is_empty():
		var nice_names := {
			"coin_trail": "Buzzsaw Coins",
			"shy_bridge": "Shy Bridges",
			"copycat_block": "Copycat Thwomps",
			"elastic_gap": "Elastic Gaps",
			"z_pop_wall": "Z-Pop Walls",
			"reverse_conveyor": "Reverse Belts",
			"gravity_zone": "Gravity Zones",
			"shadow_mimic": "Shadow Mimics",
			"fake_checkpoint": "Fake Checkpoints",
			"fake_goal": "Fake Exits",
			"pit_fall": "Bottomless Pits",
			"hazard": "Spikes & Hazards",
		}
		var trap_lines: Array[String] = []
		for tk in GameManager.deaths_by_trap.keys():
			var c := int(GameManager.deaths_by_trap[tk])
			if c > 0:
				trap_lines.append("• %s: %d" % [str(nice_names.get(str(tk), str(tk).capitalize())), c])
		if not trap_lines.is_empty():
			_add_card("Trap Betrayal Log", "\n".join(trap_lines), ParchmentTheme.WAX_GOLD)

	# Show World 1 (Levels 1-10) + any cleared stages beyond Level 10
	var max_stage_to_list := maxi(10, GameManager.unlocked_level)
	for num in range(1, mini(max_stage_to_list, GameManager.TOTAL_LEVELS) + 1):
		var best := GameManager.get_best_deaths(num)
		if num > 10 and best < 0:
			continue
		var lvl := GameManager.get_level_info(num)
		var unlocked := num <= GameManager.unlocked_level
		var best_t := GameManager.get_best_time(num)
		var medal := GameManager.get_medal_for_time(num, best_t)
		var stamp_str := ""
		var col := ParchmentTheme.INK_BORDER
		if not unlocked:
			stamp_str = "Status: SEALED (Locked)"
			col = Color(0.55, 0.48, 0.40, 0.7)
		elif best >= 0:
			var t_str := GameManager.format_time(best_t) if best_t >= 0.0 else "--:--.--"
			var badges: Array[String] = []
			if not medal.is_empty():
				badges.append("%s MEDAL" % medal)
			if best == 0:
				badges.append("0-DEATH")
			if bool(GameManager.turbo_clears.get(num, false)):
				badges.append("TURBO")
			var badge_txt := ("  [" + " · ".join(badges) + "]") if not badges.is_empty() else ""
			stamp_str = "STAMPED — Best: %d Deaths  |  Time: %s%s" % [best, t_str, badge_txt]
			col = ParchmentTheme.WAX_GREEN
		else:
			stamp_str = "Status: Open — Awaiting First Clear"
		_add_card("%s %s (%s)" % [lvl["code"], lvl["name"], lvl["theme"]], stamp_str, col)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
