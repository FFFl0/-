extends Control
## Game.gd — контроллер игрового экрана: раскладка колб, ввод, UI, обучение.

const BOTTLE_SCENE := preload("res://scenes/Bottle.tscn")
const LEVEL_COMPLETE_SCENE := preload("res://scenes/LevelComplete.tscn")

@onready var _grid: GridContainer = $UIRoot/MainVBox/BottlesCenter/BottlesGrid
@onready var _level_label: Label = $UIRoot/MainVBox/TopBar/LevelInfo/LevelLabel
@onready var _stars_label: Label = $UIRoot/MainVBox/TopBar/LevelInfo/StarsLabel
@onready var _moves_label: Label = $UIRoot/MainVBox/TopBar/MovesLabel
@onready var _undo_button: Button = $UIRoot/MainVBox/BottomBar/UndoButton
@onready var _hint_button: Button = $UIRoot/MainVBox/BottomBar/HintButton
@onready var _back_button: Button = $UIRoot/MainVBox/TopBar/BackButton
@onready var _restart_button: Button = $UIRoot/MainVBox/BottomBar/RestartButton
@onready var _tutorial_overlay: Control = $TutorialOverlay
@onready var _tutorial_label: Label = $TutorialOverlay/TutorialLabel
@onready var _popup_layer: CanvasLayer = $PopupLayer

var _bottle_nodes: Array = []
var _level_id: int = 1
var _level_data: Dictionary = {}
var _tutorial_step: int = 0
var _hint_active: Array = []

func _ready() -> void:
	_level_id = LevelManager.current_level_id
	_level_data = LevelManager.get_level(_level_id)
	_build_bottles(_level_data)
	GameManager.begin_level(_level_data, _bottle_nodes)

	GameManager.selection_changed.connect(_on_selection_changed)
	GameManager.pour_success.connect(_on_pour_success)
	GameManager.pour_failed.connect(_on_pour_failed)
	GameManager.moves_changed.connect(_on_moves_changed)
	GameManager.level_completed.connect(_on_level_completed)
	GameManager.state_restored.connect(_on_state_restored)
	GameManager.hint_ready.connect(_on_hint_ready)
	GameManager.hint_unavailable.connect(_on_hint_unavailable)

	_back_button.pressed.connect(_on_back_pressed)
	_undo_button.pressed.connect(_on_undo_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_hint_button.pressed.connect(_on_hint_pressed)

	_level_label.text = "Уровень %d" % _level_id
	_update_stars_label(SaveManager.get_level_progress(_level_id).get("stars", 0))
	_update_hint_button()
	_on_moves_changed(0)

	AudioManager.play_music("game")

	if LevelManager.is_tutorial_level(_level_id):
		_tutorial_step = 0
		_start_tutorial()
	else:
		_tutorial_overlay.visible = false

func _build_bottles(data: Dictionary) -> void:
	for c in _grid.get_children():
		c.queue_free()
	_bottle_nodes.clear()

	var bottle_states: Array = data.get("bottles", [])
	var count: int = bottle_states.size()
	_grid.columns = 4 if count <= 8 else (5 if count <= 10 else 6)

	var scale_factor := 1.0
	if count > 10:
		scale_factor = 0.68
	elif count > 8:
		scale_factor = 0.78
	elif count > 6:
		scale_factor = 0.9

	var specials: Array = data.get("special", [])
	var frozen_target := -1
	var chaos_target := -1
	var bonus_target := -1
	var non_empty: Array = []
	for i in range(count):
		if not (bottle_states[i] as Array).is_empty():
			non_empty.append(i)
	if specials.has("frozen_bottle") and not non_empty.is_empty():
		frozen_target = non_empty[randi() % non_empty.size()]
	if specials.has("chaotic_liquid") and not non_empty.is_empty():
		chaos_target = non_empty[randi() % non_empty.size()]
	if specials.has("light_bonus") and not non_empty.is_empty():
		bonus_target = non_empty[randi() % non_empty.size()]

	for i in range(count):
		var bottle: Bottle = BOTTLE_SCENE.instantiate()
		_grid.add_child(bottle)
		bottle.bottle_index = i
		bottle.set_state(bottle_states[i])
		if i == frozen_target:
			bottle.locked_moves = 3
		if i == chaos_target:
			bottle.special_flags.append("chaotic_liquid")
		if i == bonus_target:
			bottle.special_flags.append("light_bonus")
		bottle.tapped.connect(_on_bottle_tapped)
		bottle.play_unlock_intro(i * 0.03)
		_bottle_nodes.append(bottle)

	# Ждём один кадр, чтобы GridContainer разложил детей и мы знали его
	# фактический размер, затем масштабируем сетку вокруг её центра —
	# так CenterContainer продолжает держать её по центру экрана.
	await get_tree().process_frame
	_grid.pivot_offset = _grid.size * 0.5
	_grid.scale = Vector2(scale_factor, scale_factor)

func _on_bottle_tapped(index: int) -> void:
	GameManager.handle_bottle_tap(index)
	if LevelManager.is_tutorial_level(_level_id):
		_advance_tutorial_on_select()

func _on_selection_changed(index: int) -> void:
	for i in range(_bottle_nodes.size()):
		_bottle_nodes[i].set_selected(i == index)

func _on_pour_success(from: int, to: int, _color: int, _amount: int) -> void:
	_bottle_nodes[to].play_receive_bounce()
	if LevelManager.is_tutorial_level(_level_id):
		_advance_tutorial_on_pour()

func _on_pour_failed(from: int, to: int) -> void:
	if from >= 0 and from < _bottle_nodes.size():
		_bottle_nodes[from].play_error_shake()
	if to != from and to >= 0 and to < _bottle_nodes.size():
		_bottle_nodes[to].play_error_shake()

func _on_moves_changed(moves: int) -> void:
	_moves_label.text = "Ходы: %d" % moves

func _on_state_restored() -> void:
	for b in _bottle_nodes:
		b.set_selected(false)
	_clear_hint()

func _update_stars_label(stars: int) -> void:
	var s := ""
	for i in range(3):
		s += "★ " if i < stars else "☆ "
	_stars_label.text = s.strip_edges()

func _update_hint_button() -> void:
	_hint_button.text = "💡%d" % GameManager.hints_left()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/LevelMap.tscn")

func _on_undo_pressed() -> void:
	GameManager.undo()

func _on_restart_pressed() -> void:
	GameManager.restart()

func _on_hint_pressed() -> void:
	GameManager.request_hint()
	_update_hint_button()

func _clear_hint() -> void:
	for i in _hint_active:
		if i < _bottle_nodes.size():
			_bottle_nodes[i].set_hint_glow(false)
	_hint_active.clear()

func _on_hint_ready(from: int, to: int) -> void:
	_clear_hint()
	_hint_active = [from, to]
	_bottle_nodes[from].set_hint_glow(true)
	_bottle_nodes[to].set_hint_glow(true)
	AudioManager.play_sfx(AudioManager.Sfx.SELECT)
	await get_tree().create_timer(2.2).timeout
	_clear_hint()

func _on_hint_unavailable() -> void:
	_hint_button.modulate = Color(1, 0.5, 0.5)
	await get_tree().create_timer(0.3).timeout
	_hint_button.modulate = Color(1, 1, 1)

func _on_level_completed(stars: int, moves: int, _used_hint: bool) -> void:
	SaveManager.set_level_progress(_level_id, stars, moves)
	var coins := CurrencyManager.reward_for_level(stars)
	for b in _bottle_nodes:
		if b.special_flags.has("light_bonus"):
			coins += 10
	CurrencyManager.add_coins(coins)
	var new_recipes: Array = RecipeManager.check_unlocks(_level_id)

	for i in range(_bottle_nodes.size()):
		_bottle_nodes[i].play_win_bounce(i * 0.05)

	await get_tree().create_timer(0.6).timeout

	var popup := LEVEL_COMPLETE_SCENE.instantiate()
	_popup_layer.add_child(popup)
	popup.setup(_level_id, stars, moves, coins, new_recipes, LevelManager.has_next_level(_level_id))
	popup.next_pressed.connect(_on_popup_next)
	popup.retry_pressed.connect(_on_popup_retry)
	popup.map_pressed.connect(_on_back_pressed)
	AdManager.maybe_show_interstitial_after_level()

func _on_popup_next() -> void:
	LevelManager.set_current_level(_level_id + 1)
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_popup_retry() -> void:
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

# ---------- обучение (уровни 1-3) ----------

func _start_tutorial() -> void:
	_tutorial_overlay.visible = true
	match _level_id:
		1:
			_tutorial_label.text = "Нажми на колбу, чтобы выбрать её"
		2:
			_tutorial_label.text = "Перелей жидкость в пустую колбу"
		3:
			_tutorial_label.text = "Одинаковые слои переливаются вместе"
	_tutorial_step = 0

func _advance_tutorial_on_select() -> void:
	if _tutorial_step == 0 and GameManager.selected_index != -1:
		_tutorial_step = 1
		_tutorial_label.text = "Теперь выбери другую колбу"

func _advance_tutorial_on_pour() -> void:
	if _tutorial_step <= 1:
		_tutorial_step = 2
		_tutorial_label.text = "Жидкость переливается!"
		await get_tree().create_timer(1.4).timeout
		_tutorial_overlay.visible = false
