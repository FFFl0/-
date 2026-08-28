extends Control
## LevelComplete.gd — попап победы: звёзды, награда, открытые рецепты.

signal next_pressed
signal retry_pressed
signal map_pressed

@onready var _stars: Array = [$Center/Panel/Margin/VBox/StarsRow/Star0,
	$Center/Panel/Margin/VBox/StarsRow/Star1, $Center/Panel/Margin/VBox/StarsRow/Star2]
@onready var _stats_label: Label = $Center/Panel/Margin/VBox/StatsLabel
@onready var _recipe_label: Label = $Center/Panel/Margin/VBox/RecipeLabel
@onready var _retry_button: Button = $Center/Panel/Margin/VBox/ButtonsRow/RetryButton
@onready var _next_button: Button = $Center/Panel/Margin/VBox/ButtonsRow/NextButton
@onready var _map_button: Button = $Center/Panel/Margin/VBox/MapButton
@onready var _panel: PanelContainer = $Center/Panel

const STAR_FILLED := Color(1.0, 0.82, 0.25, 1.0)
const STAR_EMPTY := Color(0.4, 0.38, 0.5, 1.0)

func _ready() -> void:
	_retry_button.pressed.connect(func(): retry_pressed.emit(); queue_free())
	_next_button.pressed.connect(func(): next_pressed.emit(); queue_free())
	_map_button.pressed.connect(func(): map_pressed.emit(); queue_free())
	_panel.scale = Vector2(0.7, 0.7)
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.25)

func setup(_level_id: int, stars: int, moves: int, coins: int, new_recipes: Array, has_next: bool) -> void:
	_stats_label.text = "Ходы: %d  ·  +%d монет" % [moves, coins]
	_next_button.disabled = not has_next
	_next_button.text = "ДАЛЬШЕ" if has_next else "ПРОЙДЕНО"

	if not new_recipes.is_empty():
		var names := []
		for r in new_recipes:
			names.append(r.get("name", "???"))
		_recipe_label.text = "НОВАЯ РЕЦЕПТУРА ОТКРЫТА!\n" + ", ".join(names)
		_recipe_label.visible = true
		AudioManager.play_sfx(AudioManager.Sfx.RECIPE_UNLOCK)

	for s in _stars:
		s.modulate = STAR_EMPTY
	await get_tree().create_timer(0.3).timeout
	for i in range(stars):
		if i >= _stars.size():
			break
		var star: Label = _stars[i]
		star.modulate = STAR_FILLED
		star.scale = Vector2(0.3, 0.3)
		var tw := create_tween()
		tw.tween_property(star, "scale", Vector2(1.3, 1.3), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "scale", Vector2(1.0, 1.0), 0.12)
		AudioManager.play_sfx(AudioManager.Sfx.STAR)
		Haptics.light()
		await get_tree().create_timer(0.22).timeout
