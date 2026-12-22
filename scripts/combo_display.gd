class_name ComboDisplay
extends Node2D
## Комбо: большое пиксельное число над персонажем.
## 50+ — загорается зелёным, 100+ — красным, 250+ — золотым, и появляется огонь.
## Узел Combo в scenes/hud.tscn (дочерние: Fire — частицы, Number — PixelNumber).

const TIER_GREEN := 50
const TIER_RED := 100
const TIER_GOLD := 250

var combo := 0
var _pop := 0.0    # «подпрыгивание» числа при росте комбо
var _time := 0.0

@onready var number: PixelNumber = $Number
@onready var fire: CPUParticles2D = $Fire


func set_combo(value: int) -> void:
	if value > combo:
		_pop = 1.0
	combo = value
	number.value = value
	visible = value >= 2


func _process(delta: float) -> void:
	_time += delta
	_pop = move_toward(_pop, 0.0, delta * 6.0)
	scale = Vector2.ONE * (1.0 + 0.3 * _pop)

	var glow := _tier_color()
	if glow.a > 0.0:
		glow.a = 0.6 + 0.3 * sin(_time * 8.0)   # пульсация свечения
	number.glow_color = glow
	number.color = Color(1.0, 0.96, 0.75) if combo >= TIER_GOLD else Color.WHITE

	var burning := visible and combo >= TIER_GOLD
	fire.emitting = burning
	if burning:
		fire.emission_rect_extents = Vector2(number.get_width() / 2.0, 2.0)


func _tier_color() -> Color:
	if combo >= TIER_GOLD:
		return Color(1.0, 0.78, 0.2)
	if combo >= TIER_RED:
		return Color(1.0, 0.25, 0.25)
	if combo >= TIER_GREEN:
		return Color(0.3, 1.0, 0.4)
	return Color(1, 1, 1, 0)
