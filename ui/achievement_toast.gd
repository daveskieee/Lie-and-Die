extends CanvasLayer

const ParchmentTheme := preload("res://ui/parchment_theme.gd")

var _queue: Array[Dictionary] = []
var _showing: bool = false

@onready var banner: PanelContainer = $Banner
@onready var title_label: Label = $Banner/Margin/VBox/TitleLabel
@onready var reward_label: Label = $Banner/Margin/VBox/RewardLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 25
	banner.visible = false
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.custom_minimum_size = Vector2(380.0, 0.0)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_stylebox_override("panel", ParchmentTheme.make_parchment_panel(Color(0.08, 0.10, 0.15, 0.96), ParchmentTheme.WAX_GOLD, 8, 2))


func show_unlock(ach_title: String, reward_text: String) -> void:
	_queue.append({"title": ach_title, "reward": reward_text})
	if not _showing:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		banner.visible = false
		return
	_showing = true
	var item: Dictionary = _queue.pop_front()
	title_label.text = "ACHIEVEMENT UNLOCKED: %s" % str(item["title"]).to_upper()
	reward_label.text = "REWARD: %s" % str(item["reward"])
	banner.visible = true
	banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.22)
	tw.tween_interval(2.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_show_next)
