extends Control
## Settings.gd — настройки звука, вибрации, языка и сброс прогресса.

@onready var _back_button: Button = $UIRoot/VBox/TopBar/BackButton
@onready var _music_toggle: CheckButton = $UIRoot/VBox/MusicRow/MusicToggle
@onready var _sound_toggle: CheckButton = $UIRoot/VBox/SoundRow/SoundToggle
@onready var _vibration_toggle: CheckButton = $UIRoot/VBox/VibrationRow/VibrationToggle
@onready var _ru_button: Button = $UIRoot/VBox/LanguageRow/RuButton
@onready var _en_button: Button = $UIRoot/VBox/LanguageRow/EnButton
@onready var _reset_button: Button = $UIRoot/VBox/ResetButton
@onready var _reset_confirm: ConfirmationDialog = $ResetConfirm

func _ready() -> void:
	_back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))

	_music_toggle.button_pressed = bool(SaveManager.get_setting("music", true))
	_sound_toggle.button_pressed = bool(SaveManager.get_setting("sound", true))
	_vibration_toggle.button_pressed = bool(SaveManager.get_setting("vibration", true))
	_set_language_buttons(String(SaveManager.get_setting("language", "ru")))

	_music_toggle.toggled.connect(func(v): AudioManager.set_music_enabled(v))
	_sound_toggle.toggled.connect(func(v): AudioManager.set_sound_enabled(v))
	_vibration_toggle.toggled.connect(func(v): SaveManager.set_setting("vibration", v))
	_ru_button.pressed.connect(func(): _set_language("ru"))
	_en_button.pressed.connect(func(): _set_language("en"))

	_reset_button.pressed.connect(func(): _reset_confirm.popup_centered())
	_reset_confirm.confirmed.connect(_on_reset_confirmed)

func _set_language(lang: String) -> void:
	SaveManager.set_setting("language", lang)
	_set_language_buttons(lang)

func _set_language_buttons(lang: String) -> void:
	_ru_button.button_pressed = lang == "ru"
	_en_button.button_pressed = lang == "en"

func _on_reset_confirmed() -> void:
	SaveManager.reset_progress()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
