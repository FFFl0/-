extends Control
## LevelMap.gd — карта прохождения: список уровней со звёздами и блокировкой.

const MAX_SHOWN_LEVELS := 120

@onready var _grid: GridContainer = $UIRoot/VBox/Scroll/LevelsGrid
@onready var _back_button: Button = $UIRoot/VBox/TopBar/BackButton
@onready var _coin_label: Label = $UIRoot/VBox/TopBar/CoinLabel

func _ready() -> void:
	_back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	_coin_label.text = "🪙 %d" % CurrencyManager.get_coins()
	_build_grid()

func _build_grid() -> void:
	for c in _grid.get_children():
		c.queue_free()
	var count: int = min(LevelManager.total_levels(), MAX_SHOWN_LEVELS)
	for i in range(1, count + 1):
		_grid.add_child(_make_level_button(i))

func _make_level_button(level_id: int) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(120, 100)
	box.add_theme_constant_override("separation", 4)

	var button := Button.new()
	button.custom_minimum_size = Vector2(110, 64)
	button.add_theme_font_size_override("font_size", 22)
	button.text = str(level_id)

	var unlocked := SaveManager.is_level_unlocked(level_id)
	var progress := SaveManager.get_level_progress(level_id)
	var stars := int(progress.get("stars", 0))

	if not unlocked:
		button.disabled = true
		button.text = "🔒"
	else:
		button.pressed.connect(func(): _open_level(level_id))
		if level_id == int(SaveManager.data.get("unlocked_max_level", 1)):
			button.modulate = Color(1.0, 0.92, 0.6, 1.0)

	var stars_label := Label.new()
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_label.add_theme_font_size_override("font_size", 14)
	stars_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3, 1.0))
	if unlocked:
		var s := ""
		for i in range(3):
			s += "★" if i < stars else "☆"
		stars_label.text = s
	else:
		stars_label.text = ""

	box.add_child(button)
	box.add_child(stars_label)
	return box

func _open_level(level_id: int) -> void:
	LevelManager.set_current_level(level_id)
	get_tree().change_scene_to_file("res://scenes/Game.tscn")
