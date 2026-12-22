extends Area2D
## Шип на одной из сторон лианы. Касание — смерть (группа "hazards").
## Сцена: scenes/spike.tscn

const OFFSET := 9.0   # шип прижат к краю лианы

var side := -1


## Вызывается генератором уровня до добавления на сцену.
## vine_x — центр лианы, new_side: -1 слева, 1 справа.
func setup(vine_x: float, new_side: int, y: float) -> void:
	side = new_side
	position = Vector2(vine_x + OFFSET * side, y)
	# Спрайт смотрит влево; на правой стороне отражаем его.
	$Sprite2D.flip_h = side == 1
