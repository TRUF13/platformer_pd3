extends HBoxContainer
## Строка магазина скинов: превью, название и кнопка
## «Выбрать» / «Выбран» / цена. Сцена: scenes/skin_row.tscn

signal action_pressed(skin_id: String)

var _skin_id := ""

@onready var preview: TextureRect = $Preview
@onready var name_label: Label = $Name
@onready var action: Button = $Action


func _ready() -> void:
	action.pressed.connect(func(): action_pressed.emit(_skin_id))


func setup(skin: SkinData, owned: bool, selected: bool, bank: int) -> void:
	_skin_id = skin.id
	# Первый кадр спрайт-листа — превью.
	var frame := AtlasTexture.new()
	frame.atlas = skin.texture
	frame.region = Rect2(0, 0, 12, 14)
	preview.texture = frame
	name_label.text = skin.display_name
	if selected:
		action.text = "ВЫБРАН"
		action.disabled = true
	elif owned:
		action.text = "ВЫБРАТЬ"
		action.disabled = false
	else:
		action.text = "%d монет" % skin.price
		action.disabled = bank < skin.price
