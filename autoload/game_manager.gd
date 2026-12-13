extends Node

signal deaths_changed(level_deaths: int, total_deaths: int)
signal player_died(taunt: String)
signal level_completed(level_num: int, deaths: int, best_deaths: int, is_campaign_end: bool)
signal camera_shake_requested(intensity: float, duration: float)
signal fake_victory_banner_triggered(active: bool)
signal fake_ui_bait_triggered(title: String, subtitle: String)
signal note_discovered(note_id: String, title: String)
signal trap_mutated(trap_type: String, quip: String)
signal settings_changed
signal touch_layout_changed
signal graphics_changed
signal coins_changed(total_coins: int)
signal cosmetics_changed
signal helmet_changed(active: bool, stock: int)

const SfxSynthScript := preload("res://autoload/sfx_synth.gd")
const MusicSynthScript := preload("res://autoload/music_synth.gd")
const InputPrompts := preload("res://ui/input_prompts.gd")
const SAVE_PATH := "user://save_data.cfg"

const TOTAL_LEVELS := 100

const WORLD_THEMES: Array[Dictionary] = [
	{"world": 1, "name": "Emerald Workshop", "theme": "Grassland", "hazard_note": "Est. Survival: 18% — 'Welcome to the lies.'"},
	{"world": 2, "name": "Clockwork Foundry", "theme": "Steel Factory", "hazard_note": "Est. Survival: 14% — 'Conveyors love reversing mid-jump.'"},
	{"world": 3, "name": "Amethyst Cavern", "theme": "Crystal Cave", "hazard_note": "Est. Survival: 11% — 'Up is down. Ceiling is floor.'"},
	{"world": 4, "name": "Obsidian Abyss", "theme": "Deep Abyss", "hazard_note": "Est. Survival: 9% — 'Your shadow is 1.2s behind you.'"},
	{"world": 5, "name": "Sunken Ruins", "theme": "Ruined Temple", "hazard_note": "Est. Survival: 7% — 'Half the checkpoints are rigged.'"},
	{"world": 6, "name": "Magma Core", "theme": "Lava Core", "hazard_note": "Est. Survival: 6% — 'Climb fast. The floor is rising.'"},
	{"world": 7, "name": "Frostbite Peak", "theme": "Glacier Ice", "hazard_note": "Est. Survival: 5% — 'Slippery belts & hidden ice walls.'"},
	{"world": 8, "name": "Cyber Grid", "theme": "Neon Matrix", "hazard_note": "Est. Survival: 4% — 'Z-Pop walls & gravity flips.'"},
	{"world": 9, "name": "Sky Citadel", "theme": "Cloud Fortress", "hazard_note": "Est. Survival: 2% — 'Shy bridges over endless sky.'"},
	{"world": 10, "name": "Architect's Throne", "theme": "Throne Room", "hazard_note": "Est. Survival: 1% — 'Every trap at once. Good luck.'"},
]

const STAGE_ADJECTIVES: Array[String] = [
	"Deceptive", "Rigged", "Shifting", "Cursed", "Treacherous",
	"Sneaky", "Wicked", "Lethal", "Shattered", "Final"
]

const STAGE_NOUNS: Array[String] = [
	"Steps", "Crossing", "Gauntlet", "Corridor", "Leap",
	"Ascent", "Labyrinth", "Trial", "Drop", "Betrayal"
]

const LEVELS: Array[Dictionary] = [
	{"num": 1, "code": "1-1", "name": "First Steps", "theme": "Grassland", "path": "res://levels/Level1.tscn", "hazard_note": "Est. First-Try Survival: 18% — 'Coins are totally friendly!'"},
	{"num": 2, "code": "1-2", "name": "Block Party", "theme": "Sunset Hills", "path": "res://levels/Level2.tscn", "hazard_note": "Est. First-Try Survival: 12% — 'Mystery blocks hold warm hugs.'"},
	{"num": 3, "code": "1-3", "name": "Assembly Line", "theme": "Steel Factory", "path": "res://levels/Level3.tscn", "hazard_note": "Est. First-Try Survival: 10% — 'Belts never change their mind.'"},
	{"num": 4, "code": "1-4", "name": "Depth Perception", "theme": "Neon Foundry", "path": "res://levels/Level4.tscn", "hazard_note": "Est. First-Try Survival: 9% — 'Background walls stay in the back.'"},
	{"num": 5, "code": "1-5", "name": "Upside Down", "theme": "Crystal Cave", "path": "res://levels/Level5.tscn", "hazard_note": "Est. First-Try Survival: 8% — 'Gravity is merely a suggestion.'"},
	{"num": 6, "code": "1-6", "name": "Echo Chamber", "theme": "Deep Abyss", "path": "res://levels/Level6.tscn", "hazard_note": "Est. First-Try Survival: 7% — 'Do not stop to tie your laces.'"},
	{"num": 7, "code": "1-7", "name": "Safe Haven?", "theme": "Ruined Temple", "path": "res://levels/Level7.tscn", "hazard_note": "Est. First-Try Survival: 6% — 'Half of these flags are lying.'"},
	{"num": 8, "code": "1-8", "name": "Trust Issues", "theme": "Lava Core", "path": "res://levels/Level8.tscn", "hazard_note": "Est. First-Try Survival: 5% — 'The floor is rising. Good luck!'"},
	{"num": 9, "code": "1-9", "name": "The Gauntlet", "theme": "Royal Fortress", "path": "res://levels/Level9.tscn", "hazard_note": "Est. First-Try Survival: 3% — 'Every contraption at once.'"},
	{"num": 10, "code": "1-10", "name": "Final Betrayal", "theme": "Throne Room", "path": "res://levels/Level10.tscn", "hazard_note": "Est. First-Try Survival: 1% — 'Do NOT celebrate too early.'"},
]

const TRAP_QUIPS: Dictionary = {
	"coin_trail": ["Shiny brass bites back!", "Those weren't coins!", "Buzzsaw surprise!"],
	"shy_bridge": ["Stage fright!", "The bridge got shy!", "Floor? What floor?"],
	"copycat_block": ["Not a prize block!", "Mind the spikes!", "Clockwork Thwomp!"],
	"elastic_gap": ["Missed it by THAT much!", "Ledge? I barely knew her!", "Stretch your legs!"],
	"z_pop_wall": ["Surprise from Z = -5!", "Scenery says hello!", "Watch the depth!"],
	"reverse_conveyor": ["Wrong way, courier!", "Mid-air betrayal!", "Brass rollers reversed!"],
	"gravity_zone": ["Hold onto your cap!", "Ceiling is the new floor!", "Up is down!"],
	"shadow_mimic": ["Your shadow wants a hug!", "Keep moving!", "Don't look back!"],
	"fake_checkpoint": ["Trusted the wrong flag!", "False sanctuary!", "Spring-loaded hospitality!"],
	"fake_goal": ["Celebrated too soon!", "The exit is a lie!", "Look out below!"],
}

const STORY_CHAPTERS: Array[Dictionary] = [
	{
		"unlock_level": 1,
		"title": "Chapter I — Enter Trix, Crash-Test Trickster",
		"body": "Built for durability and armed with a glowing spring-antenna beacon, Trix awakens inside the Architect's Workshop. Every yellow hazard sign offers friendly advice—and every single one is a carefully engineered lie."
	},
	{
		"unlock_level": 3,
		"title": "Chapter II — Gears of Misdirection",
		"body": "Beyond the felt meadows and cardboard hills lies the Steel Factory and Neon Foundry. Here, brass conveyor belts reverse mid-leap and riveted walls lunge out of Z = -5 to ambush unsuspecting runners."
	},
	{
		"unlock_level": 5,
		"title": "Chapter III — Upside-Down Echoes",
		"body": "The Architect grew bored of ordinary gravity. In the Crystal Cave and Deep Abyss, ceilings become floors while your own dark Shadow Mimic trails 1.2 seconds behind every footstep."
	},
	{
		"unlock_level": 7,
		"title": "Chapter IV — False Sanctuaries",
		"body": "Even golden checkpoint flags have been rigged with spring-loaded spikes. Above the rising magma of the Lava Core, the only real safety is sharp timing and healthy skepticism."
	},
	{
		"unlock_level": 9,
		"title": "Chapter V — The Architect's Throne",
		"body": "Every mutating contraption converges in the Royal Fortress and Throne Room—and beyond Stage 10, 90 escalating World trials await. Even the grand 'VICTORY!' banner hangs by a frayed thread."
	},
]

const ARCHITECT_NOTES: Array[Dictionary] = [
	{
		"id": "note_coin_trail",
		"level": 1,
		"title": "Helpful Coin Arc",
		"sign_text": "Free Brass Coins!\nCollect All Five!",
		"lore": "Architect's Margin Note: 'Couriers cannot resist shiny brass. Wire the first coin to spin the other four into serrated buzzsaws. Hilarious every time.'"
	},
	{
		"id": "note_copycat_block",
		"level": 2,
		"title": "Mystery Prize Blocks",
		"sign_text": "Bump From Below\nFor A Surprise!",
		"lore": "Architect's Margin Note: 'Traditional mystery blocks dispense treats. Mine flip over, sprout steel spikes, and slam down like a clockwork Thwomp.'"
	},
	{
		"id": "note_reverse_conveyor",
		"level": 3,
		"title": "Helpful Factory Belts",
		"sign_text": "Ride The Belt!\nJump For Speed!",
		"lore": "Architect's Margin Note: 'The moment their stitched boots leave the conveyor, reverse the brass rollers mid-air. Momentum is such a fickle friend.'"
	},
	{
		"id": "note_z_pop_wall",
		"level": 4,
		"title": "Background Scenery",
		"sign_text": "Pretty Props Only!\nPay No Mind!",
		"lore": "Architect's Margin Note: 'They always assume the Z = -5 backdrop is harmless decoration. Let the painted walls lunge forward to Z = 0.'"
	},
	{
		"id": "note_gravity_zone",
		"level": 5,
		"title": "Crystal Updraft",
		"sign_text": "Float Gently Up!\nCeiling Is Safe!",
		"lore": "Architect's Margin Note: 'Inverting gravity disorients them nicely—especially when we hang inverted buzzsaw coin trails along the velvet ceiling.'"
	},
	{
		"id": "note_shadow_mimic",
		"level": 6,
		"title": "Echoing Footsteps",
		"sign_text": "Take Your Time!\nAdmire The View!",
		"lore": "Architect's Margin Note: 'A dark felt echo trails 1.2 seconds behind every step. Stopping to catch your breath is strictly fatal.'"
	},
	{
		"id": "note_fake_checkpoint",
		"level": 7,
		"title": "Cozy Checkpoints",
		"sign_text": "Rest At The Flag!\nProgress Saved!",
		"lore": "Architect's Margin Note: 'Half the flags are real stitched sanctuaries. The other half conceal spring-loaded spikes and backward catapults.'"
	},
	{
		"id": "note_rising_lava",
		"level": 8,
		"title": "Warm Workshop Floor",
		"sign_text": "Solid Bridges Ahead!\nNo Need To Rush!",
		"lore": "Architect's Margin Note: 'Combine shy retracting cardboard bridges with elastic ledges above rising magma. Watch the little lantern bob!'"
	},
	{
		"id": "note_gauntlet",
		"level": 9,
		"title": "The Grand Rehearsal",
		"sign_text": "Almost Home!\nSmooth Sailing!",
		"lore": "Architect's Margin Note: 'Every single contraption in one corridor. If the courier survives this, they have earned an audience in the Throne Room.'"
	},
	{
		"id": "note_final_betrayal",
		"level": 10,
		"title": "The Victory Banner",
		"sign_text": "CONGRATULATIONS!\nStep Under The Sign!",
		"lore": "Architect's Margin Note: 'My finest joke: rig the giant wooden VICTORY banner to drop directly onto the finish line before unlocking the real exit.'"
	},
]

const MILESTONE_ROASTS: Dictionary = {
	5: "Five deaths already? Maybe try opening your eyes!",
	10: "Double digits! At this rate we will be here all night.",
	15: "Are you testing the floor with your face on purpose?",
	20: "Twenty deaths. The jump button is right there, buddy.",
	30: "Thirty deaths! Even the traps are starting to feel bad for you.",
	50: "Fifty deaths! Should I turn on easy mode? Oh wait, there isn't one.",
}

const TAUNTS: Array[String] = [
	"You really trusted that sign?",
	"Skill issue. Try again.",
	"The game literally has Lie in the title.",
	"Gravity one, you zero.",
	"Did you actually expect fairness?",
	"Fool me once, shame on me. Fool me twelve times, yikes.",
	"That looked painful. Do it again!",
	"Your thumbs are crying right now.",
	"Not even close, honestly.",
	"Have you tried NOT dying?",
	"Trust nobody. Especially not shiny things.",
	"Plot twist: everything here hates you.",
	"Speedrun strat: dying faster.",
	"Oh, you thought that flag was safe? Cute.",
	"Another death for the highlight reel!",
	"Blink and you will miss your own dignity.",
	"Certified rage-bait victim.",
	"Was that a jump or a cry for help?",
	"Pro tip: the floor is a liar.",
	"Respawning your fragile ego."
]

const SHOP_SKINS: Array[Dictionary] = [
	{
		"id": "trix_default", "name": "Crash-Test Classic", "price": 0, "tier": "FREE",
		"desc": "Factory-fresh ceramic white & hazard gold.",
		"body": Color(0.95, 0.96, 0.99), "accent": Color(1.0, 0.78, 0.16),
		"dark": Color(0.13, 0.15, 0.21), "eye": Color(0.22, 0.98, 0.88)
	},
	{
		"id": "trix_crimson", "name": "Rage Quit Red", "price": 90, "tier": "STARTER",
		"desc": "Painted crimson so the traps match your mood.",
		"body": Color(0.90, 0.16, 0.22), "accent": Color(1.0, 0.84, 0.16),
		"dark": Color(0.10, 0.08, 0.10), "eye": Color(1.0, 0.90, 0.22)
	},
	{
		"id": "trix_cyber", "name": "Neon Overdrive", "price": 180, "tier": "STARTER",
		"desc": "Midnight navy shell with electric cyan visor.",
		"body": Color(0.14, 0.18, 0.34), "accent": Color(0.96, 0.20, 0.68),
		"dark": Color(0.06, 0.08, 0.16), "eye": Color(0.18, 0.96, 1.0)
	},
	{
		"id": "trix_toxic", "name": "Acid Hazard", "price": 320, "tier": "RARE",
		"desc": "Stealth charcoal frame with glowing lime core.",
		"body": Color(0.18, 0.20, 0.22), "accent": Color(0.56, 1.0, 0.18),
		"dark": Color(0.07, 0.09, 0.08), "eye": Color(0.50, 1.0, 0.22)
	},
	{
		"id": "trix_emerald", "name": "Jade Relic", "price": 550, "tier": "RARE",
		"desc": "Ancient temple jade plating with brass inlays.",
		"body": Color(0.10, 0.64, 0.44), "accent": Color(1.0, 0.82, 0.28),
		"dark": Color(0.05, 0.18, 0.14), "eye": Color(0.45, 1.0, 0.72)
	},
	{
		"id": "trix_shadow", "name": "Shadow Mimic", "price": 850, "tier": "EPIC",
		"desc": "Become the dark echo that haunted the Abyss.",
		"body": Color(0.16, 0.08, 0.26), "accent": Color(0.68, 0.24, 1.0),
		"dark": Color(0.06, 0.03, 0.10), "eye": Color(1.0, 0.16, 0.24)
	},
	{
		"id": "trix_gold", "name": "Solid Gold Ego", "price": 1400, "tier": "EPIC",
		"desc": "24-karat flex. Still dies in one hit.",
		"body": Color(1.0, 0.80, 0.20), "accent": Color(1.0, 0.96, 0.72),
		"dark": Color(0.22, 0.16, 0.06), "eye": Color(1.0, 1.0, 1.0)
	},
	{
		"id": "trix_obsidian", "name": "Obsidian Chrome", "price": 2400, "tier": "FLEX",
		"desc": "Mirror-black volcanic alloy with plasma trim.",
		"body": Color(0.08, 0.09, 0.13), "accent": Color(1.0, 0.26, 0.62),
		"dark": Color(0.02, 0.02, 0.04), "eye": Color(1.0, 0.36, 0.72)
	},
	{
		"id": "trix_diamond", "name": "Diamond Sovereign", "price": 4500, "tier": "FLEX",
		"desc": "Crystalline billionaire chassis. Ultimate flex.",
		"body": Color(0.76, 0.96, 1.0), "accent": Color(0.32, 0.88, 1.0),
		"dark": Color(0.14, 0.24, 0.34), "eye": Color(1.0, 0.96, 0.52)
	},
]

const SHOP_TRAILS: Array[Dictionary] = [
	{"id": "trail_none", "name": "No Aura", "price": 0, "tier": "FREE", "desc": "Clean default movement & skin lantern.", "color": Color(0.45, 0.48, 0.55)},
	{"id": "trail_gold", "name": "Ember Sparks", "price": 120, "tier": "STARTER", "desc": "Velocity-aligned brass sparks & warm amber lantern.", "color": Color(1.0, 0.82, 0.20)},
	{"id": "trail_cyan", "name": "Stitch Thread", "price": 240, "tier": "STARTER", "desc": "Elongated neon stitch dashes & cyan lantern.", "color": Color(0.18, 0.96, 1.0)},
	{"id": "trail_sakura", "name": "Blossom Petals", "price": 460, "tier": "RARE", "desc": "Drifting pink paper petals & rose lantern.", "color": Color(1.0, 0.58, 0.78)},
	{"id": "trail_rainbow", "name": "Paper Confetti", "price": 720, "tier": "RARE", "desc": "Tumbling multi-color confetti slips & party lantern.", "color": Color(1.0, 0.45, 0.90)},
	{"id": "trail_shadow", "name": "Shadow Mist", "price": 1100, "tier": "EPIC", "desc": "Soft rising violet smoke puffs & void lantern.", "color": Color(0.56, 0.18, 0.95)},
	{"id": "trail_stars", "name": "Starlight Orbs", "price": 1900, "tier": "EPIC", "desc": "Floating golden starlight orbs & celestial lantern.", "color": Color(1.0, 0.94, 0.55)},
	{"id": "trail_plasma", "name": "Plasma Rings", "price": 3600, "tier": "FLEX", "desc": "Expanding neon torus rings & hyper-magenta lantern.", "color": Color(0.98, 0.22, 0.94)},
	{"id": "trail_prism", "name": "Champion Aura", "price": -1, "tier": "ACHIEVEMENT", "desc": "Achievement Reward: Clear 5 stages with 0 deaths.", "color": Color(1.0, 0.92, 0.36)},
]

const SHOP_HATS: Array[Dictionary] = [
	{"id": "hat_none", "name": "No Hat", "price": 0, "tier": "FREE", "desc": "Classic bare antenna look.", "color": Color(0.45, 0.48, 0.55)},
	{"id": "hat_hardhat", "name": "Hard Hat", "price": 75, "tier": "STARTER", "desc": "OSHA-approved yellow construction helmet.", "color": Color(1.0, 0.80, 0.12)},
	{"id": "hat_paperbag", "name": "Paper Bag", "price": 110, "tier": "STARTER", "desc": "Hide your shame after 20 deaths.", "color": Color(0.76, 0.56, 0.34)},
	{"id": "hat_chef", "name": "Master Chef Toque", "price": 220, "tier": "STARTER", "desc": "Cooking up fresh rage-quits daily.", "color": Color(0.98, 0.98, 1.0)},
	{"id": "hat_propeller", "name": "Propeller Cap", "price": 340, "tier": "RARE", "desc": "Spinning rainbow beanie (no extra lift).", "color": Color(0.22, 0.86, 1.0)},
	{"id": "hat_tophat", "name": "Architect Top Hat", "price": 520, "tier": "RARE", "desc": "Dapper silk topper with a brass ribbon.", "color": Color(0.18, 0.18, 0.24)},
	{"id": "hat_horns", "name": "Devil Horns", "price": 680, "tier": "RARE", "desc": "Match the Architect's mischievous energy.", "color": Color(0.96, 0.18, 0.24)},
	{"id": "hat_viking", "name": "Iron Viking Helm", "price": 950, "tier": "EPIC", "desc": "Forged iron dome with twin curved horns.", "color": Color(0.68, 0.74, 0.82)},
	{"id": "hat_wizard", "name": "Arcane Wizard Hat", "price": 1350, "tier": "EPIC", "desc": "Pointed indigo wizard cap with gold star band.", "color": Color(0.38, 0.24, 0.92)},
	{"id": "hat_tv", "name": "Retro CRT Head", "price": 2200, "tier": "FLEX", "desc": "Boxy vintage monitor crown with bunny ears.", "color": Color(0.32, 0.92, 0.76)},
	{"id": "hat_crown", "name": "Royal Crown", "price": 3500, "tier": "FLEX", "desc": "24-karat crown for certified trap royalty.", "color": Color(1.0, 0.84, 0.18)},
	{"id": "hat_halo", "name": "Golden Halo", "price": -1, "tier": "ACHIEVEMENT", "desc": "Achievement Reward: Clear 10 different stages.", "color": Color(1.0, 0.92, 0.32)},
	{"id": "hat_bandaid", "name": "Battle Bandage", "price": -1, "tier": "ACHIEVEMENT", "desc": "Achievement Reward: Survive 50 total deaths.", "color": Color(0.96, 0.92, 0.84)},
]

const SHOP_BACKS: Array[Dictionary] = [
	{"id": "back_none", "name": "No Back Gear", "price": 0, "tier": "FREE", "desc": "Clean silhouette with nothing on your back.", "color": Color(0.45, 0.48, 0.55)},
	{"id": "back_scarf", "name": "Patchwork Scarf", "price": 140, "tier": "STARTER", "desc": "Warm crimson stitched scarf trailing behind Trix.", "color": Color(0.94, 0.26, 0.30)},
	{"id": "back_cape", "name": "Hero Cape", "price": 380, "tier": "RARE", "desc": "Royal crimson & gold fluttering cape.", "color": Color(0.86, 0.14, 0.24)},
	{"id": "back_sword", "name": "Cardboard Sword", "price": 620, "tier": "RARE", "desc": "Oversized craft broadsword strapped diagonally.", "color": Color(0.80, 0.62, 0.38)},
	{"id": "back_clockwork", "name": "Wind-Up Key", "price": 980, "tier": "EPIC", "desc": "Spinning oversized brass clockwork key.", "color": Color(1.0, 0.78, 0.20)},
	{"id": "back_jetpack", "name": "Twin Brass Jetpack", "price": 1800, "tier": "EPIC", "desc": "Dual foundry thrusters with glowing cyan nozzles.", "color": Color(0.22, 0.90, 1.0)},
	{"id": "back_wings", "name": "Seraph Mech Wings", "price": 3200, "tier": "FLEX", "desc": "Articulated glowing golden-white wing blades.", "color": Color(1.0, 0.94, 0.60)},
]

const SHOP_BURSTS: Array[Dictionary] = [
	{"id": "burst_default", "name": "Classic Sparks", "price": 0, "tier": "FREE", "desc": "Standard red crash-test shard burst.", "color": Color(1.0, 0.25, 0.20)},
	{"id": "burst_confetti", "name": "Confetti Pop", "price": 180, "tier": "STARTER", "desc": "Party-time tumbling pastel confetti explosion!", "color": Color(1.0, 0.42, 0.78)},
	{"id": "burst_hearts", "name": "Heartbreak Pop", "price": 380, "tier": "RARE", "desc": "Floating neon pink heartbreak shards!", "color": Color(1.0, 0.22, 0.56)},
	{"id": "burst_pixel", "name": "Pixel Shatter", "price": 640, "tier": "RARE", "desc": "Retro neon cyan & magenta glitch shatter.", "color": Color(0.18, 0.96, 1.0)},
	{"id": "burst_smoke", "name": "Phantom Poof", "price": 1050, "tier": "EPIC", "desc": "Vanish in a dramatic billowing shadow smoke cloud!", "color": Color(0.56, 0.20, 0.96)},
	{"id": "burst_coins", "name": "Coin Fountain", "price": 1750, "tier": "EPIC", "desc": "Explode into a spinning fountain of brass coins!", "color": Color(1.0, 0.84, 0.18)},
	{"id": "burst_nova", "name": "Supernova Shock", "price": 3200, "tier": "FLEX", "desc": "Blinding golden-cyan star shards & shockwave!", "color": Color(0.32, 0.96, 1.0)},
]

const SAFETY_HELMET_PRICE := 80
const HELMET_PACK_PRICE := 350
const COIN_CHARM_PRICE := 150
const ARCHITECT_TIP_PRICE := 500

var total_deaths: int = 0
var level_deaths: int = 0
var unlocked_level: int = 1
var current_level: int = 1
var best_deaths_per_level: Dictionary = {} # int -> int
var best_time_per_level: Dictionary = {} # int -> float (seconds)
var top_times_per_level: Dictionary = {} # int -> Array[float] (top 3 fastest)
var turbo_clears: Dictionary = {} # int -> bool
var deaths_by_trap: Dictionary = {} # String -> int
var found_secrets: Array[String] = []
var turbo_challenge_enabled: bool = false
var daily_mode: bool = false
var daily_seed_code: int = 0
var daily_best_date: String = ""
var daily_best_time: float = -1.0
var gauntlet_mode: bool = false
var gauntlet_streak: int = 0
var gauntlet_lives: int = 3
var best_gauntlet_streak: int = 0
var current_run_time: float = 0.0
var last_clear_time: float = 0.0
var last_clear_medal: String = ""
var last_clear_coins_earned: int = 0
var _last_trap_threat: String = "hazard"
var _last_trap_threat_msec: int = 0
var discovered_notes: Array[String] = []

# Player profile & ranking
const DEFAULT_LEADERBOARD_URL := "https://lie-and-die-default-rtdb.asia-southeast1.firebasedatabase.app/leaderboard.json"
var player_name: String = "Courier"
var player_age: int = 0
var profile_registered: bool = false
var leaderboard_url: String = DEFAULT_LEADERBOARD_URL

# Currency & Cosmetics Shop (Liar's Emporium)
var coins: int = 0
var owned_skins: Array[String] = ["trix_default"]
var equipped_skin: String = "trix_default"
var owned_trails: Array[String] = ["trail_none"]
var equipped_trail: String = "trail_none"
var owned_hats: Array[String] = ["hat_none"]
var equipped_hat: String = "hat_none"
var owned_backs: Array[String] = ["back_none"]
var equipped_back: String = "back_none"
var owned_bursts: Array[String] = ["burst_default"]
var equipped_burst: String = "burst_default"
var safety_helmets: int = 0
var helmet_active_this_run: bool = false
var coin_charms: int = 0
var charm_active_this_run: bool = false
var architect_tips: int = 0

# Settings
var screen_shake_scale: float = 1.0
var master_volume: float = 0.85
var music_volume: float = 0.45
var sfx_volume: float = 0.85
var fullscreen: bool = false
var voice_taunts_enabled: bool = true
var haptics_enabled: bool = true

var _tts_voice_id: String = ""
var _last_quip_speak_msec: int = 0

# Customizable mobile touch controls (normalized 0..1 screen positions)
const DEFAULT_TOUCH_OFFSETS := {
	"left": Vector2(0.08, 0.84),
	"right": Vector2(0.20, 0.84),
	"retry": Vector2(0.79, 0.85),
	"jump": Vector2(0.90, 0.82),
}
var touch_scale: float = 1.0
var touch_opacity: float = 0.88
var touch_offsets: Dictionary = DEFAULT_TOUCH_OFFSETS.duplicate(true)

# Chipset-analyzed & customizable graphics settings
var graphics_auto_configured: bool = false
var detected_gpu_name: String = "Unknown GPU"
var recommended_preset: String = "MEDIUM"
var graphics_preset: String = "MEDIUM" # LOW, MEDIUM, HIGH, CUSTOM
var render_scale: float = 1.0 # 0.65 .. 1.0
var shadow_quality: int = 1 # 0=Off, 1=Medium, 2=High
var effects_quality: int = 1 # 0=Low, 1=Medium, 2=High
var target_fps: int = 60 # 30, 60, 120

var _last_taunt_index: int = -1
var _taunt_deck: Array[int] = []
var _spoken_traps_this_level: Dictionary = {}
var _sfx: Node
var _music: Node
var _voice_player: AudioStreamPlayer
var _voice_cache: Dictionary = {}
var _voice_preload_queue: Array[String] = []
var _save_dirty: bool = false
var _save_cooldown: float = 0.0


func _ready() -> void:
	_sfx = SfxSynthScript.new()
	_sfx.name = "SfxSynth"
	add_child(_sfx)
	_music = MusicSynthScript.new()
	_music.name = "MusicSynth"
	add_child(_music)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "VoiceAnnouncer"
	_voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_voice_player)
	_ensure_input_actions()
	InputPrompts.ensure_gamepad_bindings()
	load_progress()
	_analyze_chipset()
	if not graphics_auto_configured:
		apply_graphics_preset(recommended_preset, false)
		graphics_auto_configured = true
		save_progress()
	apply_settings()
	apply_graphics()
	_queue_voice_preloads()


func _queue_voice_preloads() -> void:
	for i in range(TAUNTS.size()):
		_voice_preload_queue.append("taunt_%d" % i)
	for m in [5, 10, 15, 20, 30, 50]:
		_voice_preload_queue.append("milestone_%d" % m)
	for t in ["coin_trail", "shy_bridge", "copycat_block", "elastic_gap", "z_pop_wall", "reverse_conveyor", "gravity_zone", "shadow_mimic", "fake_checkpoint", "fake_goal"]:
		_voice_preload_queue.append("trap_%s" % t)
	for s in ["clear_zero", "clear_few", "clear_many", "campaign_win", "shop_skin", "shop_trail", "voice_test"]:
		_voice_preload_queue.append(s)


func _process(delta: float) -> void:
	# Warm-cache 1 small voice clip per frame in the background so dying NEVER stutters on disk/APK read!
	if not _voice_preload_queue.is_empty():
		var key: String = _voice_preload_queue.pop_front()
		if not _voice_cache.has(key):
			var path := "res://audio/voices/%s.mp3" % key
			if ResourceLoader.exists(path):
				_voice_cache[key] = load(path)

	# Debounced save flush so rapid deaths never freeze mobile flash storage
	if _save_dirty:
		_save_cooldown -= delta
		if _save_cooldown <= 0.0:
			_save_dirty = false
			save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _save_dirty:
			_save_dirty = false
			save_progress()


func mark_save_dirty() -> void:
	_save_dirty = true
	_save_cooldown = 2.5


func _analyze_chipset() -> void:
	var adapter := RenderingServer.get_video_adapter_name()
	if adapter.is_empty():
		adapter = RenderingServer.get_video_adapter_vendor()
	detected_gpu_name = adapter if not adapter.is_empty() else "Generic GPU"
	var lower := detected_gpu_name.to_lower()
	var is_mobile := OS.has_feature("mobile")
	var cores := OS.get_processor_count()

	if is_mobile:
		# Flagship mobile chipsets (Snapdragon 8 Gen 1+, Dimensity 9000+, Apple A15+/M-series, Xclipse)
		if (
			"adreno (tm) 7" in lower or "adreno 7" in lower or "adreno (tm) 8" in lower or "adreno 8" in lower
			or "immortalis" in lower or "mali-g715" in lower or "mali-g720" in lower or "mali-g925" in lower
			or "xclipse" in lower or "apple a15" in lower or "apple a16" in lower or "apple a17" in lower
			or "apple a18" in lower or "apple m" in lower
		):
			recommended_preset = "HIGH"
		# Mid-range mobile chipsets (Snapdragon 6/7/8xx Adreno 6xx, Mali-G68/G77/G78/G610/G615)
		elif (
			"adreno (tm) 6" in lower or "adreno 6" in lower
			or "mali-g77" in lower or "mali-g78" in lower or "mali-g68" in lower
			or "mali-g610" in lower or "mali-g615" in lower or "apple a13" in lower or "apple a14" in lower
		):
			recommended_preset = "MEDIUM"
		# Entry-level or older mobile GPUs
		elif cores <= 4 or "powervr" in lower or "mali-t" in lower or "mali-g5" in lower or "adreno 5" in lower or "adreno (tm) 5" in lower:
			recommended_preset = "LOW"
		else:
			recommended_preset = "MEDIUM"
	else:
		# Desktop GPU tiers
		if "rtx" in lower or "gtx" in lower or "radeon rx" in lower or "arc" in lower or "apple m" in lower:
			recommended_preset = "HIGH"
		elif "intel" in lower or "vega" in lower or "uhd" in lower or "iris" in lower:
			recommended_preset = "MEDIUM"
		else:
			recommended_preset = "HIGH"


func apply_graphics_preset(preset_name: String, should_save: bool = true) -> void:
	var is_mobile := OS.has_feature("mobile")
	graphics_preset = preset_name
	match preset_name:
		"LOW":
			render_scale = 0.75 if is_mobile else 0.80
			shadow_quality = 0
			effects_quality = 0
			target_fps = 60
		"MEDIUM":
			render_scale = 0.85 if is_mobile else 0.90
			shadow_quality = 1
			effects_quality = 1
			target_fps = 60
		"HIGH":
			render_scale = 0.95 if is_mobile else 1.0
			shadow_quality = 1 if is_mobile else 2
			effects_quality = 2
			target_fps = 60
	apply_graphics()
	if should_save:
		save_progress()


func set_custom_graphics(p_scale: float, p_shadows: int, p_effects: int, p_fps: int) -> void:
	graphics_preset = "CUSTOM"
	render_scale = clampf(p_scale, 0.65, 1.0)
	shadow_quality = clampi(p_shadows, 0, 2)
	effects_quality = clampi(p_effects, 0, 2)
	target_fps = p_fps
	apply_graphics()
	save_progress()


func apply_graphics() -> void:
	Engine.max_fps = target_fps
	var vp := get_viewport()
	if vp != null:
		var is_mobile := OS.has_feature("mobile")
		vp.scaling_3d_scale = clampf(render_scale, 0.65, 1.0)
		if effects_quality <= 0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		elif effects_quality == 1:
			vp.msaa_3d = Viewport.MSAA_DISABLED if is_mobile else Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		else:
			vp.msaa_3d = Viewport.MSAA_2X if is_mobile else Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	graphics_changed.emit()


func play_voice_clip(clip_key: String, interrupt: bool = true) -> void:
	if not voice_taunts_enabled or _voice_player == null:
		return
	if master_volume <= 0.01:
		return
	if not interrupt and _voice_player.playing:
		return
	var stream: AudioStream = null
	if _voice_cache.has(clip_key):
		stream = _voice_cache[clip_key]
	else:
		var path := "res://audio/voices/%s.mp3" % clip_key
		if ResourceLoader.exists(path):
			stream = load(path)
			_voice_cache[clip_key] = stream
	if stream == null:
		return
	_voice_player.stop()
	_voice_player.stream = stream
	_voice_player.volume_db = linear_to_db(clampf(master_volume, 0.01, 1.0))
	_voice_player.pitch_scale = randf_range(0.97, 1.04)
	_voice_player.play()


func stop_voice() -> void:
	if _voice_player != null:
		_voice_player.stop()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.06, volume_scale: float = 1.0) -> void:
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play(sfx_name, pitch_jitter, volume_scale)


func notify_trap_mutated(trap_type: String) -> void:
	_last_trap_threat = trap_type
	_last_trap_threat_msec = Time.get_ticks_msec()
	var list: Array = TRAP_QUIPS.get(trap_type, ["Watch out!"])
	var quip := str(list[randi() % list.size()])
	trap_mutated.emit(trap_type, quip)
	# Speak each trap's voice quip at most ONCE per stage so it never feels repetitive!
	if _spoken_traps_this_level.has(trap_type):
		return
	_spoken_traps_this_level[trap_type] = true
	var now := Time.get_ticks_msec()
	if trap_type == "fake_goal":
		_last_quip_speak_msec = now
		play_voice_clip("trap_fake_goal", true)
	elif now - _last_quip_speak_msec >= 2400:
		_last_quip_speak_msec = now
		play_voice_clip("trap_%s" % trap_type, false)


func _ensure_input_actions() -> void:
	var action_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"restart": [KEY_R],
		"open_journal": [KEY_TAB]
	}
	for action_name: String in action_keys:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		InputMap.action_erase_events(action_name)
		for key_code: Key in action_keys[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key_code
			InputMap.action_add_event(action_name, ev)


func get_level_info(level_num: int) -> Dictionary:
	var n := clampi(level_num, 1, TOTAL_LEVELS)
	if n <= LEVELS.size():
		return LEVELS[n - 1]
	var world_idx := (n - 1) / 10 # 0..9
	var stage_in_world := ((n - 1) % 10) + 1 # 1..10
	var w: Dictionary = WORLD_THEMES[clampi(world_idx, 0, WORLD_THEMES.size() - 1)]
	var adj: String = STAGE_ADJECTIVES[(n * 3 + world_idx) % STAGE_ADJECTIVES.size()]
	var noun: String = STAGE_NOUNS[(stage_in_world - 1) % STAGE_NOUNS.size()]
	var stage_name := "%s %s" % [adj, noun] if stage_in_world < 10 else "%s Boss" % str(w["name"])
	return {
		"num": n,
		"world": world_idx + 1,
		"stage": stage_in_world,
		"code": "%d-%d" % [world_idx + 1, stage_in_world],
		"name": stage_name,
		"theme": str(w["theme"]),
		"world_name": str(w["name"]),
		"path": "res://levels/ProceduralLevel.tscn",
		"hazard_note": str(w["hazard_note"])
	}


func get_stages_cleared_count() -> int:
	return best_deaths_per_level.size()


func get_flawless_count() -> int:
	var count := 0
	for k in best_deaths_per_level.keys():
		if int(best_deaths_per_level[k]) == 0:
			count += 1
	return count


func get_speedrun_bonus_points() -> int:
	var bonus := 0
	for k in best_time_per_level.keys():
		var lvl_num := int(k)
		var t := float(best_time_per_level[k])
		var medal := get_medal_for_time(lvl_num, t)
		if medal == "GOLD":
			bonus += 500
		elif medal == "SILVER":
			bonus += 250
		elif medal == "BRONZE":
			bonus += 100
	return bonus


func get_total_best_time() -> float:
	if best_time_per_level.is_empty():
		return -1.0
	var total := 0.0
	for k in best_time_per_level.keys():
		var t := float(best_time_per_level[k])
		if t >= 0.0:
			total += t
	return total


func get_average_best_time() -> float:
	if best_time_per_level.is_empty():
		return -1.0
	var total := 0.0
	var count := 0
	for k in best_time_per_level.keys():
		var t := float(best_time_per_level[k])
		if t >= 0.0:
			total += t
			count += 1
	return (total / float(count)) if count > 0 else -1.0


func calculate_rank_score() -> int:
	# Coins are strictly for Liar's Emporium spending and NEVER reduce ranking PTS!
	var cleared := get_stages_cleared_count()
	var flawless := get_flawless_count()
	var speed_bonus := get_speedrun_bonus_points()
	return maxi(0, cleared * 1000 + flawless * 250 + speed_bonus - total_deaths * 2)


func get_rank_tier(score: int) -> String:
	if score >= 85000:
		return "GRANDMASTER"
	elif score >= 60000:
		return "MASTER"
	elif score >= 35000:
		return "DIAMOND"
	elif score >= 18000:
		return "PLATINUM"
	elif score >= 8000:
		return "GOLD"
	elif score >= 3000:
		return "SILVER"
	else:
		return "BRONZE"


func get_note_for_level(level_num: int) -> Dictionary:
	for n in ARCHITECT_NOTES:
		if int(n["level"]) == level_num:
			return n
	return {}


func discover_note(note_id: String) -> void:
	if note_id.is_empty():
		return
	if discovered_notes.has(note_id):
		return
	discovered_notes.append(note_id)
	save_progress()
	var title := note_id
	for n in ARCHITECT_NOTES:
		if str(n["id"]) == note_id:
			title = str(n["title"])
			break
	note_discovered.emit(note_id, title)


func is_note_discovered(note_id: String) -> bool:
	return discovered_notes.has(note_id)


func get_valid_discovered_notes_count() -> int:
	var count := 0
	for n in ARCHITECT_NOTES:
		if discovered_notes.has(str(n["id"])):
			count += 1
	return clampi(count, 0, ARCHITECT_NOTES.size())


func get_best_deaths(level_num: int) -> int:
	if best_deaths_per_level.has(level_num):
		return int(best_deaths_per_level[level_num])
	return -1


func start_level(level_num: int) -> void:
	current_level = clampi(level_num, 1, TOTAL_LEVELS)
	level_deaths = 0
	current_run_time = 0.0
	helmet_active_this_run = (safety_helmets > 0)
	charm_active_this_run = (coin_charms > 0)
	_spoken_traps_this_level.clear()
	_last_trap_threat = "hazard"
	_last_trap_threat_msec = 0
	Engine.time_scale = 1.22 if turbo_challenge_enabled else 1.0
	if _music != null and _music.has_method("set_track_for_level"):
		_music.call("set_track_for_level", current_level)
	deaths_changed.emit(level_deaths, total_deaths)
	helmet_changed.emit(helmet_active_this_run, safety_helmets)
	var info := get_level_info(current_level)
	get_tree().paused = false
	get_tree().change_scene_to_file(info["path"])


func get_today_date_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func start_daily_challenge() -> void:
	daily_mode = true
	gauntlet_mode = false
	var d := Time.get_date_dict_from_system()
	daily_seed_code = int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])
	var stage_num := 11 + (daily_seed_code % 90)
	start_level(stage_num)


func start_gauntlet() -> void:
	daily_mode = false
	gauntlet_mode = true
	gauntlet_streak = 0
	gauntlet_lives = 3
	var stage_num := 11 + (randi() % 90)
	start_level(stage_num)


func advance_gauntlet() -> void:
	gauntlet_streak += 1
	if gauntlet_streak > best_gauntlet_streak:
		best_gauntlet_streak = gauntlet_streak
	save_progress()
	var stage_num := 11 + (randi() % 90)
	start_level(stage_num)


func vibrate(duration_ms: int = 25) -> void:
	if not haptics_enabled:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func spend_coins_penalty(amount: int) -> int:
	var taken := mini(coins, maxi(0, amount))
	if taken > 0:
		coins -= taken
		mark_save_dirty()
		coins_changed.emit(coins)
	return taken


func go_to_main_menu() -> void:
	daily_mode = false
	gauntlet_mode = false
	Engine.time_scale = 1.0
	if _music != null and _music.has_method("set_track"):
		_music.call("set_track", "workshop")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/MainMenu.tscn")


func register_death(cause_override: String = "") -> void:
	level_deaths += 1
	total_deaths += 1
	var cause := cause_override
	if cause.is_empty():
		var age_ms := Time.get_ticks_msec() - _last_trap_threat_msec
		cause = _last_trap_threat if (not _last_trap_threat.is_empty() and age_ms <= 3200) else "hazard"
	deaths_by_trap[cause] = int(deaths_by_trap.get(cause, 0)) + 1
	mark_save_dirty()
	deaths_changed.emit(level_deaths, total_deaths)
	if MILESTONE_ROASTS.has(level_deaths):
		var m_line := str(MILESTONE_ROASTS[level_deaths])
		player_died.emit(m_line)
		play_voice_clip("milestone_%d" % level_deaths, true)
	else:
		var line := get_random_taunt()
		player_died.emit(line)
		play_voice_clip("taunt_%d" % _last_taunt_index, true)


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	save_progress()
	coins_changed.emit(coins)


func get_equipped_skin_data() -> Dictionary:
	for s in SHOP_SKINS:
		if str(s["id"]) == equipped_skin:
			return s
	return SHOP_SKINS[0]


func get_equipped_trail_data() -> Dictionary:
	for t in SHOP_TRAILS:
		if str(t["id"]) == equipped_trail:
			return t
	return SHOP_TRAILS[0]


func is_skin_owned(skin_id: String) -> bool:
	return owned_skins.has(skin_id)


func is_trail_owned(trail_id: String) -> bool:
	return owned_trails.has(trail_id)


func buy_or_equip_skin(skin_id: String) -> bool:
	var target: Dictionary = {}
	for s in SHOP_SKINS:
		if str(s["id"]) == skin_id:
			target = s
			break
	if target.is_empty():
		return false
	if is_skin_owned(skin_id):
		equipped_skin = skin_id
		save_progress()
		cosmetics_changed.emit()
		play_sfx("ui_click", 0.04, 0.9)
		return true
	var price: int = int(target["price"])
	if price < 0:
		return false
	if coins < price:
		play_sfx("trap_warn", 0.05, 0.7)
		return false
	coins -= price
	owned_skins.append(skin_id)
	equipped_skin = skin_id
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.0)
	play_voice_clip("shop_skin", true)
	return true


func buy_or_equip_trail(trail_id: String) -> bool:
	var target: Dictionary = {}
	for t in SHOP_TRAILS:
		if str(t["id"]) == trail_id:
			target = t
			break
	if target.is_empty():
		return false
	if is_trail_owned(trail_id):
		equipped_trail = trail_id
		save_progress()
		cosmetics_changed.emit()
		play_sfx("ui_click", 0.04, 0.9)
		return true
	var price: int = int(target["price"])
	if price < 0:
		return false
	if coins < price:
		play_sfx("trap_warn", 0.05, 0.7)
		return false
	coins -= price
	owned_trails.append(trail_id)
	equipped_trail = trail_id
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.0)
	play_voice_clip("shop_trail", true)
	return true


func is_hat_owned(hat_id: String) -> bool:
	return owned_hats.has(hat_id)


func buy_or_equip_hat(hat_id: String) -> bool:
	if is_hat_owned(hat_id):
		equipped_hat = hat_id
		save_progress()
		cosmetics_changed.emit()
		play_sfx("ui_click", 0.04, 0.9)
		return true
	var item: Dictionary = {}
	for h in SHOP_HATS:
		if str(h["id"]) == hat_id:
			item = h
			break
	if item.is_empty():
		return false
	var price := int(item["price"])
	if price < 0:
		return false
	if coins < price:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= price
	owned_hats.append(hat_id)
	equipped_hat = hat_id
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.0)
	return true


func is_back_owned(back_id: String) -> bool:
	return owned_backs.has(back_id)


func buy_or_equip_back(back_id: String) -> bool:
	if is_back_owned(back_id):
		equipped_back = back_id
		save_progress()
		cosmetics_changed.emit()
		play_sfx("ui_click", 0.04, 0.9)
		return true
	var item: Dictionary = {}
	for b in SHOP_BACKS:
		if str(b["id"]) == back_id:
			item = b
			break
	if item.is_empty():
		return false
	var price := int(item["price"])
	if price < 0:
		return false
	if coins < price:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= price
	owned_backs.append(back_id)
	equipped_back = back_id
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.0)
	return true


func is_burst_owned(burst_id: String) -> bool:
	return owned_bursts.has(burst_id)


func buy_or_equip_burst(burst_id: String) -> bool:
	if is_burst_owned(burst_id):
		equipped_burst = burst_id
		save_progress()
		cosmetics_changed.emit()
		play_sfx("ui_click", 0.04, 0.9)
		return true
	var item: Dictionary = {}
	for b in SHOP_BURSTS:
		if str(b["id"]) == burst_id:
			item = b
			break
	if item.is_empty():
		return false
	var price := int(item["price"])
	if price < 0:
		return false
	if coins < price:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= price
	owned_bursts.append(burst_id)
	equipped_burst = burst_id
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.0)
	return true


func buy_safety_helmet() -> bool:
	if coins < SAFETY_HELMET_PRICE:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= SAFETY_HELMET_PRICE
	safety_helmets += 1
	save_progress()
	coins_changed.emit(coins)
	helmet_changed.emit(helmet_active_this_run, safety_helmets)
	play_sfx("checkpoint", 0.04, 1.0)
	return true


func buy_helmet_pack() -> bool:
	if coins < HELMET_PACK_PRICE:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= HELMET_PACK_PRICE
	safety_helmets += 5
	save_progress()
	coins_changed.emit(coins)
	helmet_changed.emit(helmet_active_this_run, safety_helmets)
	play_sfx("checkpoint", 0.04, 1.1)
	return true


func buy_coin_charm() -> bool:
	if coins < COIN_CHARM_PRICE:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= COIN_CHARM_PRICE
	coin_charms += 1
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("checkpoint", 0.04, 1.05)
	return true


func buy_architect_tip() -> bool:
	if coins < ARCHITECT_TIP_PRICE:
		play_sfx("trap_warn", 0.08, 0.8)
		return false
	coins -= ARCHITECT_TIP_PRICE
	architect_tips += ARCHITECT_TIP_PRICE
	save_progress()
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	play_sfx("coin", 0.05, 1.2)
	return true


func consume_safety_helmet() -> bool:
	if not helmet_active_this_run:
		return false
	helmet_active_this_run = false
	safety_helmets = maxi(0, safety_helmets - 1)
	mark_save_dirty()
	helmet_changed.emit(false, safety_helmets)
	return true


static func format_time(sec: float) -> String:
	var s := maxf(0.0, sec)
	var mins := int(s) / 60
	var rem := fmod(s, 60.0)
	var whole_s := int(rem)
	var centis := int(floor((rem - float(whole_s)) * 100.0))
	return "%02d:%02d.%02d" % [mins, whole_s, centis]


func get_par_times(level_num: int) -> Dictionary:
	var base_gold := 14.0 if level_num <= 10 else (15.0 + float((level_num - 1) / 10) * 1.2)
	return {
		"gold": base_gold,
		"silver": base_gold * 1.65,
		"bronze": base_gold * 2.5,
	}


func get_medal_for_time(level_num: int, sec: float) -> String:
	if sec < 0.0:
		return ""
	var par := get_par_times(level_num)
	if sec <= float(par["gold"]):
		return "GOLD"
	if sec <= float(par["silver"]):
		return "SILVER"
	if sec <= float(par["bronze"]):
		return "BRONZE"
	return ""


func get_best_time(level_num: int) -> float:
	if best_time_per_level.has(level_num):
		return float(best_time_per_level[level_num])
	return -1.0


func get_top_times(level_num: int) -> Array:
	if top_times_per_level.has(level_num) and top_times_per_level[level_num] is Array:
		return top_times_per_level[level_num]
	return []


func complete_current_level() -> void:
	var prev_best := get_best_deaths(current_level)
	if prev_best == -1 or level_deaths < prev_best:
		best_deaths_per_level[current_level] = level_deaths
	if current_level >= unlocked_level and current_level < TOTAL_LEVELS:
		unlocked_level = current_level + 1

	# Record speedrun clear time, best time, top 3 times, & medal rank
	last_clear_time = maxf(0.01, current_run_time)
	var prev_time := get_best_time(current_level)
	if prev_time < 0.0 or last_clear_time < prev_time:
		best_time_per_level[current_level] = last_clear_time
	var top_list: Array = get_top_times(current_level).duplicate()
	top_list.append(last_clear_time)
	top_list.sort()
	if top_list.size() > 3:
		top_list.resize(3)
	top_times_per_level[current_level] = top_list
	last_clear_medal = get_medal_for_time(current_level, last_clear_time)

	# Stage clear coin reward (+15 base, +10 flawless, +25 Gauntlet/Daily bonus, +50% Turbo, +50% Coin Charm)
	var reward := 15 + (10 if level_deaths == 0 else 0) + (25 if (gauntlet_mode or daily_mode) else 0)
	if daily_mode:
		var today := get_today_date_key()
		if daily_best_date != today or daily_best_time < 0.0 or last_clear_time < daily_best_time:
			daily_best_date = today
			daily_best_time = last_clear_time
	if turbo_challenge_enabled:
		turbo_clears[current_level] = true
		reward = int(round(float(reward) * 1.5))
	if charm_active_this_run and coin_charms > 0:
		charm_active_this_run = false
		coin_charms = maxi(0, coin_charms - 1)
		reward = int(round(float(reward) * 1.5))
	last_clear_coins_earned = reward
	coins += reward
	Engine.time_scale = 1.0
	save_progress()
	coins_changed.emit(coins)
	var is_campaign_end := (current_level == TOTAL_LEVELS)
	level_completed.emit(current_level, level_deaths, get_best_deaths(current_level), is_campaign_end)
	if is_campaign_end:
		play_voice_clip("campaign_win", true)
	elif level_deaths == 0:
		play_voice_clip("clear_zero", true)
	elif level_deaths <= 5:
		play_voice_clip("clear_few", true)
	else:
		play_voice_clip("clear_many", true)


func get_nemesis_trap() -> Dictionary:
	var best_key := ""
	var best_count := 0
	for k in deaths_by_trap.keys():
		var c := int(deaths_by_trap[k])
		if c > best_count:
			best_count = c
			best_key = str(k)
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
		"hazard": "Spikes & Traps",
	}
	return {
		"type": best_key,
		"label": str(nice_names.get(best_key, best_key.capitalize())) if not best_key.is_empty() else "None Yet",
		"count": best_count,
	}


func is_secret_found(secret_id: String) -> bool:
	return found_secrets.has(secret_id)


func claim_secret_stash(secret_id: String, bonus_coins: int = 35) -> bool:
	if secret_id.is_empty() or found_secrets.has(secret_id):
		return false
	found_secrets.append(secret_id)
	coins += bonus_coins
	save_progress()
	coins_changed.emit(coins)
	play_sfx("secret", 0.04, 1.0)
	trap_mutated.emit("secret_stash", "HEY! YOU FOUND MY SECRET +%d COIN STASH!" % bonus_coins)
	return true


func get_random_taunt() -> String:
	if TAUNTS.is_empty():
		return "Try again!"
	if _taunt_deck.is_empty():
		for i in range(TAUNTS.size()):
			_taunt_deck.append(i)
		_taunt_deck.shuffle()
		# Ensure the first taunt of a fresh deck never repeats the last taunt of the previous deck
		if _taunt_deck.size() > 1 and _taunt_deck[0] == _last_taunt_index:
			var tmp := _taunt_deck[0]
			_taunt_deck[0] = _taunt_deck[_taunt_deck.size() - 1]
			_taunt_deck[_taunt_deck.size() - 1] = tmp
	var idx: int = _taunt_deck.pop_front()
	_last_taunt_index = idx
	return TAUNTS[idx]


func trigger_fake_ui_bait(title: String, subtitle: String) -> void:
	fake_ui_bait_triggered.emit(title, subtitle)


func request_camera_shake(intensity: float = 0.4, duration: float = 0.25) -> void:
	if screen_shake_scale <= 0.001:
		return
	camera_shake_requested.emit(intensity * screen_shake_scale, duration)


func apply_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		if master_volume <= 0.001:
			AudioServer.set_bus_mute(master_idx, true)
		else:
			AudioServer.set_bus_mute(master_idx, false)
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(master_volume))

	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		if sfx_volume <= 0.001:
			AudioServer.set_bus_mute(sfx_idx, true)
		else:
			AudioServer.set_bus_mute(sfx_idx, false)
			AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(sfx_volume))

	if _music != null and _music.has_method("update_volume"):
		_music.call("update_volume")
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)
	settings_changed.emit()


func set_settings(shake: float, master_vol: float, sfx_vol: float, is_fullscreen: bool) -> void:
	screen_shake_scale = clampf(shake, 0.0, 1.0)
	master_volume = clampf(master_vol, 0.0, 1.0)
	sfx_volume = clampf(sfx_vol, 0.0, 1.0)
	fullscreen = is_fullscreen
	apply_settings()
	save_progress()


func set_touch_settings(p_scale: float, p_opacity: float, p_offsets: Dictionary) -> void:
	touch_scale = clampf(p_scale, 0.7, 1.5)
	touch_opacity = clampf(p_opacity, 0.3, 1.0)
	for key in DEFAULT_TOUCH_OFFSETS.keys():
		if p_offsets.has(key) and p_offsets[key] is Vector2:
			var v: Vector2 = p_offsets[key]
			touch_offsets[key] = Vector2(clampf(v.x, 0.05, 0.95), clampf(v.y, 0.14, 0.94))
	save_progress()
	touch_layout_changed.emit()


func reset_touch_layout() -> void:
	touch_scale = 1.0
	touch_opacity = 0.88
	touch_offsets = DEFAULT_TOUCH_OFFSETS.duplicate(true)
	save_progress()
	touch_layout_changed.emit()


func unlock_cosmetic_reward(kind: String, item_id: String) -> void:
	if kind == "hat":
		if not owned_hats.has(item_id):
			owned_hats.append(item_id)
	elif kind == "trail":
		if not owned_trails.has(item_id):
			owned_trails.append(item_id)
	elif kind == "burst":
		if not owned_bursts.has(item_id):
			owned_bursts.append(item_id)
	elif kind == "skin":
		if not owned_skins.has(item_id):
			owned_skins.append(item_id)
	elif kind == "back":
		if not owned_backs.has(item_id):
			owned_backs.append(item_id)
	save_progress()
	cosmetics_changed.emit()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH) # Preserve [achievements] section!
	cfg.set_value("progress", "total_deaths", total_deaths)
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	cfg.set_value("journal", "discovered_notes", discovered_notes)
	cfg.set_value("shop", "coins", coins)
	cfg.set_value("shop", "owned_skins", owned_skins)
	cfg.set_value("shop", "equipped_skin", equipped_skin)
	cfg.set_value("shop", "owned_trails", owned_trails)
	cfg.set_value("shop", "equipped_trail", equipped_trail)
	cfg.set_value("shop", "owned_hats", owned_hats)
	cfg.set_value("shop", "equipped_hat", equipped_hat)
	cfg.set_value("shop", "owned_backs", owned_backs)
	cfg.set_value("shop", "equipped_back", equipped_back)
	cfg.set_value("shop", "owned_bursts", owned_bursts)
	cfg.set_value("shop", "equipped_burst", equipped_burst)
	cfg.set_value("shop", "safety_helmets", safety_helmets)
	cfg.set_value("shop", "coin_charms", coin_charms)
	cfg.set_value("shop", "architect_tips", architect_tips)
	cfg.set_value("profile", "player_name", player_name)
	cfg.set_value("profile", "player_age", player_age)
	cfg.set_value("profile", "profile_registered", profile_registered)
	cfg.set_value("profile", "leaderboard_url", leaderboard_url)
	for i in range(1, TOTAL_LEVELS + 1):
		if best_deaths_per_level.has(i):
			cfg.set_value("best_deaths", "level_%d" % i, int(best_deaths_per_level[i]))
		if best_time_per_level.has(i):
			cfg.set_value("best_times", "level_%d" % i, float(best_time_per_level[i]))
		if top_times_per_level.has(i):
			cfg.set_value("top_times", "level_%d" % i, top_times_per_level[i])
		if bool(turbo_clears.get(i, false)):
			cfg.set_value("turbo_clears", "level_%d" % i, true)
	for tk in deaths_by_trap.keys():
		cfg.set_value("trap_stats", str(tk), int(deaths_by_trap[tk]))
	cfg.set_value("secrets", "found_secrets", found_secrets)
	cfg.set_value("settings", "screen_shake_scale", screen_shake_scale)
	cfg.set_value("settings", "master_volume", master_volume)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "voice_taunts_enabled", voice_taunts_enabled)
	cfg.set_value("settings", "haptics_enabled", haptics_enabled)
	cfg.set_value("modes", "best_gauntlet_streak", best_gauntlet_streak)
	cfg.set_value("modes", "daily_best_date", daily_best_date)
	cfg.set_value("modes", "daily_best_time", daily_best_time)
	cfg.set_value("touch_controls", "scale", touch_scale)
	cfg.set_value("touch_controls", "opacity", touch_opacity)
	for key in DEFAULT_TOUCH_OFFSETS.keys():
		var v: Vector2 = touch_offsets.get(key, DEFAULT_TOUCH_OFFSETS[key])
		cfg.set_value("touch_controls", "pos_%s" % key, v)
	cfg.set_value("graphics", "auto_configured", graphics_auto_configured)
	cfg.set_value("graphics", "preset", graphics_preset)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "shadow_quality", shadow_quality)
	cfg.set_value("graphics", "effects_quality", effects_quality)
	cfg.set_value("graphics", "target_fps", target_fps)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err != OK:
		total_deaths = 0
		unlocked_level = 1
		best_deaths_per_level.clear()
		discovered_notes.clear()
		touch_offsets = DEFAULT_TOUCH_OFFSETS.duplicate(true)
		return
	total_deaths = int(cfg.get_value("progress", "total_deaths", 0))
	unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 1)), 1, TOTAL_LEVELS)
	player_name = str(cfg.get_value("profile", "player_name", "Courier"))
	player_age = int(cfg.get_value("profile", "player_age", 0))
	profile_registered = bool(cfg.get_value("profile", "profile_registered", false))
	var saved_url := str(cfg.get_value("profile", "leaderboard_url", ""))
	leaderboard_url = saved_url if not saved_url.is_empty() else DEFAULT_LEADERBOARD_URL
	best_deaths_per_level.clear()
	best_time_per_level.clear()
	top_times_per_level.clear()
	turbo_clears.clear()
	deaths_by_trap.clear()
	for i in range(1, TOTAL_LEVELS + 1):
		var key := "level_%d" % i
		if cfg.has_section_key("best_deaths", key):
			best_deaths_per_level[i] = int(cfg.get_value("best_deaths", key, 0))
		if cfg.has_section_key("best_times", key):
			best_time_per_level[i] = float(cfg.get_value("best_times", key, -1.0))
		if cfg.has_section_key("top_times", key):
			var raw_top = cfg.get_value("top_times", key, [])
			if raw_top is Array:
				top_times_per_level[i] = raw_top
		if cfg.has_section_key("turbo_clears", key):
			turbo_clears[i] = bool(cfg.get_value("turbo_clears", key, false))
	if cfg.has_section("trap_stats"):
		for tk in cfg.get_section_keys("trap_stats"):
			deaths_by_trap[str(tk)] = int(cfg.get_value("trap_stats", tk, 0))
	found_secrets.clear()
	var raw_sec = cfg.get_value("secrets", "found_secrets", [])
	if raw_sec is Array:
		for s_id in raw_sec:
			found_secrets.append(str(s_id))

	discovered_notes.clear()
	var raw_notes = cfg.get_value("journal", "discovered_notes", [])
	if raw_notes is Array:
		for item in raw_notes:
			discovered_notes.append(str(item))

	coins = int(cfg.get_value("shop", "coins", 0))
	owned_skins.clear()
	var raw_skins = cfg.get_value("shop", "owned_skins", ["trix_default"])
	if raw_skins is Array:
		for s in raw_skins:
			owned_skins.append(str(s))
	if not owned_skins.has("trix_default"):
		owned_skins.append("trix_default")
	equipped_skin = str(cfg.get_value("shop", "equipped_skin", "trix_default"))

	owned_trails.clear()
	var raw_trails = cfg.get_value("shop", "owned_trails", ["trail_none"])
	if raw_trails is Array:
		for t in raw_trails:
			owned_trails.append(str(t))
	if not owned_trails.has("trail_none"):
		owned_trails.append("trail_none")
	equipped_trail = str(cfg.get_value("shop", "equipped_trail", "trail_none"))

	owned_hats.clear()
	var raw_hats = cfg.get_value("shop", "owned_hats", ["hat_none"])
	if raw_hats is Array:
		for h in raw_hats:
			owned_hats.append(str(h))
	if not owned_hats.has("hat_none"):
		owned_hats.append("hat_none")
	equipped_hat = str(cfg.get_value("shop", "equipped_hat", "hat_none"))

	owned_backs.clear()
	var raw_backs = cfg.get_value("shop", "owned_backs", ["back_none"])
	if raw_backs is Array:
		for bk in raw_backs:
			owned_backs.append(str(bk))
	if not owned_backs.has("back_none"):
		owned_backs.append("back_none")
	equipped_back = str(cfg.get_value("shop", "equipped_back", "back_none"))

	owned_bursts.clear()
	var raw_bursts = cfg.get_value("shop", "owned_bursts", ["burst_default"])
	if raw_bursts is Array:
		for b in raw_bursts:
			owned_bursts.append(str(b))
	if not owned_bursts.has("burst_default"):
		owned_bursts.append("burst_default")
	equipped_burst = str(cfg.get_value("shop", "equipped_burst", "burst_default"))
	safety_helmets = maxi(0, int(cfg.get_value("shop", "safety_helmets", 0)))
	coin_charms = maxi(0, int(cfg.get_value("shop", "coin_charms", 0)))
	architect_tips = maxi(0, int(cfg.get_value("shop", "architect_tips", 0)))

	screen_shake_scale = clampf(float(cfg.get_value("settings", "screen_shake_scale", 1.0)), 0.0, 1.0)
	master_volume = clampf(float(cfg.get_value("settings", "master_volume", 0.85)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", 0.45)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("settings", "sfx_volume", 0.85)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("settings", "fullscreen", false))
	voice_taunts_enabled = bool(cfg.get_value("settings", "voice_taunts_enabled", true))
	haptics_enabled = bool(cfg.get_value("settings", "haptics_enabled", true))
	best_gauntlet_streak = maxi(0, int(cfg.get_value("modes", "best_gauntlet_streak", 0)))
	daily_best_date = str(cfg.get_value("modes", "daily_best_date", ""))
	daily_best_time = float(cfg.get_value("modes", "daily_best_time", -1.0))

	touch_scale = clampf(float(cfg.get_value("touch_controls", "scale", 1.0)), 0.7, 1.5)
	touch_opacity = clampf(float(cfg.get_value("touch_controls", "opacity", 0.88)), 0.3, 1.0)
	touch_offsets = DEFAULT_TOUCH_OFFSETS.duplicate(true)
	for key in DEFAULT_TOUCH_OFFSETS.keys():
		var saved_v = cfg.get_value("touch_controls", "pos_%s" % key, DEFAULT_TOUCH_OFFSETS[key])
		if saved_v is Vector2:
			touch_offsets[key] = saved_v

	graphics_auto_configured = bool(cfg.get_value("graphics", "auto_configured", false))
	graphics_preset = str(cfg.get_value("graphics", "preset", "MEDIUM"))
	render_scale = clampf(float(cfg.get_value("graphics", "render_scale", 1.0)), 0.65, 1.0)
	shadow_quality = clampi(int(cfg.get_value("graphics", "shadow_quality", 1)), 0, 2)
	effects_quality = clampi(int(cfg.get_value("graphics", "effects_quality", 1)), 0, 2)
	target_fps = int(cfg.get_value("graphics", "target_fps", 60))


func reset_save() -> void:
	total_deaths = 0
	level_deaths = 0
	unlocked_level = 1
	best_deaths_per_level.clear()
	best_time_per_level.clear()
	top_times_per_level.clear()
	turbo_clears.clear()
	deaths_by_trap.clear()
	found_secrets.clear()
	turbo_challenge_enabled = false
	Engine.time_scale = 1.0
	discovered_notes.clear()
	coins = 0
	owned_skins = ["trix_default"]
	equipped_skin = "trix_default"
	owned_trails = ["trail_none"]
	equipped_trail = "trail_none"
	owned_hats = ["hat_none"]
	equipped_hat = "hat_none"
	owned_backs = ["back_none"]
	equipped_back = "back_none"
	owned_bursts = ["burst_default"]
	equipped_burst = "burst_default"
	safety_helmets = 0
	helmet_active_this_run = false
	coin_charms = 0
	charm_active_this_run = false
	architect_tips = 0
	profile_registered = false
	save_progress()
	deaths_changed.emit(level_deaths, total_deaths)
	coins_changed.emit(coins)
	cosmetics_changed.emit()
	helmet_changed.emit(false, 0)
