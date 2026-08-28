extends Control
## Recipes.gd — «Книга алхимика»: список рецептов и их статус открытия.

@onready var _back_button: Button = $UIRoot/VBox/TopBar/BackButton
@onready var _list: VBoxContainer = $UIRoot/VBox/Scroll/RecipesList

func _ready() -> void:
	_back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	_build_list()

func _build_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	for recipe in RecipeManager.get_all():
		_list.add_child(_make_recipe_row(recipe))

func _make_recipe_row(recipe: Dictionary) -> Control:
	var unlocked: bool = RecipeManager.is_unlocked(recipe["id"])

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.22, 0.85) if unlocked else Color(0.1, 0.09, 0.14, 0.75)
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
	row.add_theme_constant_override("separation", 14)

	var icon_box := HBoxContainer.new()
	icon_box.add_theme_constant_override("separation", 2)
	var components: Array = recipe.get("components", [])
	for comp_id in components:
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(18, 18)
		sw.color = Elements.color_of(comp_id) if unlocked else Color(0.3, 0.3, 0.35)
		icon_box.add_child(sw)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := Label.new()
	name_label.text = recipe.get("name", "???") if unlocked else "???"
	name_label.add_theme_font_size_override("font_size", 18)
	if not unlocked:
		name_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
	var desc_label := Label.new()
	desc_label.text = recipe.get("description", "") if unlocked else "Неизвестно"
	desc_label.add_theme_font_size_override("font_size", 13)
	desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8, 1.0))
	info.add_child(name_label)
	info.add_child(desc_label)

	var status := Label.new()
	status.add_theme_font_size_override("font_size", 15)
	if unlocked:
		status.text = "✓ Открыт"
		status.add_theme_color_override("font_color", Color(0.5, 0.95, 0.6))
	else:
		status.text = "??? Неизвестно\nур. %d" % int(recipe.get("unlock_level", 0))
		status.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))

	row.add_child(icon_box)
	row.add_child(info)
	row.add_child(status)
	panel.add_child(row)
	return panel
