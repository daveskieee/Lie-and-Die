extends RefCounted

## Reusable Meta / Fake-UI Rage-Bait Trigger for Lie & Die.
## Fires occasional cheeky non-blocking fake banners during gameplay without ever
## freezing movement, blocking inputs, or breaking instant respawns.

const BAIT_LINES: Array[Dictionary] = [
	{"title": "ACHIEVEMENT UNLOCKED: LUCKY DODGE!", "sub": "(Just kidding. Watch your step!)"},
	{"title": "SAFE ZONE AHEAD", "sub": "100% Architect-Certified Honesty*"},
	{"title": "CHECKPOINT SAVED!", "sub": "Wait... no it wasn't."},
	{"title": "EASY MODE UNLOCKED!", "sub": "Error 404: Easy Mode Not Found."},
	{"title": "PRO TIP: TRUST THE FLOOR", "sub": "Sponsored by the Pit Beneath You."},
]

const SKIP_TROLL_STEPS: Array[String] = [
	"SKIP STAGE (FREE!)",
	"ARE YOU SURE? (0 COINS)",
	"NICE TRY! KEEP RUNNING!",
]


static func pick_bait(seed_val: int) -> Dictionary:
	return BAIT_LINES[absi(seed_val) % BAIT_LINES.size()]


static func fire_random_bait(seed_val: int) -> void:
	var item := pick_bait(seed_val)
	GameManager.trigger_fake_ui_bait(str(item["title"]), str(item["sub"]))
