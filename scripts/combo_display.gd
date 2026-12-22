class_name ComboDisplay
extends Node2D
## Комбо: большое пиксельное число над персонажем.
## 50+ — загорается зелёным, 100+ — красным, 250+ — золотым, и появляется огонь.
## Перед сгоранием число тускнеет и мигает, а сгорая — плавно уходит вверх.
## Узел Combo в scenes/hud.tscn (дочерние: Fire — частицы, Number — PixelNumber).

const TIER_GREEN := 50
const TIER_RED := 100
const TIER_GOLD := 250
const BURN_OUT_TIME := 0.5   # сколько длится угасание сгоревшего комбо, с

var combo := 0
var _shown := 0         # число на экране (при угасании остаётся прежнее)
var _warning := 0.0     # 0..1 — насколько близко сгорание
var _burn_out := 0.0    # > 0 — идёт угасание
var _pop := 0.0         # «подпрыгивание» числа при росте комбо
var _time := 0.0
var _base_y := 0.0

@onready var number: PixelNumber = $Number
@onready var fire: CPUParticles2D = $Fire


func _ready() -> void:
	_base_y = position.y


## warning — от 0 до 1: как скоро комбо сгорит, если игрок так и будет стоять.
func set_combo(value: int, warning: float = 0.0) -> void:
	if value > combo:
		_pop = 1.0
		_burn_out = 0.0
	elif value < 2 and combo >= 2:
		_burn_out = BURN_OUT_TIME   # комбо сгорело — плавно гасим
	combo = value
	if value >= 2:
		_shown = value
	_warning = warning
	number.value = _shown


## Мгновенно убрать (меню, экран проигрыша).
func clear() -> void:
	combo = 0
	_burn_out = 0.0
	visible = false


func _process(delta: float) -> void:
	_time += delta
	_pop = move_toward(_pop, 0.0, delta * 6.0)
	_burn_out = move_toward(_burn_out, 0.0, delta)
	var alive := combo >= 2
	visible = alive or _burn_out > 0.0

	var alpha := 1.0
	var lift := 0.0
	if not alive:
		var k := _burn_out / BURN_OUT_TIME   # 1 → 0
		alpha = k
		lift = -10.0 * (1.0 - k)
	elif _warning > 0.4:
		alpha = 1.0 - 0.5 * _warning           # тускнеет
		if _warning > 0.7 and int(_time * 10.0) % 2 == 0:
			alpha *= 0.5                       # и мигает перед самым сгоранием
	modulate.a = alpha
	position.y = _base_y + lift
	scale = Vector2.ONE * (1.0 + 0.3 * _pop)

	var glow := _tier_color()
	if glow.a > 0.0:
		glow.a = 0.6 + 0.3 * sin(_time * 8.0)   # пульсация свечения
	number.glow_color = glow
	number.color = Color(1.0, 0.96, 0.75) if _shown >= TIER_GOLD else Color.WHITE

	var burning := alive and _shown >= TIER_GOLD
	fire.emitting = burning
	if burning:
		fire.emission_rect_extents = Vector2(number.get_width() / 2.0, 2.0)


func _tier_color() -> Color:
	if _shown >= TIER_GOLD:
		return Color(1.0, 0.78, 0.2)
	if _shown >= TIER_RED:
		return Color(1.0, 0.25, 0.25)
	if _shown >= TIER_GREEN:
		return Color(0.3, 1.0, 0.4)
	return Color(1, 1, 1, 0)
