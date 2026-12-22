extends CanvasLayer
## Интерфейс: счёт, монеты, комбо, пауза, меню и экран проигрыша.
## Сцена: scenes/hud.tscn. Работает и на паузе (Process Mode: Always),
## поэтому кнопки паузы нажимаются, когда игра остановлена.

signal pause_toggled
signal menu_pressed

@onready var score_number: PixelNumber = $Root/Score
@onready var coins_number: PixelNumber = $Root/Coins
@onready var pause_button: TextureButton = $Root/PauseButton
@onready var combo: ComboDisplay = $Root/Combo
@onready var menu_panel: Control = $Root/MenuPanel
@onready var menu_best: Label = $Root/MenuPanel/Best
@onready var pause_panel: Control = $Root/PausePanel
@onready var resume_button: Button = $Root/PausePanel/ResumeButton
@onready var pause_menu_button: Button = $Root/PausePanel/MenuButton
@onready var over_panel: Control = $Root/GameOverPanel
@onready var over_title: Label = $Root/GameOverPanel/Title
@onready var over_result: Label = $Root/GameOverPanel/Result


func _ready() -> void:
	pause_button.pressed.connect(func(): pause_toggled.emit())
	resume_button.pressed.connect(func(): pause_toggled.emit())
	pause_menu_button.pressed.connect(func(): menu_pressed.emit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause_toggled.emit()
		get_viewport().set_input_as_handled()


func show_menu(best: int) -> void:
	menu_best.text = "Рекорд: %d" % best
	menu_panel.show()
	over_panel.hide()
	pause_panel.hide()
	pause_button.hide()
	combo.set_combo(0)


func show_playing() -> void:
	menu_panel.hide()
	over_panel.hide()
	pause_panel.hide()
	pause_button.show()


func update_stats(score: int, coins: int, combo_value: int) -> void:
	score_number.value = score
	coins_number.value = coins
	combo.set_combo(combo_value)


func show_pause(paused: bool) -> void:
	pause_panel.visible = paused
	if paused:
		resume_button.grab_focus()


func show_game_over(score: int, best: int, coins: int, is_record: bool) -> void:
	over_title.text = "НОВЫЙ РЕКОРД!" if is_record else "ИГРА ОКОНЧЕНА"
	over_result.text = "Счёт: %d\nРекорд: %d\nМонеты: %d" % [score, best, coins]
	pause_button.hide()
	combo.set_combo(0)
	over_panel.show()
