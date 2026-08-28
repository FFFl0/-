extends Control
## DailyReward.gd — 7-дневный цикл ежедневных наград.

signal closed

const REWARDS := [
	{"label": "50\nмонет", "coins": 50, "hints": 0, "lab_item": ""},
	{"label": "75\nмонет", "coins": 75, "hints": 0, "lab_item": ""},
	{"label": "1\nподсказка", "coins": 0, "hints": 1, "lab_item": ""},
	{"label": "100\nмонет", "coins": 100, "hints": 0, "lab_item": ""},
	{"label": "новый\nэффект", "coins": 30, "hints": 0, "lab_item": "sparkle_effect"},
	{"label": "150\nмонет", "coins": 150, "hints": 0, "lab_item": ""},
	{"label": "БОЛЬШОЙ\nБОНУС", "coins": 300, "hints": 2, "lab_item": ""},
]

const SECONDS_MIN_GAP := 20 * 3600
const SECONDS_RESET := 48 * 3600

@onready var _grid: GridContainer = $Center/Panel/Margin/VBox/DaysGrid
@onready var _status_label: Label = $Center/Panel/Margin/VBox/StatusLabel
@onready var _claim_button: Button = $Center/Panel/Margin/VBox/ClaimButton
@onready var _close_button: Button = $Center/Panel/Margin/VBox/CloseButton
@onready var _panel: PanelContainer = $Center/Panel

func _ready() -> void:
	_close_button.pressed.connect(func(): closed.emit(); queue_free())
	_claim_button.pressed.connect(_on_claim_pressed)
	_panel.scale = Vector2(0.7, 0.7)
	var tw := create_tween()
	tw.tween_property(_panel, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh()

static func is_available() -> bool:
	var info: Dictionary = SaveManager.data.get("daily_reward", {})
	var last: int = int(info.get("last_claim_unix", 0))
	var now: int = Time.get_unix_time_from_system()
	return last == 0 or (now - last) >= SECONDS_MIN_GAP

func _current_day_index() -> int:
	var info: Dictionary = SaveManager.data.get("daily_reward", {})
	var streak: int = int(info.get("streak_day", 0))
	var last: int = int(info.get("last_claim_unix", 0))
	var now: int = Time.get_unix_time_from_system()
	if last != 0 and (now - last) > SECONDS_RESET:
		streak = 0
	return streak % 7

func _refresh() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var current := _current_day_index()
	var available := is_available()

	for i in range(7):
		var slot := VBoxContainer.new()
		slot.custom_minimum_size = Vector2(120, 90)
		var day_label := Label.new()
		day_label.text = "День %d" % (i + 1)
		day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		day_label.add_theme_font_size_override("font_size", 14)
		var reward_label := Label.new()
		reward_label.text = REWARDS[i]["label"]
		reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reward_label.add_theme_font_size_override("font_size", 13)
		slot.add_child(day_label)
		slot.add_child(reward_label)
		if i < current:
			slot.modulate = Color(0.5, 0.9, 0.6, 0.8)
		elif i == current:
			slot.modulate = Color(1.0, 0.9, 0.4, 1.0) if available else Color(0.7, 0.7, 0.7, 0.8)
		else:
			slot.modulate = Color(0.5, 0.5, 0.55, 0.7)
		_grid.add_child(slot)

	_claim_button.disabled = not available
	_claim_button.text = "ЗАБРАТЬ НАГРАДУ" if available else "ПРИХОДИ ЗАВТРА"
	_status_label.text = "День %d из 7" % (current + 1)

func _on_claim_pressed() -> void:
	var day := _current_day_index()
	var reward: Dictionary = REWARDS[day]
	if int(reward.get("coins", 0)) > 0:
		CurrencyManager.add_coins(int(reward["coins"]))
	if int(reward.get("hints", 0)) > 0:
		GameManager.add_hints(int(reward["hints"]))
	var lab_item: String = reward.get("lab_item", "")
	if lab_item != "":
		var items: Array = SaveManager.data.get("lab_items_unlocked", [])
		if not items.has(lab_item):
			items.append(lab_item)
			SaveManager.data["lab_items_unlocked"] = items

	var info: Dictionary = SaveManager.data.get("daily_reward", {})
	info["last_claim_unix"] = Time.get_unix_time_from_system()
	info["streak_day"] = day + 1
	SaveManager.data["daily_reward"] = info
	SaveManager.save_game()

	AudioManager.play_sfx(AudioManager.Sfx.SUCCESS)
	Haptics.medium()
	_refresh()
