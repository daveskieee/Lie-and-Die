extends RefCounted

## Curated 100-Stage Twist Blueprint Registry for Lie & Die.
## Guarantees that Stages 11–100 rotate across 8 distinct layout archetypes,
## 8 rule-breaking stage mutators, and 90 unique titles + cheeky Architect signs
## so no two consecutive stages ever feel recycled.

## Curated per-world 10-stage sequences so each World (W2–W10) has its own architectural identity!
const WORLD_LAYOUT_SEQUENCES: Dictionary = {
	2: ["troll_box", "low_tunnel", "double_cross", "gauntlet_sprint", "tower_climb", "behind_you", "survival_arena", "pit_hopper", "boomerang", "gauntlet_sprint"],
	3: ["gravity_inversion", "tower_climb", "pit_hopper", "invisible_bridge", "freefall_shaft", "survival_arena", "staircase_ascent", "boomerang", "gravity_inversion", "tower_climb"],
	4: ["freefall_shaft", "behind_you", "low_tunnel", "pit_hopper", "double_cross", "invisible_bridge", "survival_arena", "gauntlet_sprint", "freefall_shaft", "gauntlet_sprint"],
	5: ["staircase_ascent", "invisible_bridge", "boomerang", "low_tunnel", "freefall_shaft", "behind_you", "double_cross", "staircase_ascent", "tower_climb", "boomerang"],
	6: ["gauntlet_sprint", "staircase_ascent", "tower_climb", "pit_hopper", "boomerang", "survival_arena", "double_cross", "gauntlet_sprint", "staircase_ascent", "gauntlet_sprint"],
	7: ["pit_hopper", "staircase_ascent", "low_tunnel", "freefall_shaft", "behind_you", "boomerang", "survival_arena", "gauntlet_sprint", "troll_box", "staircase_ascent"],
	8: ["double_cross", "gravity_inversion", "low_tunnel", "pit_hopper", "tower_climb", "boomerang", "survival_arena", "gauntlet_sprint", "gravity_inversion", "survival_arena"],
	9: ["pit_hopper", "staircase_ascent", "tower_climb", "invisible_bridge", "freefall_shaft", "behind_you", "gravity_inversion", "boomerang", "staircase_ascent", "tower_climb"],
	10: ["troll_box", "tower_climb", "low_tunnel", "invisible_bridge", "freefall_shaft", "behind_you", "survival_arena", "gravity_inversion", "double_cross", "gauntlet_sprint"],
}

const WORLD_STAGE_TITLES: Dictionary = {
	2: [
		"Conveyor Ethics", "Tower of Bolts", "Return Policy", "Leap of Faith",
		"Shaft of Regret", "Wrong Way Home", "Assembly Survival", "Pressurized Sprint",
		"Jump-Switch Factory", "Foreman's Bluff",
	],
	3: [
		"Crystal Blink", "Prism Ascent", "Echo Boomerang", "Glass Mirage",
		"Cavern Plunge", "Backdoor Geode", "Shatter Arena", "Refraction Run",
		"Moonlight Vault", "Queen of Shards",
	],
	4: [
		"Shadow Box", "Obsidian Spire", "Stolen Key", "Void Walk",
		"Abyssal Drop", "Don't Look Left", "Darkness Protocol", "Phantom Dash",
		"Mirror Mind", "Eclipse Final",
	],
	5: [
		"Pharaoh's Joke", "Temple Climb", "Cursed Idol", "Bridge of Sand",
		"Tomb Drop", "Hidden Sanctuary", "Chamber of Blades", "Relic Rush",
		"Toggle Ruins", "Architect's Tomb",
	],
	6: [
		"Magma Closet", "Volcano Escape", "Inferno Roundtrip", "Ash Bridge",
		"Caldera Plunge", "Cooler Behind You", "Crucible Holdout", "Lava Sprint",
		"Hyper-Heat", "Core Meltdown",
	],
	7: [
		"Slippery Box", "Glacier Climb", "Frostbite Heist", "Thin Ice Lies",
		"Avalanche Drop", "Igloo Detour", "Blizzard Ring", "Black Ice Dash",
		"Frozen Mirror", "Sub-Zero Crown",
	],
	8: [
		"404 Exit Not Found", "Firewall Climb", "Packet Return", "Null Pointer Bridge",
		"Stack Overflow Drop", "Backdoor Access", "Firewall Arena", "Overclocked Run",
		"Inverted Matrix", "Root Privilege",
	],
	9: [
		"Cloud Nine Trap", "Nimbus Tower", "Sky Key Heist", "Invisible Runway",
		"Skydive Gauntlet", "Cloud Behind You", "Halo Survival", "Jetstream Sprint",
		"Low-G Toggle", "Citadel Warden",
	],
	10: [
		"The First Lie", "Crown Ascent", "Royal Double-Cross", "Emperor's Glass",
		"Throne Plunge", "Traitor's Exit", "Execution Arena", "Final Betrayal",
		"Absolute Chaos", "The Architect's Truth",
	],
}

const LAYOUT_SIGNS: Dictionary = {
	"troll_box": [
		"One tiny room. How hard could it possibly be?",
		"Everything in this room is 100% honest. Mostly.",
		"Relax, it's a short stage!",
	],
	"tower_climb": [
		"The only way out is UP. Don't miss the ledge.",
		"Look up! Gravity is not your friend today.",
		"Climb fast — the view from the top is lethal.",
	],
	"freefall_shaft": [
		"Just fall straight down! Totally safe!",
		"Watch the lasers on the way down!",
		"Gravity does all the work. You just survive.",
	],
	"boomerang": [
		"Grab the green key at the end... then RUN BACK!",
		"A round trip? Yes, and the return trip wakes up.",
		"Get the key. Don't celebrate yet.",
	],
	"survival_arena": [
		"Door is locked! Stay alive for 10 seconds!",
		"Survive the room until the golden exit appears!",
		"No running away — outlast the arena!",
	],
	"invisible_bridge": [
		"That huge gap looks impossible... or does it?",
		"Trust the empty air. Distrust the shiny upper route.",
		"Sometimes the safest floor is the one you can't see.",
	],
	"behind_you": [
		"Go RIGHT! Definitely nothing behind you!",
		"Why would anyone ever walk LEFT?",
		"Ignore the left side. The real door is 100% right.",
	],
	"gauntlet_sprint": [
		"Don't stop moving — the floor hates standers!",
		"Full speed ahead! Hesitation equals respawn.",
		"Chain your jumps or become floor decoration.",
	],
	"gravity_inversion": [
		"The floor is a lie. The ceiling is your new best friend.",
		"Up is down! Don't fall into the sky!",
		"Gravity forgot which way is down on this stage.",
	],
	"staircase_ascent": [
		"Keep climbing diagonally — don't look down!",
		"Every step up has a different surprise waiting.",
		"A scenic mountain hike. With lethal shortcuts.",
	],
	"pit_hopper": [
		"Tiny islands, giant abyss. Nail every landing!",
		"No wide floors here — just precision hops.",
		"Don't trust the gap width... it might stretch.",
	],
	"double_cross": [
		"One key is real. The other path is pure betrayal.",
		"Hit the glowing key to wake up the real exit!",
		"High road or low road? Choose wisely.",
	],
	"low_tunnel": [
		"Watch your head! Short hops only inside the tunnel.",
		"Tight ceiling ahead — don't jump too high!",
		"Duck, weave, and time the low-ceiling lasers!",
	],
}


static func get_blueprint(lvl: int) -> Dictionary:
	var world_num := clampi(((lvl - 1) / 10) + 1, 1, 10)
	var stage_in_world := ((lvl - 1) % 10) + 1 # 1..10
	var is_boss := (stage_in_world == 10)

	# Pick world-signature layout from this world's curated 10-stage sequence
	var seq: Array = WORLD_LAYOUT_SEQUENCES.get(world_num, WORLD_LAYOUT_SEQUENCES[2])
	var layout: String = str(seq[clampi(stage_in_world - 1, 0, seq.size() - 1)])

	# Per-stage structural variant (0..3) so even two stages sharing an archetype have totally different geometry!
	var variant := (lvl * 7 + world_num * 3) % 4

	# Pick world-escalating rule-breaking mutator
	var mutator := _pick_mutator(world_num, stage_in_world, layout)

	var titles: Array = WORLD_STAGE_TITLES.get(world_num, WORLD_STAGE_TITLES[2])
	var title: String = str(titles[clampi(stage_in_world - 1, 0, titles.size() - 1)])

	var signs: Array = LAYOUT_SIGNS.get(layout, ["Trust nothing."])
	var sign_hint: String = str(signs[(lvl + world_num) % signs.size()])

	# Override sign hint when a dramatic rule-breaking mutator is active (preserve Survival Arena rule!)
	if layout == "survival_arena":
		sign_hint = "Exit is LOCKED! Stay alive for 10 seconds to unlock it!"
	elif mutator == "invert_controls":
		sign_hint = "LEFT is RIGHT and RIGHT is LEFT. Good luck!"
	elif mutator == "jump_toggle":
		sign_hint = "Every time you JUMP, glowing blocks swap solid & ghost!"
	elif mutator == "runaway_goal":
		sign_hint = "The exit is shy — catch it if you can!"
	elif mutator == "moon_gravity":
		sign_hint = "Moon gravity engaged! Watch your head!"
	elif mutator == "turbo_speed":
		sign_hint = "TURBO SPEED! Brakes have been removed."
	elif mutator == "dark_spotlight":
		sign_hint = "Lights out! Follow your antenna glow."

	return {
		"level": lvl,
		"world": world_num,
		"stage_in_world": stage_in_world,
		"is_boss": is_boss,
		"title": title,
		"sign_hint": sign_hint,
		"layout": layout,
		"variant": variant,
		"mutator": mutator,
		"twist_badge": _get_twist_badge(layout, mutator),
	}


static func _pick_mutator(world_num: int, stage_in_world: int, layout: String) -> String:
	# World 7 always brings ice physics on half its stages
	if world_num == 7 and stage_in_world % 2 == 1:
		return "ice_floor"
	# Specific signature twist slots per stage_in_world
	if stage_in_world == 9:
		if world_num in [4, 7, 8, 10]:
			return "invert_controls"
		return "jump_toggle"
	if stage_in_world == 4 and layout != "invisible_bridge":
		return "runaway_goal"
	if stage_in_world == 7 and world_num in [4, 6, 8, 10]:
		return "dark_spotlight"
	if stage_in_world == 8 and world_num in [3, 6, 8, 9, 10]:
		return "turbo_speed"
	if stage_in_world == 3 and world_num in [3, 9, 10]:
		return "moon_gravity"
	if stage_in_world == 6 and layout != "behind_you" and world_num >= 3:
		return "runaway_goal"
	if stage_in_world == 2 and world_num >= 5:
		return "jump_toggle"
	if stage_in_world == 5 and world_num >= 6:
		return "crumbling_chase"
	if stage_in_world == 10 and world_num >= 4:
		return "runaway_goal"
	return "none"


static func _get_twist_badge(layout: String, mutator: String) -> String:
	match mutator:
		"invert_controls": return "MIRROR CONTROLS"
		"jump_toggle": return "JUMP-TOGGLE"
		"runaway_goal": return "RUNAWAY EXIT"
		"moon_gravity": return "MOON GRAVITY"
		"turbo_speed": return "TURBO SPEED"
		"ice_floor": return "ICE PHYSICS"
		"crumbling_chase": return "CRUMBLING FLOOR"
		"dark_spotlight": return "BLACKOUT"

	match layout:
		"troll_box": return "1-ROOM TROLL"
		"tower_climb": return "VERTICAL CLIMB"
		"freefall_shaft": return "FREEFALL SHAFT"
		"boomerang": return "BOOMERANG HEIST"
		"survival_arena": return "SURVIVE 10s"
		"invisible_bridge": return "INVISIBLE PATH"
		"behind_you": return "DON'T LOOK LEFT"
		"gravity_inversion": return "CEILING WALK"
		"staircase_ascent": return "SKY STAIRCASE"
		"pit_hopper": return "ABYSS HOPPER"
		"double_cross": return "DOUBLE CROSS"
		"low_tunnel": return "LOW TUNNEL"
		_: return "SPRINT GAUNTLET"
