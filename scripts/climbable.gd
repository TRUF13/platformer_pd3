class_name Climbable
extends Area2D
## То, за что цепляется персонаж: длинная лиана, короткий блок
## или рассыпающийся блок. Одна логика — три сцены:
## scenes/vine.tscn, scenes/block.tscn, scenes/crumbling_block.tscn
## (тип задаётся флагами is_short и crumbling в инспекторе)

signal broke   ## рассыпающийся блок разрушился

const WIDTH := 10.0

@export var is_short := false      ## короткий блок: по нему не скользят, прыжок одним нажатием
@export var crumbling := false     ## рассыпается после захвата
@export var crumble_time := 1.6    ## сколько секунд держится рассыпающийся блок

var length := 32.0
var broken := false
var _crumble_left := -1.0
var _base_offset := Vector2.ZERO

var top_y: float:
	get:
		return position.y

var bottom_y: float:
	get:
		return position.y + length

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	_base_offset = sprite.offset


## Вызывается генератором уровня до добавления на сцену.
## Позиция узла — верхняя точка, длина растягивается вниз.
func setup(x: float, top: float, new_length: float) -> void:
	position = Vector2(x, top)
	length = new_length
	$Sprite2D.region_rect = Rect2(0, 0, WIDTH, length)
	var body: CollisionShape2D = $CollisionShape2D
	(body.shape as RectangleShape2D).size = Vector2(WIDTH, length)
	body.position = Vector2(0, length / 2.0)
	if has_node("End"):
		$End.position = Vector2(0, length + 3.0)
	if has_node("Debris"):
		$Debris.position = Vector2(0, length / 2.0)
		$Debris.emission_rect_extents = Vector2(WIDTH / 2.0, length / 2.0)


## Персонаж зацепился.
func on_grabbed() -> void:
	if crumbling and _crumble_left < 0.0 and not broken:
		_crumble_left = crumble_time


## Персонаж отпрыгнул: рассыпающийся блок сразу разваливается.
func on_released() -> void:
	if crumbling:
		break_apart()


func _process(delta: float) -> void:
	if _crumble_left < 0.0 or broken:
		return
	_crumble_left -= delta
	# Чем меньше осталось времени, тем сильнее дрожит и краснеет блок.
	var k := 1.0 - _crumble_left / crumble_time
	sprite.offset = _base_offset + Vector2(randf_range(-1.0, 1.0) * k * 1.5, 0.0)
	sprite.modulate = Color(1.0, 1.0 - k * 0.5, 1.0 - k * 0.6)
	if _crumble_left <= 0.0:
		break_apart()


func break_apart() -> void:
	if broken:
		return
	broken = true
	Sfx.play("Crumble")
	set_deferred("monitorable", false)
	sprite.hide()
	if has_node("Debris"):
		$Debris.emitting = true
	broke.emit()
	await get_tree().create_timer(1.0).timeout
	queue_free()
