extends Node2D
## Взрыв персонажа: вспышка (6 кадров) и разлетающиеся пиксели.
## Сцена: scenes/explosion.tscn

const FRAME_TIME := 0.06

var color := Color.WHITE   ## цвет пикселей — задаётся перед добавлением на сцену
var _time := 0.0

@onready var flash: Sprite2D = $Flash
@onready var particles: CPUParticles2D = $Particles


func _ready() -> void:
	particles.color = color
	particles.emitting = true


func _process(delta: float) -> void:
	_time += delta
	var frame := int(_time / FRAME_TIME)
	if frame < flash.hframes:
		flash.frame = frame
	else:
		flash.hide()
	if _time > 1.2:
		queue_free()
