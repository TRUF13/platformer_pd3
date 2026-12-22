extends CanvasLayer
## Интерфейс: счёт, монеты, комбо, лого и подсказка на старте, пауза
## и экран проигрыша с продолжением за монеты.
## Сцена: scenes/hud.tscn. Работает и на паузе (Process Mode: Always),
## поэтому кнопки паузы нажимаются, когда игра остановлена.

signal pause_toggled
signal menu_pressed
signal restart_pressed
signal continue_pressed

const HINT_PC := "S / вниз — скользить\nA, D — сменить сторону\nот лианы 2 раза — прыжок\nна краю лианы — 1 раз\nP — пауза"
const HINT_PHONE := "Держи левую — скользить\nПравая — сменить сторону\nПравая 2 раза — прыжок"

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


func _ready() -> void:
	_logo_pos = logo.position
	pause_button.pressed.connect(func(): pause_toggled.emit())
	resume_button.pressed.connect(func(): pause_toggled.emit())
	pause_menu_button.pressed.connect(func(): menu_pressed.emit())
	continue_button.pressed.connect(func(): continue_pressed.emit())
	restart_button.pressed.connect(func(): restart_pressed.emit())
	over_menu_button.pressed.connect(func(): menu_pressed.emit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_toggled.emit()
		get_viewport().set_input_as_handled()


## Стартовый экран: лого, подсказка, рекорд и копилка монет.
func show_menu(best: int, bank: int) -> void:
	if _intro_tween and _intro_tween.is_valid():
		_intro_tween.kill()
	_hide_panels()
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
	combo.set_combo(0)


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


func update_stats(score: int, coins: int, combo_value: int) -> void:
	score_number.value = score
	coins_number.value = coins
	combo.set_combo(combo_value)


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
	combo.set_combo(0)
	over_panel.show()
	restart_button.grab_focus()


func _hide_panels() -> void:
	pause_panel.hide()
	over_panel.hide()
