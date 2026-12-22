extends Node
## Звуки игры. Подключён как Autoload-сцена (scenes/sfx.tscn) с именем Sfx.
## Каждый звук — отдельный узел AudioStreamPlayer в сцене; громкость
## и число одновременных копий настраиваются у узла в инспекторе.
## Пример: Sfx.play("Jump").
## Звук выключается целиком: глушится шина Master (настройка GameData.sound_on).


func _ready() -> void:
	apply_setting()


func play(sound: String) -> void:
	var player := get_node_or_null(sound) as AudioStreamPlayer
	if player == null:
		push_warning("Нет звука: " + sound)
		return
	player.pitch_scale = randf_range(0.95, 1.05)   # чтобы повторы не звучали одинаково
	player.play()


func set_enabled(on: bool) -> void:
	GameData.set_sound(on)
	apply_setting()


func apply_setting() -> void:
	AudioServer.set_bus_mute(0, not GameData.sound_on)
