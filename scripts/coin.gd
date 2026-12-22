extends Area2D
## Монета: крутится и исчезает при сборе (группа "coins").
## Сцена: scenes/coin.tscn

const POLE_X := 90.0
const OFFSET := 11.0   # на той же линии, где висит персонаж

@onready var sprite: Sprite2D = $Sprite2D


func setup(side: int, y: float) -> void:
	position = Vector2(POLE_X + OFFSET * side, y)


func _process(_delta: float) -> void:
	sprite.frame = (Time.get_ticks_msec() / 110) % 4   # 4 кадра вращения


func collect() -> void:
	# Отключаем столкновения отложенно: нельзя менять их внутри сигнала физики.
	set_deferred("monitorable", false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.15)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(queue_free)
