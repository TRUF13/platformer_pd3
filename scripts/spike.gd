extends Area2D
## Шип на одной из сторон шеста. Касание — смерть (группа "hazards").
## Сцена: scenes/spike.tscn

const POLE_X := 90.0
const OFFSET := 9.0   # шип прижат к краю шеста

var side := -1


## Вызывается спавнером до добавления на сцену.
func setup(new_side: int, y: float) -> void:
	side = new_side
	position = Vector2(POLE_X + OFFSET * side, y)
	# Спрайт смотрит влево; на правой стороне отражаем его.
	$Sprite2D.flip_h = side == 1
