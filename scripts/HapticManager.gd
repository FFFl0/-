extends Node
## Autoload "Haptics" — тактильная отдача на Android (Input.vibrate_handheld).
## На платформах без вибро (десктоп/веб) вызовы просто ничего не делают.

func _enabled() -> bool:
	return bool(SaveManager.get_setting("vibration", true))

func light() -> void:
	if _enabled():
		Input.vibrate_handheld(15)

func medium() -> void:
	if _enabled():
		Input.vibrate_handheld(30)

func error() -> void:
	if _enabled():
		Input.vibrate_handheld(60)

func win() -> void:
	if _enabled():
		Input.vibrate_handheld(80)
