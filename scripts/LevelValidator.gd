extends Node
## LevelValidator — проверка решаемости уровня и BFS-солвер.
## Используется и как инструмент валидации данных, и как движок подсказок
## (LevelManager/GameManager вызывают find_solution для кнопки "подсказка").
class_name LevelValidator

const CAPACITY := 4

## Возвращает true, если конфигурация уровня решаема.
## bottles: Array[Array[int]] — состояние колб (снизу вверх), пустые = [].
static func is_solvable(bottles: Array, max_states: int = 200000) -> bool:
	return not find_solution(bottles, max_states).is_empty() or _is_solved(bottles)

## Полный BFS-поиск решения. Возвращает список ходов [[from, to], ...]
## либо пустой массив, если решение не найдено в пределах max_states.
static func find_solution(bottles: Array, max_states: int = 200000) -> Array:
	if _is_solved(bottles):
		return []

	var start_state: Array = _deep_copy(bottles)
	var start_key: String = _state_key(start_state)

	var frontier: Array = [start_state]
	var came_from := {start_key: null}          # key -> {prev_key, move}
	var visited := {start_key: true}

	var head := 0
	while head < frontier.size():
		var state: Array = frontier[head]
		head += 1
		if visited.size() > max_states:
			return []

		var n: int = state.size()
		for i in range(n):
			if (state[i] as Array).is_empty():
				continue
			for j in range(n):
				if i == j:
					continue
				if not _can_pour(state, i, j):
					continue
				var next_state: Array = _deep_copy(state)
				_apply_pour(next_state, i, j)
				var key := _state_key(next_state)
				if visited.has(key):
					continue
				visited[key] = true
				came_from[key] = {"prev": _state_key(state), "move": [i, j]}
				if _is_solved(next_state):
					return _reconstruct(came_from, key)
				frontier.append(next_state)
	return []

static func _reconstruct(came_from: Dictionary, goal_key: String) -> Array:
	var path: Array = []
	var key: String = goal_key
	while came_from.has(key) and came_from[key] != null:
		var entry: Dictionary = came_from[key]
		path.push_front(entry["move"])
		key = entry["prev"]
	return path

static func _is_solved(bottles: Array) -> bool:
	for b in bottles:
		var arr: Array = b
		if arr.is_empty():
			continue
		if arr.size() != CAPACITY:
			return false
		var c = arr[0]
		for v in arr:
			if v != c:
				return false
	return true

static func _can_pour(bottles: Array, from: int, to: int) -> bool:
	var a: Array = bottles[from]
	var b: Array = bottles[to]
	if a.is_empty():
		return false
	if b.size() >= CAPACITY:
		return false
	var top = a[a.size() - 1]
	if not b.is_empty() and b[b.size() - 1] != top:
		return false
	# запрет бессмысленного хода: переливание из полной однородной колбы в пустую
	if b.is_empty() and a.size() == CAPACITY:
		var uniform := true
		for v in a:
			if v != top:
				uniform = false
				break
		if uniform:
			return false
	return true

static func _apply_pour(bottles: Array, from: int, to: int) -> void:
	var a: Array = bottles[from]
	var b: Array = bottles[to]
	var top = a[a.size() - 1]
	var count := 0
	for k in range(a.size() - 1, -1, -1):
		if a[k] == top:
			count += 1
		else:
			break
	var space: int = CAPACITY - b.size()
	var move_count: int = min(count, space)
	for _i in range(move_count):
		a.remove_at(a.size() - 1)
		b.append(top)

static func _state_key(bottles: Array) -> String:
	var parts := PackedStringArray()
	for b in bottles:
		var arr: Array = b
		var s := ""
		for v in arr:
			s += str(v) + ","
		parts.append(s)
	return "|".join(parts)

static func _deep_copy(bottles: Array) -> Array:
	var out: Array = []
	for b in bottles:
		out.append((b as Array).duplicate())
	return out
