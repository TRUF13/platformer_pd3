extends Node2D
## Главная сцена: состояния игры (меню → игра → проигрыш), камера,
## счёт, комбо и сохранение рекорда.
## Сцена: scenes/main.tscn

enum State { MENU, PLAYING, GAME_OVER }

const SAVE_PATH := "user://save.cfg"
const VIEW_SIZE := Vector2(180, 320)
const PLAYER_SCREEN_Y := 90.0    # на какой высоте экрана держим персонажа
const COMBO_MIN_SPEED := 40.0    # комбо растёт, только если игрок не тормозит
const BASE_SPEED := 150.0        # стартовая макс. скорость спуска
const MAX_EXTRA_SPEED := 110.0   # насколько она может вырасти с глубиной

@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var spawner = $Spawner
@onready var pole = $Pole
@onready var hud = $HUD

var state: State = State.MENU
var bonus := 0        # очки за комбо и монеты
var combo := 0
var coins := 0
var best := 0
var total_coins := 0  # копятся между забегами (пригодятся для магазина)
var shake := 0.0
var over_timer := 0.0
var _tap := false


func _ready() -> void:
	_ensure_input_actions()
	_load_progress()
	player.died.connect(_on_player_died)
	player.coin_collected.connect(_on_coin_collected)
	spawner.spike_dodged.connect(_on_spike_dodged)
	_go_to_menu()


func _unhandled_input(event: InputEvent) -> void:
	# Касание экрана или клик мышью тоже запускают игру из меню.
	if event is InputEventScreenTouch and event.pressed:
		_tap = true
	elif event is InputEventMouseButton and event.pressed:
		_tap = true


func _process(delta: float) -> void:
	match state:
		State.MENU:
			if _start_requested():
				_start_game()
		State.PLAYING:
			_update_playing()
		State.GAME_OVER:
			over_timer += delta
			# Небольшая пауза, чтобы не перезапустить игру случайно.
			if over_timer > 0.6 and _start_requested():
				_start_game()
	_tap = false
	_update_camera(delta)


func _start_requested() -> bool:
	return _tap \
		or Input.is_action_just_pressed("descend") \
		or Input.is_action_just_pressed("switch_side") \
		or Input.is_action_just_pressed("ui_accept")


func _go_to_menu() -> void:
	state = State.MENU
	player.reset()
	player.active = false
	spawner.reset()
	hud.show_menu(best)


func _start_game() -> void:
	bonus = 0
	combo = 0
	coins = 0
	player.reset()
	player.active = true
	spawner.reset()
	state = State.PLAYING
	hud.show_playing()
	hud.update_stats(0, 0, 0)


func _update_playing() -> void:
	# Чем глубже, тем выше максимальная скорость.
	player.max_speed = BASE_SPEED + minf(MAX_EXTRA_SPEED, player.position.y * 0.02)
	# Полная остановка сбрасывает комбо — это выбор «безопасно или на очки».
	if combo > 0 and player.speed <= 0.0:
		combo = 0
	hud.update_stats(get_score(), coins, combo)


func get_score() -> int:
	return int(player.position.y / 10.0) + bonus


func _update_camera(delta: float) -> void:
	# Камера держит персонажа в верхней части экрана.
	camera.position = Vector2(VIEW_SIZE.x / 2.0,
		player.position.y + VIEW_SIZE.y / 2.0 - PLAYER_SCREEN_Y)
	if shake > 0.0:
		shake = move_toward(shake, 0.0, delta * 10.0)
		camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		camera.offset = Vector2.ZERO
	pole.follow(camera.position.y - VIEW_SIZE.y / 2.0)


func _on_spike_dodged() -> void:
	if state != State.PLAYING:
		return
	if player.speed >= COMBO_MIN_SPEED:
		combo += 1
		bonus += combo


func _on_coin_collected() -> void:
	coins += 1
	bonus += 5


func _on_player_died() -> void:
	state = State.GAME_OVER
	over_timer = 0.0
	shake = 3.0
	var score := get_score()
	var is_record := score > best
	best = maxi(best, score)
	total_coins += coins
	_save_progress()
	hud.show_game_over(score, best, coins, is_record)


# --- Сохранение ---

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best = cfg.get_value("progress", "best", 0)
		total_coins = cfg.get_value("progress", "coins", 0)


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "coins", total_coins)
	cfg.save(SAVE_PATH)


## Запасной вариант: если в Project Settings → Input Map нет нужных
## действий (например, их случайно удалили), создаём их из кода.
func _ensure_input_actions() -> void:
	var actions := {
		"descend": [KEY_S, KEY_DOWN],
		"go_left": [KEY_A, KEY_LEFT],
		"go_right": [KEY_D, KEY_RIGHT],
		"switch_side": [KEY_SPACE],
	}
	for action in actions:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in actions[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
