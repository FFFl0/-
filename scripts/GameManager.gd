extends Node
## Autoload "GameManager" — состояние текущей партии: ходы, победа,
## undo/redo, рестарт, подсказки. Не хранит визуальные ноды напрямую —
## получает ссылки на экземпляры Bottle от Game.gd через begin_level().

signal pour_success(from: int, to: int, color: int, amount: int)
signal pour_failed(from: int, to: int)
signal selection_changed(index: int)
signal level_completed(stars: int, moves: int, used_hint: bool)
signal moves_changed(moves: int)
signal state_restored
signal hint_ready(from: int, to: int)
signal hint_unavailable

const MAX_HISTORY := 200

var bottles: Array = []           # Array[Bottle]
var level_data: Dictionary = {}
var moves: int = 0
var undo_count: int = 0
var hint_used_this_level: bool = false
var selected_index: int = -1

var _history: Array = []          # snapshots before each move
var _redo_stack: Array = []
var _initial_snapshot: Dictionary = {}

func hints_left() -> int:
	return int(SaveManager.data.get("hints_available", 0))

func begin_level(data: Dictionary, bottle_nodes: Array) -> void:
	level_data = data
	bottles = bottle_nodes
	moves = 0
	undo_count = 0
	hint_used_this_level = false
	selected_index = -1
	_history.clear()
	_redo_stack.clear()
	_initial_snapshot = _snapshot()
	moves_changed.emit(moves)

func _snapshot() -> Dictionary:
	var states: Array = []
	var locks: Array = []
	for b in bottles:
		states.append(b.get_state())
		locks.append(b.locked_moves)
	return {"states": states, "locks": locks, "moves": moves}

func _restore(snap: Dictionary) -> void:
	var states: Array = snap["states"]
	var locks: Array = snap["locks"]
	for i in range(bottles.size()):
		bottles[i].set_state(states[i].duplicate())
		bottles[i].locked_moves = locks[i]
	moves = snap["moves"]
	selected_index = -1
	moves_changed.emit(moves)
	state_restored.emit()

func handle_bottle_tap(index: int) -> void:
	if index < 0 or index >= bottles.size():
		return
	if bottles[index].locked_moves > 0:
		AudioManager.play_sfx(AudioManager.Sfx.ERROR)
		Haptics.error()
		pour_failed.emit(index, index)
		return
	if selected_index == -1:
		if bottles[index].is_empty():
			return
		selected_index = index
		selection_changed.emit(index)
		AudioManager.play_sfx(AudioManager.Sfx.SELECT)
		Haptics.light()
		return
	if selected_index == index:
		selected_index = -1
		selection_changed.emit(-1)
		return
	var from := selected_index
	selected_index = -1
	selection_changed.emit(-1)
	pour(from, index)

func can_pour(from: int, to: int) -> bool:
	if from == to:
		return false
	if from < 0 or to < 0 or from >= bottles.size() or to >= bottles.size():
		return false
	var a = bottles[from]
	var b = bottles[to]
	if a.locked_moves > 0 or b.locked_moves > 0:
		return false
	if a.is_empty():
		return false
	if b.is_full():
		return false
	if not b.is_empty() and b.top_color() != a.top_color():
		return false
	return true

func pour(from: int, to: int) -> Dictionary:
	if not can_pour(from, to):
		AudioManager.play_sfx(AudioManager.Sfx.ERROR)
		Haptics.error()
		pour_failed.emit(from, to)
		return {"success": false}

	_history.append(_snapshot())
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
	_redo_stack.clear()

	var a = bottles[from]
	var b = bottles[to]
	var color: int = a.top_color()
	var amount: int = min(a.top_count(), b.free_space())
	a.remove_top(amount)
	b.add_top(color, amount)
	moves += 1
	_tick_locks()

	AudioManager.play_sfx(AudioManager.Sfx.POUR)
	Haptics.medium()
	moves_changed.emit(moves)
	pour_success.emit(from, to, color, amount)

	if _check_win():
		_on_level_won()

	return {"success": true, "color": color, "amount": amount}

func _tick_locks() -> void:
	for b in bottles:
		if b.locked_moves > 0:
			b.locked_moves -= 1

func undo() -> bool:
	if _history.is_empty():
		return false
	_redo_stack.append(_snapshot())
	var snap: Dictionary = _history.pop_back()
	_restore(snap)
	undo_count += 1
	AudioManager.play_sfx(AudioManager.Sfx.UNDO)
	Haptics.light()
	return true

func redo() -> bool:
	if _redo_stack.is_empty():
		return false
	_history.append(_snapshot())
	var snap: Dictionary = _redo_stack.pop_back()
	_restore(snap)
	AudioManager.play_sfx(AudioManager.Sfx.UNDO)
	return true

func restart() -> void:
	_history.clear()
	_redo_stack.clear()
	undo_count = 0
	selected_index = -1
	_restore(_initial_snapshot)

func _check_win() -> bool:
	for b in bottles:
		if not b.is_bottle_complete():
			return false
	return true

func _on_level_won() -> void:
	var stars := calc_stars()
	AudioManager.play_sfx(AudioManager.Sfx.WIN)
	Haptics.win()
	level_completed.emit(stars, moves, hint_used_this_level)

func calc_stars() -> int:
	var optimal: int = int(level_data.get("optimal_moves", moves))
	var max_moves: int = int(level_data.get("max_moves", optimal * 2))
	if optimal <= 0:
		optimal = 1
	if undo_count == 0 or moves <= optimal:
		return 3
	elif moves <= max_moves:
		return 2
	return 1

## Возвращает подсказку [from, to] либо null, если подсказок не осталось
## или решение не найдено.
func request_hint():
	if hints_left() <= 0:
		hint_unavailable.emit()
		return null
	var state: Array = []
	for b in bottles:
		state.append(b.get_state())
	var solution: Array = LevelValidator.find_solution(state, 60000)
	var move = null
	# find_solution не знает про заморозку колб (locked_moves), поэтому
	# первый ход решения проверяем через can_pour перед показом игроку.
	if not solution.is_empty() and can_pour(solution[0][0], solution[0][1]):
		move = solution[0]
	else:
		move = _heuristic_hint(state)
	if move == null:
		hint_unavailable.emit()
		return null
	SaveManager.data["hints_available"] = hints_left() - 1
	SaveManager.save_game()
	hint_used_this_level = true
	hint_ready.emit(move[0], move[1])
	return move

func _heuristic_hint(state: Array):
	var n: int = state.size()
	var best = null
	var best_score := -999
	for i in range(n):
		for j in range(n):
			if i == j:
				continue
			if not can_pour(i, j):
				continue
			var score := 0
			var a: Array = state[i]
			var b: Array = state[j]
			var amount: int = min(_top_count(a), 4 - b.size())
			if b.size() + amount == 4:
				score += 3
			if a.size() - amount == 0:
				score += 2
			if score > best_score:
				best_score = score
				best = [i, j]
	return best

func _top_count(arr: Array) -> int:
	if arr.is_empty():
		return 0
	var c = arr[arr.size() - 1]
	var count := 0
	for k in range(arr.size() - 1, -1, -1):
		if arr[k] == c:
			count += 1
		else:
			break
	return count

func add_hints(amount: int) -> void:
	SaveManager.data["hints_available"] = hints_left() + amount
	SaveManager.save_game()

func add_moves_bonus(_amount: int) -> void:
	# зарезервировано для rewarded-видео "+5 ходов" — расширяет max_moves
	if level_data.has("max_moves"):
		level_data["max_moves"] = int(level_data["max_moves"]) + _amount
