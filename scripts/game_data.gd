extends Node
## Глобальные данные игры: рекорд, накопленные монеты, скины и настройки.
## Подключён как Autoload с именем GameData
## (Project → Project Settings → Globals → Autoload), поэтому доступен
## из любого скрипта: GameData.total_coins, GameData.add_coins(5) и т. д.

const SAVE_PATH := "user://save.cfg"

## Все скины игры в порядке показа в магазине (файлы в папке skins/).
const SKINS := [
	preload("res://skins/frog.tres"),
	preload("res://skins/ninja.tres"),
	preload("res://skins/shaolin.tres"),
	preload("res://skins/lizard.tres"),
]

var best := 0
var total_coins := 0
var owned: Array = ["frog"]   # купленные скины
var selected := "frog"         # надетый скин
var sound_on := true           # настройка звука


func _ready() -> void:
	load_game()


# --- Монеты и рекорд ---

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


# --- Скины ---

func get_skin(id: String) -> SkinData:
	for skin in SKINS:
		if skin.id == id:
			return skin
	return SKINS[0]


func get_selected_skin() -> SkinData:
	return get_skin(selected)


func is_owned(id: String) -> bool:
	return owned.has(id)


## Покупает скин за монеты. Возвращает true, если скин теперь куплен.
func buy(id: String) -> bool:
	if is_owned(id):
		return true
	var skin := get_skin(id)
	if not spend_coins(skin.price):
		return false
	owned.append(id)
	save_game()
	return true


func select(id: String) -> void:
	if is_owned(id):
		selected = id
		save_game()


# --- Настройки ---

func set_sound(on: bool) -> void:
	sound_on = on
	save_game()


# --- Сохранение ---

func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best = cfg.get_value("progress", "best", 0)
		total_coins = cfg.get_value("progress", "coins", 0)
		owned = cfg.get_value("skins", "owned", ["frog"])
		selected = cfg.get_value("skins", "selected", "frog")
		sound_on = cfg.get_value("settings", "sound", true)


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "best", best)
	cfg.set_value("progress", "coins", total_coins)
	cfg.set_value("skins", "owned", owned)
	cfg.set_value("skins", "selected", selected)
	cfg.set_value("settings", "sound", sound_on)
	cfg.save(SAVE_PATH)
