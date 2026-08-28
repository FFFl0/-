extends Node
## Autoload "AdManager" — архитектура рекламы (Banner/Interstitial/Rewarded).
##
## Реального SDK нет (не подключается без внешних данных/ключей), поэтому
## менеджер работает как полностью рабочая заглушка: игра никогда не
## блокируется отсутствием рекламы, а rewarded-видео "успешно завершается"
## мгновенно, чтобы кнопки вознаграждения были тестируемы уже сейчас.
## Чтобы подключить реальный SDK (AdMob и т.п.), реализуйте те же публичные
## методы поверх соответствующего плагина Godot.

signal rewarded_ad_completed(reward_id: String)
signal interstitial_closed

var _levels_since_interstitial := 0
const INTERSTITIAL_EVERY_N_LEVELS := 4

var ads_removed := false

func is_sdk_available() -> bool:
	return false  # реальный SDK не подключён в этом прототипе

func show_banner() -> void:
	pass  # нет SDK — баннер не показывается, но вызов безопасен

func hide_banner() -> void:
	pass

func maybe_show_interstitial_after_level() -> void:
	if ads_removed:
		return
	_levels_since_interstitial += 1
	if _levels_since_interstitial >= INTERSTITIAL_EVERY_N_LEVELS:
		_levels_since_interstitial = 0
		show_interstitial()

func show_interstitial() -> void:
	if ads_removed:
		return
	# Заглушка: реальный показ отсутствует, интерстишл считается закрытым сразу.
	interstitial_closed.emit()

## reward_id: "hint" | "extra_moves" | "coins" — обрабатывается вызывающим кодом.
func show_rewarded(reward_id: String) -> void:
	# Заглушка: имитируем успешный просмотр без реального видео.
	rewarded_ad_completed.emit(reward_id)

func remove_ads() -> void:
	ads_removed = true
