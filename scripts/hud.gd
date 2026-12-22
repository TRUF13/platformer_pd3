extends CanvasLayer
## Интерфейс: счёт, монеты, комбо, лого и подсказка на старте, магазин скинов,
## настройка звука, пауза и экран проигрыша с продолжением за монеты.
## Сцена: scenes/hud.tscn. Работает и на паузе (Process Mode: Always),
## поэтому кнопки паузы нажимаются, когда игра остановлена.

signal pause_toggled
signal menu_pressed
signal restart_pressed
signal continue_pressed
signal skin_changed

const SKIN_ROW := preload("res://scenes/skin_row.tscn")

const HINT_PC := "S / вниз — скользить\nA, D к лиане — сменить сторону\nA, D от лианы — прыжок\nP — пауза"
const HINT_PHONE := "Держи левую — скользить\nСтрелка к лиане — сменить сторону\nСтрелка от лианы — прыжок"

@onready var top_bar: Control = $Root/TopBar
@onready var score_number: PixelNumber = $Root/TopBar/Score
@onready var coins_number: PixelNumber = $Root/TopBar/Coins
@onready var pause_button: TextureButton = $Root/TopBar/PauseButton
@onready var combo: ComboDisplay = $Root/Combo
@onready var logo: TextureRect = $Root/Logo
@onready var hint: Control = $Root/Hint
@onready var hint_label: Label = $Root/Hint/Label
@onready var menu_bar: Control = $Root/MenuBar
@onready var best_label: Label = $Root/MenuBar/Best
@onready var bank_label: Label = $Root/MenuBar/Bank
@onready var skins_button: Button = $Root/MenuBar/SkinsButton
@onready var menu_sound_button: Button = $Root/MenuBar/SoundButton
@onready var pause_sound_button: Button = $Root/PausePanel/SoundButton
@onready var skin_panel: Control = $Root/SkinPanel
@onready var skin_bank: Label = $Root/SkinPanel/Bank
@onready var skin_list: VBoxContainer = $Root/SkinPanel/List
@onready var skin_close: Button = $Root/SkinPanel/CloseButton
@onready var pause_panel: Control = $Root/PausePanel
@onready var resume_button: Button = $Root/PausePanel/ResumeButton
@onready var pause_menu_button: Button = $Root/PausePanel/MenuButton
@onready var over_panel: Control = $Root/GameOverPanel
@onready var over_title: Label = $Root/GameOverPanel/Title
@onready var over_result: Label = $Root/GameOverPanel/Result
@onready var continue_button: Button = $Root/GameOverPanel/ContinueButton
@onready var restart_button: Button = $Root/GameOverPanel/RestartButton
@onready var over_menu_button: Button = $Root/GameOverPanel/MenuButton

var _logo_pos := Vector2.ZERO
var _intro_tween: Tween
var _skins_closed_at := -1000   # мс; чтобы нажатие «Назад» не запустило игру


func _ready() -> void:
	_logo_pos = logo.position
	pause_button.pressed.connect(func(): pause_toggled.emit())
	resume_button.pressed.connect(func(): pause_toggled.emit())
	pause_menu_button.pressed.connect(func(): menu_pressed.emit())
	continue_button.pressed.connect(func(): continue_pressed.emit())
	restart_button.pressed.connect(func(): restart_pressed.emit())
	over_menu_button.pressed.connect(func(): menu_pressed.emit())
	skins_button.pressed.connect(_open_skins)
	skin_close.pressed.connect(_close_skins)
	menu_sound_button.pressed.connect(_toggle_sound)
	pause_sound_button.pressed.connect(_toggle_sound)
	# Щелчок на любую кнопку интерфейса.
	for button in [pause_button, resume_button, pause_menu_button, continue_button,
			restart_button, over_menu_button, skins_button, skin_close]:
		button.pressed.connect(Sfx.play.bind("Click"))
	_update_sound_buttons()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_toggled.emit()
		get_viewport().set_input_as_handled()


## Стартовый экран: лого, подсказка, рекорд и копилка монет.
func show_menu(best: int, bank: int) -> void:
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	_hide_panels()
	skin_panel.hide()
	top_bar.hide()
	logo.position = _logo_pos
	logo.modulate.a = 1.0
	logo.show()
	hint.modulate.a = 1.0
	hint.show()
	hint_label.text = HINT_PHONE if DisplayServer.is_touchscreen_available() else HINT_PC
	menu_bar.show()
	best_label.text = "Рекорд: %d" % best
	bank_label.text = "Монеты: %d" % bank
	combo.clear()


## Первое нажатие: лого улетает вверх, подсказка тает.
func hide_intro() -> void:
	menu_bar.hide()
	top_bar.show()
	_intro_tween = create_tween().set_parallel(true)
	_intro_tween.tween_property(logo, "position:y", _logo_pos.y - 30.0, 0.35)
	_intro_tween.tween_property(logo, "modulate:a", 0.0, 0.35)
	_intro_tween.tween_property(hint, "modulate:a", 0.0, 0.3)
	_intro_tween.chain().tween_callback(_finish_intro)


func _finish_intro() -> void:
	logo.hide()
	hint.hide()


func show_playing() -> void:
	_hide_panels()
	logo.hide()
	hint.hide()
	menu_bar.hide()
	top_bar.show()


## combo_warning — от 0 до 1: как скоро сгорит комбо (число тускнеет и мигает).
func update_stats(score: int, coins: int, combo_value: int, combo_warning: float = 0.0) -> void:
	score_number.value = score
	coins_number.value = coins
	combo.set_combo(combo_value, combo_warning)


func show_pause(paused: bool) -> void:
	pause_panel.visible = paused
	if paused:
		resume_button.grab_focus()


func show_game_over(score: int, best: int, run_coins: int, bank: int,
		continue_cost: int, is_record: bool) -> void:
	over_title.text = "НОВЫЙ РЕКОРД!" if is_record else "ТЫ РАЗБИЛСЯ"
	over_result.text = "Счёт: %d\nРекорд: %d\nМонеты за забег: %d\nВсего монет: %d" \
		% [score, best, run_coins, bank]
	continue_button.text = "ПРОДОЛЖИТЬ — %d монет" % continue_cost
	continue_button.disabled = bank < continue_cost
	top_bar.hide()
	combo.clear()
	over_panel.show()
	restart_button.grab_focus()


# --- Магазин скинов ---

## true, пока открыт магазин (и чуть после закрытия) — игра не стартует.
func is_blocking() -> bool:
	return skin_panel.visible or Time.get_ticks_msec() - _skins_closed_at < 250


## Нажатие пришлось на кнопку меню — это не старт игры.
func is_point_on_ui(point: Vector2) -> bool:
	return menu_bar.visible and (skins_button.get_global_rect().has_point(point)
		or menu_sound_button.get_global_rect().has_point(point))


func _open_skins() -> void:
	skin_panel.show()
	_rebuild_skins()
	skin_close.grab_focus()


func _close_skins() -> void:
	skin_panel.hide()
	skin_close.release_focus()
	_skins_closed_at = Time.get_ticks_msec()
	bank_label.text = "Монеты: %d" % GameData.total_coins


func _rebuild_skins() -> void:
	for child in skin_list.get_children():
		skin_list.remove_child(child)
		child.queue_free()
	skin_bank.text = "Монеты: %d" % GameData.total_coins
	for skin in GameData.SKINS:
		var row = SKIN_ROW.instantiate()
		skin_list.add_child(row)
		row.setup(skin, GameData.is_owned(skin.id), GameData.selected == skin.id, GameData.total_coins)
		row.action_pressed.connect(_on_skin_action)


## Купленный скин — надеть, некупленный — купить и надеть.
func _on_skin_action(skin_id: String) -> void:
	var was_owned := GameData.is_owned(skin_id)
	if was_owned or GameData.buy(skin_id):
		GameData.select(skin_id)
		skin_changed.emit()
		Sfx.play("Click" if was_owned else "Coin")   # покупка звенит монетой
	_rebuild_skins()


# --- Звук ---

func _toggle_sound() -> void:
	Sfx.set_enabled(not GameData.sound_on)
	_update_sound_buttons()
	Sfx.play("Click")   # слышно только при включении — так и задумано


func _update_sound_buttons() -> void:
	var text := "ЗВУК: ВКЛ" if GameData.sound_on else "ЗВУК: ВЫКЛ"
	menu_sound_button.text = text
	pause_sound_button.text = text


func _hide_panels() -> void:
	pause_panel.hide()
	over_panel.hide()
