class_name PixelNumber
extends Node2D
## Число пиксельным шрифтом (цифры 5x7 с обводкой из assets/ui/digits.png)
## с необязательной подсветкой вокруг. Используется для счёта, монет и комбо.

const DIGITS := preload("res://assets/ui/digits.png")
const MASK := preload("res://assets/ui/digits_mask.png")   # силуэт цифр для свечения
const CELL := Vector2(7, 9)    # размер одной цифры в атласе
const ADVANCE := 6.0           # шаг между цифрами (обводки соседних цифр перекрываются)
const NEAR := [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1),
	Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]

enum Align { LEFT, CENTER, RIGHT }

@export var value := 0:
	set(v):
		value = v
		queue_redraw()

@export var pixel_scale := 1:   ## во сколько раз увеличить цифры
	set(v):
		pixel_scale = v
		queue_redraw()

@export var align: Align = Align.LEFT:
	set(v):
		align = v
		queue_redraw()

@export var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()

@export var glow_color := Color(1, 1, 1, 0):   ## прозрачный — без свечения
	set(v):
		glow_color = v
		queue_redraw()


func get_width() -> float:
	return (str(value).length() * ADVANCE + 1.0) * pixel_scale


func _draw() -> void:
	var text := str(value)
	var origin := Vector2.ZERO
	if align == Align.CENTER:
		origin.x = -get_width() / 2.0
	elif align == Align.RIGHT:
		origin.x = -get_width()

	if glow_color.a > 0.0:
		# Внешнее мягкое свечение, затем плотный ореол вплотную к цифрам.
		var outer := glow_color
		outer.a *= 0.35
		for off in NEAR:
			_draw_digits(MASK, text, origin + off * 2.0 * pixel_scale, outer)
		for off in NEAR:
			_draw_digits(MASK, text, origin + off * pixel_scale, glow_color)
	_draw_digits(DIGITS, text, origin, color)


func _draw_digits(tex: Texture2D, text: String, origin: Vector2, tint: Color) -> void:
	for i in text.length():
		var digit := text.unicode_at(i) - 48   # код символа '0' = 48
		var src := Rect2(digit * CELL.x, 0.0, CELL.x, CELL.y)
		var dst := Rect2(origin + Vector2(i * ADVANCE * pixel_scale, 0.0), CELL * pixel_scale)
		draw_texture_rect_region(tex, dst, src, tint)
