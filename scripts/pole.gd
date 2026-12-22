extends Sprite2D
## Бесконечный шест: один повторяющийся тайл, который едет за камерой.
## Узел Pole в scenes/main.tscn (Region + Texture Repeat).

const TILE_H := 16


func follow(view_top: float) -> void:
	# Сдвигаем шест кратно высоте тайла — рисунок не «прыгает».
	position.y = floorf(view_top / TILE_H) * TILE_H - TILE_H
