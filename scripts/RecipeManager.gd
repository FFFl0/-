extends Node
## Autoload "RecipeManager" — «Книга алхимика»: коллекция рецептов,
## которые постепенно открываются по мере прохождения уровней.

signal recipe_unlocked(recipe: Dictionary)

const RECIPES_PATH := "res://data/recipes.json"

var recipes: Array = []  # [{id, name, components:[colorA,colorB], unlock_level, icon_color}]

func _ready() -> void:
	_load_recipes()

func _load_recipes() -> void:
	if not FileAccess.file_exists(RECIPES_PATH):
		recipes = []
		return
	var f := FileAccess.open(RECIPES_PATH, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_ARRAY:
		recipes = parsed

func get_all() -> Array:
	return recipes

func is_unlocked(recipe_id: String) -> bool:
	return recipe_id in SaveManager.data.get("recipes_unlocked", [])

## Вызывается при завершении уровня; открывает все рецепты, для которых
## условие unlock_level достигнуто, и возвращает список новых открытий.
func check_unlocks(reached_level: int) -> Array:
	var newly: Array = []
	var unlocked: Array = SaveManager.data.get("recipes_unlocked", [])
	for recipe in recipes:
		var rid: String = recipe["id"]
		if rid in unlocked:
			continue
		if reached_level >= int(recipe.get("unlock_level", 999)):
			unlocked.append(rid)
			newly.append(recipe)
	if not newly.is_empty():
		SaveManager.data["recipes_unlocked"] = unlocked
		SaveManager.save_game()
		for r in newly:
			recipe_unlocked.emit(r)
	return newly
