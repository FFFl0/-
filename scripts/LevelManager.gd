extends Node
## Autoload "LevelManager" — загрузка уровней, переход между ними,
## догенерация уровней сверх заготовленного набора.

const LEVELS_PATH := "res://data/levels.json"

var levels: Array = []
var current_level_id: int = 1

func _ready() -> void:
	_load_levels()

func _load_levels() -> void:
	if not FileAccess.file_exists(LEVELS_PATH):
		levels = []
		return
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_ARRAY:
		levels = parsed

func total_levels() -> int:
	return max(levels.size(), 100)

func get_level(level_id: int) -> Dictionary:
	if level_id >= 1 and level_id <= levels.size():
		return levels[level_id - 1]
	return _generate_extra_level(level_id)

func _generate_extra_level(level_id: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = level_id * 7919 + 13
	var diff: Dictionary = LevelGenerator.difficulty_for(level_id)
	var data: Dictionary = LevelGenerator.generate(level_id, diff["colors"], diff["empty"], rng)
	data["special"] = _special_for_level(level_id)
	return data

func _special_for_level(level_id: int) -> Array:
	var special: Array = []
	if level_id > 10 and level_id % 6 == 0:
		special.append("frozen_bottle")
	if level_id > 40 and level_id % 9 == 0:
		special.append("chaotic_liquid")
	if level_id > 20 and level_id % 7 == 0:
		special.append("light_bonus")
	return special

func is_tutorial_level(level_id: int) -> bool:
	return level_id >= 1 and level_id <= 3

func set_current_level(level_id: int) -> void:
	current_level_id = level_id

func has_next_level(level_id: int) -> bool:
	return level_id < total_levels()
