extends Node
## Autoload "SaveManager" — локальное сохранение прогресса в JSON.

const SAVE_PATH := "user://save_data.json"

var data: Dictionary = {}

func _ready() -> void:
	load_game()

func _default_data() -> Dictionary:
	return {
		"version": 1,
		"coins": 100,
		"stars_total": 0,
		"levels": {},            # "1": {"stars": 3, "best_moves": 12}
		"unlocked_max_level": 1,
		"recipes_unlocked": [],
		"lab_items_unlocked": ["default_table", "default_shelf"],
		"hints_available": 3,
		"settings": {
			"music": true,
			"sound": true,
			"vibration": true,
			"language": "ru",
		},
		"daily_reward": {
			"last_claim_unix": 0,
			"streak_day": 0,
		},
	}

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		data = _default_data()
		save_game()
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		data = _default_data()
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		data = _default_data()
		return
	data = _default_data()
	for key in (parsed as Dictionary).keys():
		data[key] = parsed[key]

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func get_level_progress(level_id: int) -> Dictionary:
	var key := str(level_id)
	if data["levels"].has(key):
		return data["levels"][key]
	return {"stars": 0, "best_moves": -1}

func set_level_progress(level_id: int, stars: int, moves: int) -> void:
	var key := str(level_id)
	var current := get_level_progress(level_id)
	var best_stars: int = max(current.get("stars", 0), stars)
	var best_moves: int = current.get("best_moves", -1)
	if best_moves < 0 or moves < best_moves:
		best_moves = moves
	data["levels"][key] = {"stars": best_stars, "best_moves": best_moves}
	if level_id + 1 > int(data.get("unlocked_max_level", 1)):
		data["unlocked_max_level"] = level_id + 1
	_recalc_total_stars()
	save_game()

func _recalc_total_stars() -> void:
	var total := 0
	for key in data["levels"].keys():
		total += int(data["levels"][key].get("stars", 0))
	data["stars_total"] = total

func is_level_unlocked(level_id: int) -> bool:
	return level_id <= int(data.get("unlocked_max_level", 1))

func get_setting(key: String, default_value = null):
	return data["settings"].get(key, default_value)

func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save_game()

func reset_progress() -> void:
	var settings := data.get("settings", {})
	data = _default_data()
	data["settings"] = settings
	save_game()
