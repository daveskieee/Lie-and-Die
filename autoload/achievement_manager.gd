extends Node

signal achievement_unlocked(ach: Dictionary)
signal achievements_changed

const SAVE_PATH := "user://save_data.cfg"
const TOAST_SCENE := preload("res://ui/AchievementToast.tscn")

const ACHIEVEMENTS: Array[Dictionary] = [
	{
		"id": "ach_first_lie", "title": "Trust Issues", "category": "Traps",
		"desc": "Fall for your first mutating trap.", "target": 1,
		"reward_coins": 20, "reward_kind": "", "reward_id": "", "reward_label": "+20 Coins"
	},
	{
		"id": "ach_trap_magnet", "title": "Trap Connoisseur", "category": "Traps",
		"desc": "Trigger 15 mutating traps.", "target": 15,
		"reward_coins": 40, "reward_kind": "", "reward_id": "", "reward_label": "+40 Coins"
	},
	{
		"id": "ach_first_clear", "title": "First Stamp", "category": "Mastery",
		"desc": "Complete your first stage.", "target": 1,
		"reward_coins": 25, "reward_kind": "", "reward_id": "", "reward_label": "+25 Coins"
	},
	{
		"id": "ach_world1_clear", "title": "Workshop Graduate", "category": "Mastery",
		"desc": "Clear 10 different stages.", "target": 10,
		"reward_coins": 75, "reward_kind": "hat", "reward_id": "hat_halo", "reward_label": "+75 Coins + Golden Halo Hat"
	},
	{
		"id": "ach_flawless_1", "title": "Untouched", "category": "Mastery",
		"desc": "Clear any stage with 0 deaths.", "target": 1,
		"reward_coins": 50, "reward_kind": "", "reward_id": "", "reward_label": "+50 Coins"
	},
	{
		"id": "ach_flawless_5", "title": "Ghost Courier", "category": "Mastery",
		"desc": "Clear 5 different stages with 0 deaths.", "target": 5,
		"reward_coins": 100, "reward_kind": "trail", "reward_id": "trail_prism", "reward_label": "+100 Coins + Champion Aura"
	},
	{
		"id": "ach_speed_gold", "title": "Speed Demon", "category": "Speedrun",
		"desc": "Earn a GOLD speedrun medal on any stage.", "target": 1,
		"reward_coins": 45, "reward_kind": "", "reward_id": "", "reward_label": "+45 Coins"
	},
	{
		"id": "ach_speed_5", "title": "Clockwork Flash", "category": "Speedrun",
		"desc": "Earn 5 GOLD speedrun medals.", "target": 5,
		"reward_coins": 100, "reward_kind": "", "reward_id": "", "reward_label": "+100 Coins"
	},
	{
		"id": "ach_deaths_10", "title": "Persistent", "category": "Mastery",
		"desc": "Die 10 times and keep running.", "target": 10,
		"reward_coins": 20, "reward_kind": "", "reward_id": "", "reward_label": "+20 Coins"
	},
	{
		"id": "ach_deaths_50", "title": "Crash-Test Legend", "category": "Mastery",
		"desc": "Survive 50 total deaths.", "target": 50,
		"reward_coins": 60, "reward_kind": "hat", "reward_id": "hat_bandaid", "reward_label": "+60 Coins + Battle Bandage Hat"
	},
	{
		"id": "ach_coins_100", "title": "Brass Baron", "category": "Economy",
		"desc": "Collect 100 lifetime coins.", "target": 100,
		"reward_coins": 35, "reward_kind": "", "reward_id": "", "reward_label": "+35 Coins"
	},
	{
		"id": "ach_shop_1", "title": "First Purchase", "category": "Economy",
		"desc": "Buy your first item in Liar's Emporium.", "target": 1,
		"reward_coins": 25, "reward_kind": "", "reward_id": "", "reward_label": "+25 Coins"
	},
]

var progress: Dictionary = {} # id -> int
var unlocked: Dictionary = {} # id -> bool
var claimed: Dictionary = {} # id -> bool

var _last_coins_seen: int = 0
var _lifetime_coins: int = 0
var _toast: CanvasLayer


func _ready() -> void:
	load_achievements()
	_last_coins_seen = GameManager.coins
	_toast = TOAST_SCENE.instantiate() as CanvasLayer
	_toast.name = "AchievementToast"
	add_child(_toast)

	GameManager.trap_mutated.connect(_on_trap_mutated)
	GameManager.player_died.connect(_on_player_died)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.cosmetics_changed.connect(_on_shop_activity)
	GameManager.helmet_changed.connect(func(_a, _s): _on_shop_activity())


func _on_trap_mutated(_trap_type: String, _quip: String) -> void:
	_increment("ach_first_lie", 1)
	_increment("ach_trap_magnet", 1)


func _on_player_died(_taunt: String) -> void:
	_set_progress("ach_deaths_10", GameManager.total_deaths)
	_set_progress("ach_deaths_50", GameManager.total_deaths)


func _on_level_completed(_lvl: int, _deaths: int, _best: int, _end: bool) -> void:
	var cleared := GameManager.get_stages_cleared_count()
	var flawless := GameManager.get_flawless_count()
	var golds := _count_gold_medals()
	_set_progress("ach_first_clear", cleared)
	_set_progress("ach_world1_clear", cleared)
	_set_progress("ach_flawless_1", flawless)
	_set_progress("ach_flawless_5", flawless)
	_set_progress("ach_speed_gold", golds)
	_set_progress("ach_speed_5", golds)


func _on_coins_changed(new_total: int) -> void:
	if new_total > _last_coins_seen:
		_lifetime_coins += (new_total - _last_coins_seen)
		_set_progress("ach_coins_100", _lifetime_coins)
	_last_coins_seen = new_total


func _on_shop_activity() -> void:
	var bought := (
		maxi(0, GameManager.owned_skins.size() - 1)
		+ maxi(0, GameManager.owned_trails.size() - 1)
		+ maxi(0, GameManager.owned_hats.size() - 1)
		+ maxi(0, GameManager.owned_backs.size() - 1)
		+ maxi(0, GameManager.owned_bursts.size() - 1)
		+ (1 if GameManager.safety_helmets > 0 else 0)
		+ (1 if GameManager.coin_charms > 0 else 0)
		+ (1 if GameManager.architect_tips > 0 else 0)
	)
	if bought > 0:
		_set_progress("ach_shop_1", bought)


func _count_gold_medals() -> int:
	var c := 0
	for k in GameManager.best_time_per_level.keys():
		if GameManager.get_medal_for_time(int(k), float(GameManager.best_time_per_level[k])) == "GOLD":
			c += 1
	return c


func _increment(ach_id: String, amount: int) -> void:
	var cur := int(progress.get(ach_id, 0))
	_set_progress(ach_id, cur + amount)


func _set_progress(ach_id: String, val: int) -> void:
	var def := _find_def(ach_id)
	if def.is_empty():
		return
	var target := int(def["target"])
	var clamped := mini(val, target)
	if clamped <= int(progress.get(ach_id, 0)) and bool(unlocked.get(ach_id, false)):
		return
	progress[ach_id] = maxi(int(progress.get(ach_id, 0)), clamped)
	if int(progress[ach_id]) >= target and not bool(unlocked.get(ach_id, false)):
		_unlock_achievement(def)
	else:
		save_achievements()
		achievements_changed.emit()


func _unlock_achievement(def: Dictionary) -> void:
	var ach_id := str(def["id"])
	unlocked[ach_id] = true
	if not bool(claimed.get(ach_id, false)):
		claimed[ach_id] = true
		var bonus_coins := int(def.get("reward_coins", 0))
		if bonus_coins > 0:
			GameManager.add_coins(bonus_coins)
		var rkind := str(def.get("reward_kind", ""))
		var rid := str(def.get("reward_id", ""))
		if not rkind.is_empty() and not rid.is_empty() and GameManager.has_method("unlock_cosmetic_reward"):
			GameManager.call("unlock_cosmetic_reward", rkind, rid)
	save_achievements()
	GameManager.play_sfx("achievement", 0.04, 0.90)
	if _toast != null and _toast.has_method("show_unlock"):
		_toast.call("show_unlock", str(def["title"]), str(def["reward_label"]))
	achievement_unlocked.emit(def)
	achievements_changed.emit()


func _find_def(ach_id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if str(a["id"]) == ach_id:
			return a
	return {}


func get_unlocked_count() -> int:
	var c := 0
	for a in ACHIEVEMENTS:
		if bool(unlocked.get(str(a["id"]), false)):
			c += 1
	return c


func get_progress(ach_id: String) -> int:
	return int(progress.get(ach_id, 0))


func is_unlocked(ach_id: String) -> bool:
	return bool(unlocked.get(ach_id, false))


func save_achievements() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH) # Preserve all existing GameManager sections!
	cfg.set_value("achievements", "lifetime_coins", _lifetime_coins)
	for a in ACHIEVEMENTS:
		var aid := str(a["id"])
		cfg.set_value("achievements", "prog_%s" % aid, int(progress.get(aid, 0)))
		cfg.set_value("achievements", "unl_%s" % aid, bool(unlocked.get(aid, false)))
		cfg.set_value("achievements", "clm_%s" % aid, bool(claimed.get(aid, false)))
	cfg.save(SAVE_PATH)


func load_achievements() -> void:
	progress.clear()
	unlocked.clear()
	claimed.clear()
	_lifetime_coins = 0
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	_lifetime_coins = int(cfg.get_value("achievements", "lifetime_coins", 0))
	for a in ACHIEVEMENTS:
		var aid := str(a["id"])
		progress[aid] = int(cfg.get_value("achievements", "prog_%s" % aid, 0))
		unlocked[aid] = bool(cfg.get_value("achievements", "unl_%s" % aid, false))
		claimed[aid] = bool(cfg.get_value("achievements", "clm_%s" % aid, false))
