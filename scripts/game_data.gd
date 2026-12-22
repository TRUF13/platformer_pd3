extends Node
## Глобальные данные игры: рекорд и накопленные монеты.
## Подключён как Autoload с именем GameData
## (Project → Project Settings → Globals → Autoload), поэтому доступен
## из любого скрипта: GameData.total_coins, GameData.add_coins(5) и т. д.

const SAVE_PATH := "user://save.cfg"

var best := 0
var total_coins := 0


func _ready() -> void:
	load_game()


func add_coins(amount: int) -> void:
	total_coins += amount
	save_game()


## Списывает монеты, если хватает. Возвращает true при успехе.
func spend_coins(amount: int) -> bool:
	if total_coins < amount:
		return false
	total_coins -= amount
	save_game()
	return true


## Запоминает результат. Возвращает true, если это новый рекорд.
func submit_score(score: int) -> bool:
	if score <= best:
		return false
	best = score
	save_game()
	return true


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best = cfg.get_value("progress", "best", 0)
		total_coins = cfg.get_value("progress", "coins", 0)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "coins", total_coins)
	cfg.save(SAVE_PATH)
