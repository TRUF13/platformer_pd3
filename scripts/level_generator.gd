extends Node2D
## Генератор уровня: длинные лианы с шипами, цепочки блоков
## (часть рассыпается) и параллельные лианы.
## Узел Level в scenes/main.tscn. Параметры настраиваются в инспекторе.
##
## Расстояния между опорами считаются из физики прыжка персонажа
## (jump_speed_x, jump_speed_y, fall_gravity), поэтому каждый прыжок достижим.

signal spike_dodged   ## игрок пролетел мимо шипа на своей лиане

const BLOCK_LENGTH := 28.0
const LAND_MARGIN := 9.0   # точка приземления — чуть ниже верха блока
const GAP := Vector2(26.0, 14.0)   # минимальный зазор между опорами (по X — чтобы поместился персонаж)
const PLACE_TRIES := 12            # сколько случайных мест пробуем для новой опоры
const SAME_DIR_AFTER := 6          # после стольких неудач продолжаем цепочку в ту же сторону

@export var vine_scene: PackedScene
@export var block_scene: PackedScene
@export var crumbling_block_scene: PackedScene
@export var spike_scene: PackedScene
@export var coin_scene: PackedScene
@export var player_path: NodePath
@export var spawn_ahead := 520.0        ## на сколько пикселей вперёд генерировать
@export var first_vine_length := 520.0
@export var min_spike_gap := 70.0       ## минимальное расстояние между шипами
@export var coin_chance := 0.55
@export var crumbling_chance := 0.35    ## доля рассыпающихся блоков в цепочке
@export var parallel_vine_chance := 0.4 ## шанс, что вместо блоков рядом будет другая лиана

var player: Player
var first_vine: Climbable
var _last: Climbable   # длинная лиана, от которой строится следующий участок


func _ready() -> void:
	player = get_node(player_path)


func reset() -> void:
	var children: Array = get_children()
	for child in children:
		remove_child(child)
		child.queue_free()
	first_vine = _add_climbable(vine_scene, 90.0, -40.0, first_vine_length)
	_populate_vine(first_vine, first_vine.top_y + 220.0, first_vine.bottom_y - 50.0, 0)
	_last = first_vine


func _physics_process(_delta: float) -> void:
	if _last == null:
		return
	while _last.bottom_y < player.position.y + spawn_ahead:
		# Параллельная лиана, если для неё нашлось место, иначе — цепочка блоков.
		if not (randf() < parallel_vine_chance and _make_parallel_vine(_last)):
			_make_block_chain(_last)
	_check_spikes_and_cleanup()


# --- Участки уровня ---

## Лиана заканчивается → 3–5 блоков → новая длинная лиана.
## Каждая опора ставится только туда, где она не задевает другие опоры
## и где дуга прыжка к ней свободна.
func _make_block_chain(from: Climbable) -> void:
	var cur := from
	var start_y := from.bottom_y   # прыгаем с нижнего края лианы
	var last_dir := 0
	for i in randi_range(3, 5):
		var spot := _find_spot(cur, start_y, 48.0, 72.0, BLOCK_LENGTH, LAND_MARGIN, LAND_MARGIN, last_dir)
		if spot.is_empty():
			break   # места нет — сразу переходим к лиане
		if randf() < 0.5:
			# Монета на середине дуги прыжка.
			var half: float = (spot.dist - 20.0) / 2.0
			_add_coin(cur.position.x + spot.dir * (Player.SIDE_OFFSET + half), start_y + _arc_dy(half))
		var scene := crumbling_block_scene if randf() < crumbling_chance else block_scene
		cur = _add_climbable(scene, spot.x, spot.top, BLOCK_LENGTH)
		start_y = spot.hit_y   # на блоке не скользят — прыгаем с той же высоты
		last_dir = spot.dir

	var length := randf_range(380.0, 620.0)
	var vine_spot := _find_spot(cur, start_y, 55.0, 75.0, length, 12.0, 30.0, last_dir)
	if vine_spot.is_empty():
		vine_spot = _forced_spot(cur, start_y, last_dir)
	var vine := _add_climbable(vine_scene, vine_spot.x, vine_spot.top, length)
	_populate_vine(vine, vine_spot.hit_y + 60.0, vine.bottom_y - 50.0, 0)
	_last = vine


## Рядом с текущей лианой появляется другая длинная лиана, которая начинается
## выше её конца. Перепрыгнуть можно в любой момент, нажав от лианы.
## Текущая лиана обрывается в пустоту. Возвращает false, если места нет.
func _make_parallel_vine(from: Climbable) -> bool:
	for attempt in PLACE_TRIES:
		var dir: int = [-1, 1].pick_random()
		var dist := randf_range(60.0, 76.0)
		var x := from.position.x + dir * dist
		var top := maxf(from.top_y + 90.0, from.bottom_y - randf_range(150.0, 230.0))
		var length := randf_range(420.0, 640.0)
		if not _is_free(Rect2(x - Climbable.WIDTH / 2.0, top, Climbable.WIDTH, length)):
			continue
		var vine := _add_climbable(vine_scene, x, top, length)
		# В зоне перехода шипы только на внешней стороне — приземление безопасно.
		var landing_end := from.bottom_y + 60.0
		_populate_vine(vine, top + 30.0, landing_end, dir)
		_populate_vine(vine, landing_end + 40.0, vine.bottom_y - 50.0, 0)
		_last = vine
		return true
	return false


## Шипы по лиане. only_side: 0 — любая сторона, -1/1 — только эта сторона.
func _populate_vine(vine: Climbable, y_from: float, y_to: float, only_side: int) -> void:
	var y := y_from
	while y < y_to:
		var side: int = only_side if only_side != 0 else [-1, 1].pick_random()
		_add_spike(vine, side, y)
		if randf() < coin_chance:
			_add_coin(vine.position.x - Player.SIDE_OFFSET * side, y)   # монета на безопасной стороне
		# Чем быстрее игрок, тем реже шипы: время на реакцию не уменьшается.
		y += maxf(min_spike_gap, player.max_speed * 0.45) + randf_range(0.0, 40.0)


# --- Физика прыжка ---

## Насколько опустится персонаж, пролетев travel пикселей по горизонтали.
func _arc_dy(travel: float) -> float:
	var t := travel / player.jump_speed_x
	return player.jump_speed_y * t + 0.5 * player.fall_gravity * t * t


## Падение до касания опоры, стоящей на расстоянии dist от текущей.
## 20 = отступ персонажа от лианы (11) + полуширина персонажа (4) и опоры (5).
func _jump_drop(dist: float) -> float:
	return _arc_dy(dist - 20.0)


# --- Поиск места для опоры ---

## Ищет место для новой опоры длиной length, в которую можно допрыгнуть с cur.
## Возвращает {x, top, hit_y, dir, dist} или пустой словарь, если места нет.
func _find_spot(cur: Climbable, start_y: float, dist_min: float, dist_max: float,
		length: float, above_min: float, above_max: float, prefer_dir: int) -> Dictionary:
	for attempt in PLACE_TRIES:
		var dir: int = [-1, 1].pick_random()
		if attempt >= SAME_DIR_AFTER and prefer_dir != 0:
			dir = prefer_dir   # уходим дальше от уже поставленных блоков
		var dist := randf_range(dist_min, dist_max)
		var x := cur.position.x + dir * dist
		var hit_y := start_y + _jump_drop(dist)
		var top := hit_y - randf_range(above_min, above_max)
		var rect := Rect2(x - Climbable.WIDTH / 2.0, top, Climbable.WIDTH, length)
		if _is_free(rect) and _path_is_clear(cur, start_y, dir, dist):
			return {"x": x, "top": top, "hit_y": hit_y, "dir": dir, "dist": dist}
	return {}


## Запасной вариант, если свободного места не нашлось: дальний прыжок в ту же сторону.
func _forced_spot(cur: Climbable, start_y: float, prefer_dir: int) -> Dictionary:
	var dir: int = prefer_dir if prefer_dir != 0 else [-1, 1].pick_random()
	var dist := 75.0
	var hit_y := start_y + _jump_drop(dist)
	return {"x": cur.position.x + dir * dist, "top": hit_y - 20.0, "hit_y": hit_y, "dir": dir, "dist": dist}


## Не задевает ли прямоугольник (с зазором GAP) уже стоящие опоры.
func _is_free(rect: Rect2) -> bool:
	var area := rect.grow_individual(GAP.x, GAP.y, GAP.x, GAP.y)
	for c in _climbables():
		if area.intersects(_rect_of(c)):
			return false
	return true


## Не врежется ли персонаж в другую опору по дороге (проверяем точки дуги прыжка).
func _path_is_clear(cur: Climbable, start_y: float, dir: int, dist: float) -> bool:
	var travel := dist - 20.0
	var x0 := cur.position.x + dir * Player.SIDE_OFFSET
	var others: Array = _climbables()
	others.erase(cur)
	for i in range(1, 9):
		var tx := travel * i / 8.0
		var body := Rect2(x0 + dir * tx - 4.0, start_y + _arc_dy(tx) - 5.0, 8.0, 10.0)
		for c in others:
			if body.intersects(_rect_of(c)):
				return false
	return true


func _climbables() -> Array:
	var result: Array = []
	var children: Array = get_children()
	for child in children:
		if child is Climbable and not child.is_queued_for_deletion() and not child.broken:
			result.append(child)
	return result


func _rect_of(c) -> Rect2:
	return Rect2(c.position.x - Climbable.WIDTH / 2.0, c.top_y, Climbable.WIDTH, c.length)


# --- Создание объектов ---

func _add_climbable(scene: PackedScene, x: float, top: float, length: float) -> Climbable:
	var c: Climbable = scene.instantiate()
	c.setup(x, top, length)
	add_child(c)
	return c


func _add_spike(vine: Climbable, side: int, y: float) -> void:
	var spike = spike_scene.instantiate()
	spike.setup(vine.position.x, side, y)
	add_child(spike)


func _add_coin(x: float, y: float) -> void:
	var coin = coin_scene.instantiate()
	coin.position = Vector2(x, y)
	add_child(coin)


func _check_spikes_and_cleanup() -> void:
	var limit := player.position.y - 260.0
	var children: Array = get_children()
	for child in children:
		if child.is_queued_for_deletion():
			continue
		# Шип остался выше игрока — увернулся (считаем только шипы своей лианы).
		if child.is_in_group("hazards") and not child.get_meta("passed", false) \
				and player.position.y > child.position.y + 10.0:
			child.set_meta("passed", true)
			if player.is_alive() and absf(child.position.x - player.position.x) < 24.0:
				spike_dodged.emit()
		# Всё, что далеко позади, удаляем.
		var bottom: float = child.bottom_y if child is Climbable else child.position.y
		if bottom < limit and child != player.anchor and child != player.last_safe_anchor:
			child.queue_free()


## Убирает шипы рядом с точкой возрождения.
func clear_hazards_near(target: Climbable, y: float, radius: float) -> void:
	var children: Array = get_children()
	for child in children:
		if child.is_in_group("hazards") \
				and absf(child.position.x - target.position.x) < 16.0 \
				and absf(child.position.y - y) < radius:
			child.queue_free()
