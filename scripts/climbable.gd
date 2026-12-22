class_name Climbable
extends Area2D
## То, за что цепляется персонаж: длинная лиана или короткий блок.
## Одна логика — разные сцены: scenes/vine.tscn, scenes/block.tscn

const WIDTH := 10.0

@export var is_short := false   ## короткий блок: по нему не скользят, прыжок одним нажатием

var length := 32.0
var broken := false

var top_y: float:
	get:
		return position.y

var bottom_y: float:
	get:
		return position.y + length

@onready var sprite: Sprite2D = $Sprite2D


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


## Персонаж зацепился.
func on_grabbed() -> void:
	pass


## Персонаж отпрыгнул.
func on_released() -> void:
	pass
