extends Control
## Laboratory.gd — косметические улучшения лаборатории. Не влияет на баланс
## игры: только внешний вид (декорации, фоны, типы колб, эффекты).

const ITEMS_PATH := "res://data/laboratory_items.json"

@onready var _back_button: Button = $UIRoot/VBox/TopBar/BackButton
@onready var _coin_label: Label = $UIRoot/VBox/TopBar/CoinLabel
@onready var _list: VBoxContainer = $UIRoot/VBox/Scroll/ItemsList

var _items: Array = []

func _ready() -> void:
	_back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	_load_items()
	_refresh_coins()
	_build_list()
	CurrencyManager.coins_changed.connect(func(_v): _refresh_coins())

func _load_items() -> void:
	if not FileAccess.file_exists(ITEMS_PATH):
		return
	var f := FileAccess.open(ITEMS_PATH, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_ARRAY:
		_items = parsed

func _refresh_coins() -> void:
	_coin_label.text = "🪙 %d" % CurrencyManager.get_coins()

func _build_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	var unlocked: Array = SaveManager.data.get("lab_items_unlocked", [])
	for item in _items:
		_list.add_child(_make_item_row(item, unlocked.has(item["id"])))

func _make_item_row(item: Dictionary, owned: bool) -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.22, 0.85)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := Label.new()
	name_label.text = item.get("name", "???")
	name_label.add_theme_font_size_override("font_size", 18)
	var cat_label := Label.new()
	cat_label.text = item.get("category", "")
	cat_label.add_theme_font_size_override("font_size", 13)
	cat_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8, 1.0))
	info.add_child(name_label)
	info.add_child(cat_label)

	var action := Button.new()
	action.custom_minimum_size = Vector2(120, 48)
	action.add_theme_font_size_override("font_size", 15)
	var cost := int(item.get("cost", 0))
	if owned:
		action.text = "✓ Открыто"
		action.disabled = true
	else:
		action.text = "🪙 %d" % cost
		action.disabled = CurrencyManager.get_coins() < cost
		action.pressed.connect(func(): _buy_item(item))

	row.add_child(info)
	row.add_child(action)
	panel.add_child(row)
	return panel

func _buy_item(item: Dictionary) -> void:
	var cost := int(item.get("cost", 0))
	if not CurrencyManager.spend_coins(cost):
		return
	var unlocked: Array = SaveManager.data.get("lab_items_unlocked", [])
	unlocked.append(item["id"])
	SaveManager.data["lab_items_unlocked"] = unlocked
	SaveManager.save_game()
	AudioManager.play_sfx(AudioManager.Sfx.SUCCESS)
	Haptics.medium()
	_build_list()
