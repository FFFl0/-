extends Control
class_name Bottle
## Колба с алхимической эссенцией. Хранит содержимое (слои снизу вверх)
## и умеет отрисовывать себя процедурно (без внешних текстур).

signal tapped(index: int)

const CAPACITY := 4
const SIZE := Vector2(104, 224)
const BODY_TOP := 34.0
const BODY_RADIUS := 16.0
const BORDER := 6.0
const NECK_WIDTH := 42.0
const NECK_HEIGHT := 30.0

var colors: Array = []          # int[] снизу вверх, макс. CAPACITY
var locked_moves: int = 0
var bottle_index: int = -1
var special_flags: Array = []   # "frozen_bottle" | "chaotic_liquid" | "light_bonus"

var _selected := false
var _hint_glow := false
var _base_position: Vector2
var _bubble_particles: CPUParticles2D
var _burst_particles: CPUParticles2D
var _chaos_time := 0.0

func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = SIZE * 0.5
	_setup_particles()
	set_process(true)
	queue_redraw()
	# Колба — дочерний узел GridContainer: контейнер расставляет позиции детей
	# только на первом sort-проходе, который выполняется чуть позже добавления
	# в дерево. Ждём один кадр, чтобы запомнить именно итоговую позицию слота,
	# а не (0,0) до раскладки.
	await get_tree().process_frame
	_base_position = position

func _setup_particles() -> void:
	_bubble_particles = CPUParticles2D.new()
	_bubble_particles.position = Vector2(SIZE.x * 0.5, SIZE.y - 30)
	_bubble_particles.amount = 6
	_bubble_particles.lifetime = 1.6
	_bubble_particles.emitting = false
	_bubble_particles.direction = Vector2.UP
	_bubble_particles.spread = 12.0
	_bubble_particles.gravity = Vector2(0, -18)
	_bubble_particles.initial_velocity_min = 6.0
	_bubble_particles.initial_velocity_max = 18.0
	_bubble_particles.scale_amount_min = 1.5
	_bubble_particles.scale_amount_max = 3.0
	_bubble_particles.color = Color(1, 1, 1, 0.35)
	add_child(_bubble_particles)

	_burst_particles = CPUParticles2D.new()
	_burst_particles.position = Vector2(SIZE.x * 0.5, BODY_TOP)
	_burst_particles.amount = 14
	_burst_particles.lifetime = 0.5
	_burst_particles.one_shot = true
	_burst_particles.emitting = false
	_burst_particles.direction = Vector2.UP
	_burst_particles.spread = 100.0
	_burst_particles.gravity = Vector2(0, 240)
	_burst_particles.initial_velocity_min = 60.0
	_burst_particles.initial_velocity_max = 140.0
	_burst_particles.scale_amount_min = 2.0
	_burst_particles.scale_amount_max = 4.0
	add_child(_burst_particles)

func _process(delta: float) -> void:
	if special_flags.has("chaotic_liquid") and not colors.is_empty():
		_chaos_time += delta
		if int(_chaos_time * 2.0) % 2 == 0:
			queue_redraw()

# ---------- данные / содержимое ----------

func is_empty() -> bool:
	return colors.is_empty()

func is_full() -> bool:
	return colors.size() >= CAPACITY

func free_space() -> int:
	return CAPACITY - colors.size()

func top_color() -> int:
	if colors.is_empty():
		return -1
	return colors[colors.size() - 1]

func top_count() -> int:
	if colors.is_empty():
		return 0
	var c = colors[colors.size() - 1]
	var count := 0
	for i in range(colors.size() - 1, -1, -1):
		if colors[i] == c:
			count += 1
		else:
			break
	return count

func can_receive(color: int) -> bool:
	if is_full():
		return false
	return is_empty() or top_color() == color

func remove_top(amount: int) -> void:
	for _i in range(amount):
		if colors.is_empty():
			break
		colors.remove_at(colors.size() - 1)
	queue_redraw()
	_bubble_particles.emitting = not is_empty()

func add_top(color: int, amount: int) -> void:
	for _i in range(amount):
		if colors.size() >= CAPACITY:
			break
		colors.append(color)
	queue_redraw()
	_bubble_particles.emitting = not is_empty()

func is_bottle_complete() -> bool:
	if colors.is_empty():
		return true
	if colors.size() != CAPACITY:
		return false
	var c = colors[0]
	for v in colors:
		if v != c:
			return false
	return true

func get_state() -> Array:
	return colors.duplicate()

func set_state(arr: Array) -> void:
	colors = arr.duplicate()
	queue_redraw()
	_bubble_particles.emitting = not is_empty()

# ---------- ввод ----------

func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
	if pressed:
		accept_event()
		tapped.emit(bottle_index)

# ---------- визуальные состояния ----------

func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if value:
		tw.tween_property(self, "position", _base_position - Vector2(0, 26), 0.18)
		var tw2 := create_tween()
		tw2.tween_property(self, "scale", Vector2(1.07, 1.07), 0.18)
	else:
		tw.tween_property(self, "position", _base_position, 0.18)
		var tw3 := create_tween()
		tw3.tween_property(self, "scale", Vector2(1.0, 1.0), 0.18)

func set_hint_glow(value: bool) -> void:
	_hint_glow = value
	queue_redraw()

func play_error_shake() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees", 6.0, 0.05)
	tw.tween_property(self, "rotation_degrees", -6.0, 0.08)
	tw.tween_property(self, "rotation_degrees", 4.0, 0.08)
	tw.tween_property(self, "rotation_degrees", -3.0, 0.08)
	tw.tween_property(self, "rotation_degrees", 0.0, 0.08)

func play_receive_bounce() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 0.9), 0.08)
	tw.tween_property(self, "scale", Vector2(1.0, 1.05), 0.1)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
	_burst_particles.restart()
	_burst_particles.emitting = true

func play_win_bounce(delay: float = 0.0) -> void:
	await get_tree().create_timer(delay).timeout
	var tw := create_tween()
	tw.tween_property(self, "position", _base_position - Vector2(0, 22), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", _base_position, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_burst_particles.restart()
	_burst_particles.emitting = true

func play_unlock_intro(delay: float = 0.0) -> void:
	modulate.a = 0.0
	scale = Vector2(0.6, 0.6)
	await get_tree().create_timer(delay).timeout
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.3)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ---------- отрисовка ----------

func _draw() -> void:
	var body_rect := Rect2(0, BODY_TOP, SIZE.x, SIZE.y - BODY_TOP)
	var neck_rect := Rect2((SIZE.x - NECK_WIDTH) * 0.5, 0, NECK_WIDTH, NECK_HEIGHT + 6)

	# тень под колбой
	draw_rect(Rect2(8, SIZE.y - 6, SIZE.x - 16, 10), Color(0, 0, 0, 0.25), true)

	# содержимое (клип по внутренней области)
	_draw_liquid(body_rect)

	# стеклянный корпус
	var glass_col := Color(0.55, 0.85, 0.95, 0.16)
	var glass_border := Color(0.75, 0.95, 1.0, 0.55) if not _hint_glow else Color(1.0, 0.9, 0.4, 0.95)
	_draw_rounded_rect(body_rect, BODY_RADIUS, glass_col)
	_draw_rounded_rect(neck_rect, 6.0, glass_col)
	_draw_rounded_rect_outline(body_rect, BODY_RADIUS, glass_border, false, 3.0)
	_draw_rounded_rect_outline(neck_rect, 6.0, glass_border, false, 3.0)

	if _hint_glow:
		_draw_rounded_rect_outline(body_rect.grow(3), BODY_RADIUS + 3, Color(1.0, 0.85, 0.3, 0.8), false, 4.0)

	# блик на стекле
	var glare_points := PackedVector2Array([
		Vector2(body_rect.position.x + 10, body_rect.position.y + 14),
		Vector2(body_rect.position.x + 22, body_rect.position.y + 14),
		Vector2(body_rect.position.x + 14, body_rect.end.y - 18),
		Vector2(body_rect.position.x + 6, body_rect.end.y - 18),
	])
	draw_colored_polygon(glare_points, Color(1, 1, 1, 0.18))

	# пробка
	var cork_rect := Rect2((SIZE.x - NECK_WIDTH - 6) * 0.5, -12, NECK_WIDTH + 6, 16)
	_draw_rounded_rect(cork_rect, 5.0, Color(0.55, 0.38, 0.22))
	_draw_rounded_rect_outline(cork_rect, 5.0, Color(0.35, 0.22, 0.12), false, 2.0)

	if locked_moves > 0:
		draw_rect(body_rect, Color(0.5, 0.75, 1.0, 0.28), true)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(body_rect.get_center().x - 10, body_rect.get_center().y),
			"❄" + str(locked_moves), HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(0.9, 0.97, 1.0))

func _draw_liquid(body_rect: Rect2) -> void:
	if colors.is_empty():
		return
	var inner := body_rect.grow(-BORDER)
	var layer_h: float = inner.size.y / float(CAPACITY)
	for i in range(colors.size()):
		var color_id: int = colors[i]
		var base: Color = Elements.color_of(color_id)
		var y_top: float = inner.end.y - layer_h * (i + 1)
		var rect := Rect2(inner.position.x, y_top, inner.size.x, layer_h)
		var top_layer: bool = i == colors.size() - 1
		var radius: float = BODY_RADIUS - BORDER if i == 0 else 0.0
		_draw_rounded_rect(rect, max(radius, 0.0), base)
		# лёгкий градиент — светлая полоса сверху слоя
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, min(6.0, rect.size.y))),
			Color(1, 1, 1, 0.16), true)
		if top_layer:
			var glow := Elements.glow_of(color_id)
			draw_rect(Rect2(rect.position - Vector2(2, 2), rect.size + Vector2(4, 4)), glow, true)
			_draw_rounded_rect(rect, max(radius, 0.0), base)
			draw_rect(Rect2(rect.position, Vector2(rect.size.x, min(6.0, rect.size.y))),
				Color(1, 1, 1, 0.16), true)
		if special_flags.has("light_bonus") and i == colors.size() - 1:
			draw_circle(Vector2(rect.get_center().x, rect.get_center().y), 5.0, Color(1, 0.95, 0.6, 0.9))
		if special_flags.has("chaotic_liquid"):
			# косметическое мерцание — НЕ влияет на реальный цвет/логику совмещения
			var ids: Array = Elements.all_ids()
			var shimmer_id = ids[(i + int(_chaos_time * 2.0)) % ids.size()]
			var shimmer := Elements.glow_of(shimmer_id)
			var spark_x: float = rect.position.x + rect.size.x * (0.25 + 0.5 * fmod(_chaos_time * 0.7 + i * 0.3, 1.0))
			draw_circle(Vector2(spark_x, rect.get_center().y), 3.0, shimmer)

func _draw_rounded_rect(rect: Rect2, radius: float, color: Color) -> void:
	var points := _rounded_rect_points(rect, radius)
	draw_colored_polygon(points, color)

func _draw_rounded_rect_outline(rect: Rect2, radius: float, color: Color, _unused: bool, width: float) -> void:
	var points := _rounded_rect_points(rect, radius)
	points.append(points[0])
	draw_polyline(points, color, width, true)

func _rounded_rect_points(rect: Rect2, radius: float, seg: int = 6) -> PackedVector2Array:
	radius = max(0.0, min(radius, min(rect.size.x, rect.size.y) * 0.5))
	var pts := PackedVector2Array()
	var corners := [
		Vector2(rect.end.x - radius, rect.position.y + radius),
		Vector2(rect.end.x - radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.position.y + radius),
	]
	var start_angles := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c in range(4):
		var center: Vector2 = corners[c]
		var start_angle: float = start_angles[c]
		for s in range(seg + 1):
			var a: float = start_angle + (PI * 0.5) * (float(s) / float(seg))
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts
