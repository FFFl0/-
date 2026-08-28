extends Node
## Autoload "Elements" — справочник алхимических эссенций (цветов) игры.
## Индекс в массиве COLORS == id цвета, используемый во всех данных уровней.

const CAPACITY := 4  ## слоёв в одной колбе

const FIRE := 0
const WATER := 1
const EARTH := 2
const AIR := 3
const NATURE := 4
const DARK := 5
const LIGHT := 6
const MAGIC := 7

const NAMES_RU := {
	FIRE: "Огонь",
	WATER: "Вода",
	EARTH: "Земля",
	AIR: "Воздух",
	NATURE: "Природа",
	DARK: "Тьма",
	LIGHT: "Свет",
	MAGIC: "Магия",
}

## Основной насыщенный цвет каждой эссенции.
const BASE_COLOR := {
	FIRE: Color(0.95, 0.24, 0.14),
	WATER: Color(0.16, 0.56, 0.96),
	EARTH: Color(0.55, 0.38, 0.16),
	AIR: Color(0.78, 0.92, 0.95),
	NATURE: Color(0.22, 0.78, 0.36),
	DARK: Color(0.32, 0.12, 0.42),
	LIGHT: Color(0.98, 0.82, 0.28),
	MAGIC: Color(0.68, 0.26, 0.88),
}

## Мягкое свечение (используется в псевдо-glow отрисовке).
const GLOW_COLOR := {
	FIRE: Color(1.0, 0.5, 0.3, 0.55),
	WATER: Color(0.4, 0.8, 1.0, 0.55),
	EARTH: Color(0.8, 0.65, 0.35, 0.45),
	AIR: Color(0.9, 1.0, 1.0, 0.45),
	NATURE: Color(0.5, 1.0, 0.55, 0.5),
	DARK: Color(0.55, 0.25, 0.75, 0.55),
	LIGHT: Color(1.0, 0.95, 0.6, 0.6),
	MAGIC: Color(0.85, 0.45, 1.0, 0.55),
}

func color_of(id: int) -> Color:
	return BASE_COLOR.get(id, Color.WHITE)

func glow_of(id: int) -> Color:
	return GLOW_COLOR.get(id, Color(1, 1, 1, 0.3))

func name_of(id: int) -> String:
	return NAMES_RU.get(id, "???")

func all_ids() -> Array:
	return [FIRE, WATER, EARTH, AIR, NATURE, DARK, LIGHT, MAGIC]
