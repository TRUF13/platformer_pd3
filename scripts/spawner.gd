extends Node2D
## Генерирует шипы и монеты ниже персонажа и удаляет то, что осталось позади.
## Узел Spawner в scenes/main.tscn. Параметры настраиваются в инспекторе.

signal spike_dodged   # игрок пролетел мимо шипа

@export var spike_scene: PackedScene
@export var coin_scene: PackedScene
@export var player_path: NodePath
@export var first_row_y := 200.0   ## где появляется первый шип
@export var spawn_ahead := 400.0   ## на сколько пикселей вперёд генерировать
@export var min_gap := 70.0        ## минимальное расстояние между шипами
@export var coin_chance := 0.55    ## шанс монеты на безопасной стороне

var player: Player
var next_row_y := 0.0


func _ready() -> void:
	player = get_node(player_path)


func reset() -> void:
	var children: Array = get_children()
	for child in children:
		child.queue_free()
	next_row_y = first_row_y


func _process(_delta: float) -> void:
	while next_row_y < player.position.y + spawn_ahead:
		_spawn_row()

	var children: Array = get_children()
	for child in children:
		if child.is_queued_for_deletion():
			continue
		# Шип остался выше игрока, а игрок жив — значит, увернулся.
		if child.is_in_group("hazards") and not child.get_meta("passed", false) \
				and player.alive and player.position.y > child.position.y + 10.0:
			child.set_meta("passed", true)
			spike_dodged.emit()
		# Всё, что далеко позади, удаляем.
		if child.position.y < player.position.y - 150.0:
			child.queue_free()


func _spawn_row() -> void:
	var side: int = [-1, 1].pick_random()
	var spike = spike_scene.instantiate()
	spike.setup(side, next_row_y)
	add_child(spike)

	# Монета на противоположной стороне — награда за смену стороны.
	if randf() < coin_chance:
		var coin = coin_scene.instantiate()
		coin.setup(-side, next_row_y)
		add_child(coin)

	# Чем быстрее игрок, тем больше расстояние: время на реакцию не уменьшается.
	var gap := maxf(min_gap, player.max_speed * 0.45) + randf_range(0.0, 40.0)
	next_row_y += gap
