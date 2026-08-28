extends Node
## LevelGenerator — процедурная генерация гарантированно решаемых уровней.
##
## Метод: собираем состояние "решено" (N колб, каждая заполнена одним цветом)
## и выполняем случайные ОБРАТНЫЕ переливания (unpour), тем самым перемешивая
## жидкости. Любая последовательность обратных ходов из решённого состояния
## обратима вперёд, поэтому построенный так уровень гарантированно решаем.
class_name LevelGenerator

const CAPACITY := 4

## Строит один уровень. Возвращает Dictionary в формате levels.json.
static func generate(level_num: int, num_colors: int, empty_bottles: int,
		rng: RandomNumberGenerator, shuffle_moves: int = -1) -> Dictionary:
	var total_bottles: int = num_colors + empty_bottles
	var colors: Array = Elements.all_ids().slice(0, num_colors)

	var solved: Array = []
	for c in colors:
		var layer: Array = []
		for _i in range(CAPACITY):
			layer.append(c)
		solved.append(layer)
	for _i in range(empty_bottles):
		solved.append([])

	if shuffle_moves <= 0:
		shuffle_moves = int(clamp(4.0 + float(level_num - 1) * 0.85, 4.0, 90.0))

	var state: Array = _deep_copy(solved)
	var scramble_moves: Array = []
	var attempts := 0
	var max_attempts: int = shuffle_moves * 12

	while scramble_moves.size() < shuffle_moves and attempts < max_attempts:
		attempts += 1
		var from: int = rng.randi_range(0, total_bottles - 1)
		var to: int = rng.randi_range(0, total_bottles - 1)
		if from == to:
			continue
		# "unpour": берём верхний слой из `to` и кладём его в `from`
		# (эквивалент обратного хода pour(from -> to) в решателе).
		if _can_unpour(state, from, to):
			_apply_unpour(state, from, to)
			scramble_moves.append([to, from])

	# Форвардное решение — обратный порядок перемешивающих ходов.
	var solution: Array = []
	for i in range(scramble_moves.size() - 1, -1, -1):
		solution.append(scramble_moves[i])

	return {
		"id": level_num,
		"num_bottles": total_bottles,
		"num_colors": num_colors,
		"empty_bottles": empty_bottles,
		"capacity": CAPACITY,
		"bottles": state,
		"max_moves": max(int(solution.size() * 1.6), solution.size() + 4),
		"optimal_moves": solution.size(),
		"solution": solution,
		"special": [],
	}

## Обратный ход: перекладывает верхний слой `to` обратно в `from`,
## как если бы до этого был выполнен ход pour(from, to).
static func _can_unpour(state: Array, from: int, to: int) -> bool:
	var a: Array = state[from]
	var b: Array = state[to]
	if b.is_empty():
		return false
	if a.size() >= CAPACITY:
		return false
	if not a.is_empty() and a[a.size() - 1] != b[b.size() - 1]:
		return false
	return true

static func _apply_unpour(state: Array, from: int, to: int) -> void:
	var a: Array = state[from]
	var b: Array = state[to]
	var top = b[b.size() - 1]
	var count := 0
	for k in range(b.size() - 1, -1, -1):
		if b[k] == top:
			count += 1
		else:
			break
	var space: int = CAPACITY - a.size()
	var n: int = min(count, space)
	for _i in range(n):
		b.remove_at(b.size() - 1)
		a.append(top)

static func _deep_copy(bottles: Array) -> Array:
	var out: Array = []
	for b in bottles:
		out.append((b as Array).duplicate())
	return out

## Параметры сложности для уровня level_num (1-based) — используется,
## если требуется догенерировать уровни сверх заготовленных в levels.json.
static func difficulty_for(level_num: int) -> Dictionary:
	var breakpoints := [
		[1, 3, 1], [10, 4, 2], [25, 5, 2], [50, 6, 2], [75, 7, 3], [100, 8, 3],
	]
	if level_num >= 100:
		var extra: int = (level_num - 100) / 25
		return {"colors": 8, "empty": clamp(3 + extra / 3, 3, 4)}
	for i in range(breakpoints.size() - 1):
		var a: Array = breakpoints[i]
		var b: Array = breakpoints[i + 1]
		if level_num >= a[0] and level_num <= b[0]:
			var t := 0.0
			if b[0] != a[0]:
				t = float(level_num - a[0]) / float(b[0] - a[0])
			var colors: int = round(lerp(float(a[1]), float(b[1]), t))
			var empty: int = round(lerp(float(a[2]), float(b[2]), t))
			return {"colors": clamp(colors, 3, 8), "empty": clamp(empty, 1, 3)}
	return {"colors": 3, "empty": 1}
