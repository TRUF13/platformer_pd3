class_name Player
extends Area2D
## Персонаж на шесте: спуск с инерцией и смена сторон.
## Сцена: scenes/player.tscn

signal died
signal coin_collected

const POLE_X := 90.0        # x-координата центра шеста
const SIDE_OFFSET := 11.0   # насколько персонаж отстоит от центра шеста

@export var acceleration := 500.0   ## разгон при удержании «спуска», пикс/с²
@export var friction := 260.0       ## торможение после отпускания (инерция)
@export var max_speed := 150.0      ## растёт по ходу игры (меняет main.gd)
@export var switch_speed := 25.0    ## скорость анимации перехода на другую сторону

var side := -1        # -1 — слева от шеста, 1 — справа
var speed := 0.0      # текущая скорость спуска, пикс/с
var active := false   # false в меню — персонаж не управляется
var alive := true

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	if active and alive:
		_read_side_input()
		if Input.is_action_pressed("descend"):
			# Держим «спуск» — разгоняемся до max_speed.
			speed = move_toward(speed, max_speed, acceleration * delta)
		else:
			# Отпустили — не останавливаемся резко, а проскальзываем.
			speed = move_toward(speed, 0.0, friction * delta)
		position.y += speed * delta
	# Плавно перемещаемся к своей стороне шеста.
	position.x = lerpf(position.x, _side_x(), minf(1.0, switch_speed * delta))
	_update_sprite()


func _read_side_input() -> void:
	if Input.is_action_just_pressed("go_left"):
		side = -1
	elif Input.is_action_just_pressed("go_right"):
		side = 1
	elif Input.is_action_just_pressed("switch_side"):
		side = -side   # одна кнопка на телефоне: каждое нажатие меняет сторону


func _update_sprite() -> void:
	# Спрайт нарисован держащимся за шест справа от себя,
	# поэтому на правой стороне его нужно отразить.
	sprite.flip_h = side == 1
	if speed > 5.0:
		sprite.frame = (Time.get_ticks_msec() / 120) % 2
	else:
		sprite.frame = 0


func _side_x() -> float:
	return POLE_X + SIDE_OFFSET * side


func reset() -> void:
	side = -1
	speed = 0.0
	alive = true
	position = Vector2(_side_x(), 0.0)
	sprite.modulate = Color.WHITE


func die() -> void:
	if not alive:
		return
	alive = false
	speed = 0.0
	sprite.modulate = Color(1.0, 0.45, 0.45)
	died.emit()


func _on_area_entered(area) -> void:
	if not active or not alive:
		return
	if area.is_in_group("hazards"):
		die()
	elif area.is_in_group("coins"):
		area.collect()
		coin_collected.emit()
