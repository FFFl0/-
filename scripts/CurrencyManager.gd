extends Node
## Autoload "CurrencyManager" — алхимические монеты (косметическая валюта).

signal coins_changed(new_amount: int)

func get_coins() -> int:
	return int(SaveManager.data.get("coins", 0))

func add_coins(amount: int) -> void:
	if amount == 0:
		return
	SaveManager.data["coins"] = get_coins() + amount
	SaveManager.save_game()
	coins_changed.emit(get_coins())

func spend_coins(amount: int) -> bool:
	if get_coins() < amount:
		return false
	SaveManager.data["coins"] = get_coins() - amount
	SaveManager.save_game()
	coins_changed.emit(get_coins())
	return true

func reward_for_level(stars: int) -> int:
	var base := 20
	var bonus := stars * 15
	return base + bonus
