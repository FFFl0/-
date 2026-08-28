extends Control
## MainMenu.gd — главный экран.

const DAILY_REWARD_SCENE := preload("res://scenes/DailyReward.tscn")

@onready var _coin_label: Label = $CoinBar/CoinLabel
@onready var _daily_button: Button = $DailyButton
@onready var _deco_bottle: Bottle = $VBox/BottleAnchor/DecoBottle
@onready var _play_button: Button = $VBox/ButtonsBox/PlayButton
@onready var _lab_button: Button = $VBox/ButtonsBox/LabButton
@onready var _recipes_button: Button = $VBox/ButtonsBox/RecipesButton
@onready var _settings_button: Button = $VBox/ButtonsBox/SettingsButton
@onready var _popup_layer: CanvasLayer = $PopupLayer

func _ready() -> void:
	AudioManager.play_music("menu")
	_coin_label.text = str(CurrencyManager.get_coins())
	CurrencyManager.coins_changed.connect(func(v): _coin_label.text = str(v))

	_deco_bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco_bottle.set_state([Elements.MAGIC, Elements.LIGHT, Elements.WATER, Elements.FIRE])
	_animate_deco_bottle()

	_daily_button.pressed.connect(_show_daily_reward)
	_play_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/LevelMap.tscn"))
	_lab_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Laboratory.tscn"))
	_recipes_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Recipes.tscn"))
	_settings_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Settings.tscn"))

	if DailyReward.is_available():
		_pulse_daily_button()

func _animate_deco_bottle() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_deco_bottle, "position:y", _deco_bottle.position.y - 14, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_deco_bottle, "position:y", _deco_bottle.position.y, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _pulse_daily_button() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_daily_button, "scale", Vector2(1.12, 1.12), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_daily_button, "scale", Vector2(1.0, 1.0), 0.5).set_trans(Tween.TRANS_SINE)

func _show_daily_reward() -> void:
	var popup := DAILY_REWARD_SCENE.instantiate()
	_popup_layer.add_child(popup)
