extends Node2D
## Главная сцена: состояния игры (меню → игра → пауза / проигрыш),
## камера, счёт и комбо. Рекорд и монеты хранит GameData (Autoload).
## Сцена: scenes/main.tscn

enum State { MENU, PLAYING, PAUSED, GAME_OVER }

const VIEW_SIZE := Vector2(180, 320)
const PLAYER_SCREEN_Y := 90.0     # на какой высоте экрана держим персонажа
const CAMERA_DEAD_ZONE := 20.0    # насколько персонаж может отойти от центра по X
const CAMERA_FOLLOW_X := 7.0      # скорость подгонки камеры по X (плавно, но быстро)
const CAMERA_FOLLOW_Y := 12.0
const AIR_CAMERA_SPEED := 140.0   # в полёте камера медленнее падения — промах уходит за экран
const COMBO_TIERS := [50, 100, 250]   # на этих значениях комбо звучит фанфара
const BASE_SPEED := 150.0
const MAX_EXTRA_SPEED := 110.0
const CONTINUE_COST := 100        # цена продолжения после смерти
const EXPLOSION := preload("res://scenes/explosion.tscn")

## Сколько секунд можно стоять на месте, прежде чем комбо сгорит.
## Ближе к концу этого времени число тускнеет и мигает.
@export var combo_grace := 1.6

@onready var player: Player = $Player
@onready var level = $Level
@onready var camera: Camera2D = $Camera2D
@onready var effects: Node2D = $Effects
@onready var hud = $HUD

var state := State.MENU
var bonus := 0           # очки за комбо и монеты
var combo := 0
var coins := 0           # монеты за забег (показываются в HUD)
var coins_unbanked := 0  # ещё не добавлены в копилку GameData
var max_depth := 0.0
var stop_timer := 0.0
var shake := 0.0
var _recentering := false
var _tap := false


func _ready() -> void:
	_ensure_input_actions()
	player.died.connect(_on_player_died)
	player.coin_collected.connect(_on_coin_collected)
	player.landed.connect(_on_player_landed)
	level.spike_dodged.connect(_on_spike_dodged)
	hud.pause_toggled.connect(_on_pause_toggled)
	hud.menu_pressed.connect(_go_to_menu)
	hud.restart_pressed.connect(_restart)
	hud.continue_pressed.connect(_on_continue)
	hud.skin_changed.connect(_apply_skin)
	_apply_skin()
	_go_to_menu()


func _unhandled_input(event) -> void:
	# Касание экрана или клик мышью тоже запускают игру из меню
	# (кроме нажатия на кнопку «Скины»).
	if (event is InputEventScreenTouch or event is InputEventMouseButton) \
			and hud.is_point_on_ui(event.position):
		return
	if event is InputEventScreenTouch and event.pressed:
		_tap = true
	elif event is InputEventMouseButton and event.pressed:
		_tap = true


func _process(delta: float) -> void:
	match state:
		State.MENU:
			if _start_requested():
				_begin_run()
		State.PLAYING:
			_update_playing(delta)
	_tap = false


func _physics_process(delta: float) -> void:
	_update_camera(delta)
	if state == State.PLAYING:
		_check_out_of_screen()


func _start_requested() -> bool:
	if hud.is_blocking():
		return false   # открыт магазин скинов
	return _tap \
		or Input.is_action_just_pressed("descend") \
		or Input.is_action_just_pressed("go_left") \
		or Input.is_action_just_pressed("go_right") \
		or Input.is_action_just_pressed("switch_side") \
		or Input.is_action_just_pressed("ui_accept")


# --- Состояния ---

func _go_to_menu() -> void:
	get_tree().paused = false
	state = State.MENU
	_reset_run()
	player.active = false
	hud.show_menu(GameData.best, GameData.total_coins)


## Первое нажатие в меню: лого и подсказка исчезают, игра начинается.
func _begin_run() -> void:
	player.active = true
	state = State.PLAYING
	hud.hide_intro()


func _restart() -> void:
	_reset_run()
	player.active = true
	state = State.PLAYING
	hud.show_playing()


func _reset_run() -> void:
	bonus = 0
	combo = 0
	coins = 0
	coins_unbanked = 0
	max_depth = 0.0
	stop_timer = 0.0
	level.reset()
	player.place_on(level.first_vine, level.first_vine.top_y + 30.0)
	_snap_camera()
	hud.update_stats(0, 0, 0)


## Продолжить с того же места за монеты: счёт сохраняется, комбо — нет.
func _on_continue() -> void:
	if state != State.GAME_OVER or not GameData.spend_coins(CONTINUE_COST):
		return
	var target = player.last_safe_anchor
	if not is_instance_valid(target):
		_restart()
		return
	var y := clampf(player.position.y, target.top_y, target.bottom_y)
	level.clear_hazards_near(target, y, 48.0)
	player.respawn(target, y)
	combo = 0
	stop_timer = 0.0
	state = State.PLAYING
	hud.show_playing()
	hud.update_stats(get_score(), coins, combo)


## Пауза: дерево сцены останавливается, работает только HUD (Process Mode: Always).
func _on_pause_toggled() -> void:
	if state == State.PLAYING:
		_set_paused(true)
	elif state == State.PAUSED:
		_set_paused(false)


func _set_paused(paused: bool) -> void:
	state = State.PAUSED if paused else State.PLAYING
	get_tree().paused = paused
	hud.show_pause(paused)


func _update_playing(delta: float) -> void:
	max_depth = maxf(max_depth, player.position.y)
	# Чем глубже, тем выше максимальная скорость.
	player.max_speed = BASE_SPEED + minf(MAX_EXTRA_SPEED, max_depth * 0.02)
	# Комбо живёт, пока игрок не стоит на месте дольше combo_grace.
	if player.is_stationary():
		stop_timer += delta
	else:
		stop_timer = 0.0
	if combo > 0 and stop_timer >= combo_grace:
		combo = 0
	var warning := clampf(stop_timer / combo_grace, 0.0, 1.0) if combo >= 2 else 0.0
	hud.update_stats(get_score(), coins, combo, warning)


func get_score() -> int:
	return int(max_depth / 10.0) + bonus


func _apply_skin() -> void:
	player.set_skin(GameData.get_selected_skin().texture)


# --- Камера ---

func _update_camera(delta: float) -> void:
	var target_y := player.position.y + VIEW_SIZE.y / 2.0 - PLAYER_SCREEN_Y
	if player.state == Player.State.AIR:
		# В полёте камера не догоняет по X, а по Y отстаёт:
		# прыжок в пустоту заканчивается у края экрана.
		camera.position.y = move_toward(camera.position.y, target_y, AIR_CAMERA_SPEED * delta)
	elif player.state == Player.State.CLING:
		camera.position.y = lerpf(camera.position.y, target_y, minf(1.0, CAMERA_FOLLOW_Y * delta))
		# По X — как в Wall Kickers: если персонаж ушёл от центра, плавно догоняем.
		var dx := player.anchor_x() - camera.position.x
		if absf(dx) > CAMERA_DEAD_ZONE:
			_recentering = true
		if _recentering:
			camera.position.x = lerpf(camera.position.x, player.anchor_x(), minf(1.0, CAMERA_FOLLOW_X * delta))
			if absf(dx) < 1.0:
				_recentering = false

	if shake > 0.0:
		shake = move_toward(shake, 0.0, delta * 10.0)
		camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		camera.offset = Vector2.ZERO


func _snap_camera() -> void:
	camera.position = Vector2(player.anchor_x(),
		player.position.y + VIEW_SIZE.y / 2.0 - PLAYER_SCREEN_Y)
	_recentering = false


## Прыгнул в пустоту — разбивается о край экрана.
func _check_out_of_screen() -> void:
	if player.state != Player.State.AIR:
		return
	var half := VIEW_SIZE / 2.0
	var left := camera.position.x - half.x + 3.0
	var right := camera.position.x + half.x - 3.0
	var bottom := camera.position.y + half.y - 4.0
	if player.position.x < left:
		player.explode_at(Vector2(left, player.position.y))
	elif player.position.x > right:
		player.explode_at(Vector2(right, player.position.y))
	elif player.position.y > bottom:
		player.explode_at(Vector2(player.position.x, bottom))


# --- События ---

func _on_spike_dodged() -> void:
	if state == State.PLAYING and not player.is_stationary():
		_add_combo()


func _on_player_landed() -> void:
	if state == State.PLAYING:
		_add_combo()


func _add_combo() -> void:
	combo += 1
	bonus += combo
	if combo in COMBO_TIERS:
		Sfx.play("Combo")


func _on_coin_collected() -> void:
	Sfx.play("Coin")
	coins += 1
	coins_unbanked += 1
	bonus += 5


func _on_player_died() -> void:
	state = State.GAME_OVER
	shake = 4.0
	Sfx.play("Explosion")
	var boom = EXPLOSION.instantiate()
	boom.position = player.position
	boom.color = GameData.get_selected_skin().color   # пиксели цвета скина
	effects.add_child(boom)

	combo = 0
	GameData.add_coins(coins_unbanked)
	coins_unbanked = 0
	var score := get_score()
	var is_record := GameData.submit_score(score)
	hud.update_stats(score, coins, 0)
	# Даём досмотреть взрыв, потом показываем результат.
	await get_tree().create_timer(0.7).timeout
	if state == State.GAME_OVER:
		hud.show_game_over(score, GameData.best, coins, GameData.total_coins,
			CONTINUE_COST, is_record)


## Запасной вариант: если в Project Settings → Input Map нет нужных
## действий (например, их случайно удалили), создаём их из кода.
func _ensure_input_actions() -> void:
	var actions := {
		"descend": [KEY_S, KEY_DOWN],
		"go_left": [KEY_A, KEY_LEFT],
		"go_right": [KEY_D, KEY_RIGHT],
		"switch_side": [KEY_SPACE],
		"pause": [KEY_P, KEY_ESCAPE],
	}
	for action in actions:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in actions[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
