class_name Player
extends Area2D
## Персонаж: цепляется за лианы и блоки, скользит вниз, меняет сторону и прыгает.
## Сцена: scenes/player.tscn
##
## Управление:
##   descend (удерживать)  — скользить вниз; отпустил — мгновенная остановка
##   go_left / go_right    — в сторону через лиану: сменить сторону;
##                           от лианы: прыжок (на краю лианы и на блоке — одно
##                           нажатие, на середине длинной лианы — двойное)
##   switch_side           — одна кнопка (телефон, пробел): нажатие меняет сторону,
##                           двойное нажатие — прыжок в сторону, где стоял

signal died
signal coin_collected
signal landed   ## зацепился после прыжка

enum State { CLING, AIR, DEAD }

const SIDE_OFFSET := 11.0          # насколько персонаж отстоит от центра лианы
const DOUBLE_PRESS_TIME := 0.28    # окно для двойного нажатия, с
const RESPAWN_SHIELD := 1.5        # неуязвимость после продолжения, с

@export var acceleration := 900.0    ## разгон при удержании «спуска», пикс/с²
@export var max_speed := 150.0       ## растёт с глубиной (меняет main.gd)
@export var jump_speed_x := 140.0    ## горизонтальная скорость прыжка
@export var jump_speed_y := -40.0    ## небольшой подскок вверх в начале прыжка
@export var fall_gravity := 700.0
@export var max_fall_speed := 420.0
@export var switch_speed := 25.0     ## скорость перехода на другую сторону

var state := State.CLING
var anchor: Climbable   # за что держимся сейчас
var last_safe_anchor: Climbable   # последняя надёжная опора — сюда возрождаемся
var side := -1          # -1 — слева от лианы, 1 — справа
var speed := 0.0        # скорость скольжения
var velocity := Vector2.ZERO   # скорость в полёте
var active := false     # false в меню — персонаж не управляется
var invulnerable := 0.0 # мигает и не боится шипов после продолжения

var _last_outward_press := -10.0
var _last_switch_press := -10.0
var _side_before_switch := -1
var _ignore: Climbable   # от чего только что оттолкнулись
var _ignore_time := 0.0
var _anim_time := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	if invulnerable > 0.0 and state != State.DEAD:
		invulnerable -= delta
		sprite.visible = invulnerable <= 0.0 or int(invulnerable * 15.0) % 2 == 0
	if active:
		match state:
			State.CLING:
				_process_cling(delta)
			State.AIR:
				_process_air(delta)
	_update_sprite()


# --- На лиане / блоке ---

func _process_cling(delta: float) -> void:
	if not is_instance_valid(anchor) or anchor.broken:
		_start_fall()   # блок рассыпался под нами
		return
	_read_input()
	if state != State.CLING:
		return   # только что прыгнули

	if not anchor.is_short and Input.is_action_pressed("descend"):
		speed = move_toward(speed, max_speed, acceleration * delta)
	else:
		speed = 0.0   # отпустили — мгновенная остановка
	position.y += speed * delta
	if position.y >= anchor.bottom_y:
		position.y = anchor.bottom_y   # край лианы: дальше только прыжком
		speed = 0.0
	position.y = maxf(position.y, anchor.top_y)
	position.x = lerpf(position.x, _cling_x(side), minf(1.0, switch_speed * delta))


func _read_input() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if Input.is_action_just_pressed("go_left"):
		_press_direction(-1, now)
	elif Input.is_action_just_pressed("go_right"):
		_press_direction(1, now)
	elif Input.is_action_just_pressed("switch_side"):
		_press_switch(now)


func _press_direction(dir: int, now: float) -> void:
	if dir != side:
		# Нажали в сторону лианы — переходим на другую сторону.
		side = dir
		_last_outward_press = -10.0
		return
	# Нажали «наружу», от лианы.
	if anchor.is_short or is_at_edge() or now - _last_outward_press <= DOUBLE_PRESS_TIME:
		_jump(dir)
	else:
		_last_outward_press = now   # ждём второе нажатие


func _press_switch(now: float) -> void:
	if now - _last_switch_press <= DOUBLE_PRESS_TIME:
		# Двойное нажатие: возвращаемся на исходную сторону и прыгаем от лианы.
		_last_switch_press = -10.0
		side = _side_before_switch
		_jump(side)
	else:
		_last_switch_press = now
		_side_before_switch = side
		side = -side


func _jump(dir: int) -> void:
	position.x = _cling_x(dir)
	_leave_anchor()
	state = State.AIR
	velocity = Vector2(jump_speed_x * dir, jump_speed_y)


func _start_fall() -> void:
	_leave_anchor()
	state = State.AIR
	velocity = Vector2.ZERO


func _leave_anchor() -> void:
	if is_instance_valid(anchor):
		anchor.on_released()
		_ignore = anchor
		_ignore_time = 0.15
	anchor = null


# --- В полёте ---

func _process_air(delta: float) -> void:
	velocity.y = minf(velocity.y + fall_gravity * delta, max_fall_speed)
	position += velocity * delta
	_ignore_time -= delta
	var areas: Array = get_overlapping_areas()
	for area in areas:
		if area is Climbable and not area.broken \
				and not (area == _ignore and _ignore_time > 0.0):
			_attach(area)
			return


func _attach(target) -> void:
	anchor = target
	state = State.CLING
	speed = 0.0
	side = 1 if position.x > target.position.x else -1
	position.y = clampf(position.y, target.top_y, target.bottom_y)
	_last_outward_press = -10.0
	_last_switch_press = -10.0
	if not target.crumbling:
		last_safe_anchor = target
	target.on_grabbed()
	landed.emit()


# --- Публичные функции для main.gd ---

func set_skin(texture: Texture2D) -> void:
	sprite.texture = texture


func place_on(target: Climbable, y: float) -> void:
	anchor = target
	last_safe_anchor = target
	invulnerable = 0.0
	side = -1
	state = State.CLING
	speed = 0.0
	velocity = Vector2.ZERO
	position = Vector2(_cling_x(side), clampf(y, target.top_y, target.bottom_y))
	sprite.show()


## Продолжение после смерти: возвращаемся на надёжную опору с неуязвимостью.
func respawn(target: Climbable, y: float) -> void:
	place_on(target, y)
	invulnerable = RESPAWN_SHIELD


func explode_at(pos: Vector2) -> void:
	position = pos
	die()


func die() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	speed = 0.0
	sprite.hide()
	died.emit()


func is_alive() -> bool:
	return state != State.DEAD


func is_at_edge() -> bool:
	return is_instance_valid(anchor) and position.y >= anchor.bottom_y - 1.0


## Стоит на месте (не скользит и не летит) — для сброса комбо.
func is_stationary() -> bool:
	return state == State.CLING and speed == 0.0


func anchor_x() -> float:
	return anchor.position.x if is_instance_valid(anchor) else position.x


func _cling_x(s: int) -> float:
	return anchor.position.x + SIDE_OFFSET * s


func _update_sprite() -> void:
	# Спрайт нарисован держащимся за лиану справа от себя.
	if state == State.AIR:
		sprite.frame = 2
		sprite.flip_h = velocity.x < 0.0
	else:
		sprite.flip_h = side == 1
		sprite.frame = int(_anim_time * 8.0) % 2 if speed > 5.0 else 0


func _on_area_entered(area) -> void:
	if not active or state == State.DEAD:
		return
	if area.is_in_group("hazards"):
		if invulnerable <= 0.0:
			die()
	elif area.is_in_group("coins"):
		area.collect()
		coin_collected.emit()
