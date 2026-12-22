extends CanvasLayer
## Интерфейс: счёт, монеты, комбо, экран меню и экран проигрыша.
## Сцена: scenes/hud.tscn

@onready var score_label: Label = $Score
@onready var coins_label: Label = $Coins
@onready var combo_label: Label = $Combo
@onready var menu_panel: Control = $MenuPanel
@onready var menu_best: Label = $MenuPanel/Best
@onready var over_panel: Control = $GameOverPanel
@onready var over_title: Label = $GameOverPanel/Title
@onready var over_result: Label = $GameOverPanel/Result


func show_menu(best: int) -> void:
	menu_best.text = "Рекорд: %d" % best
	menu_panel.show()
	over_panel.hide()
	combo_label.hide()


func show_playing() -> void:
	menu_panel.hide()
	over_panel.hide()


func update_stats(score: int, coins: int, combo: int) -> void:
	score_label.text = str(score)
	coins_label.text = str(coins)
	combo_label.visible = combo >= 2
	combo_label.text = "КОМБО x%d" % combo


func show_game_over(score: int, best: int, coins: int, is_record: bool) -> void:
	over_title.text = "НОВЫЙ РЕКОРД!" if is_record else "ИГРА ОКОНЧЕНА"
	over_result.text = "Счёт: %d\nРекорд: %d\nМонеты: %d" % [score, best, coins]
	combo_label.hide()
	over_panel.show()
