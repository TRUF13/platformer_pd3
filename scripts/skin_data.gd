class_name SkinData
extends Resource
## Описание скина. Каждый скин — отдельный файл в папке skins/ (*.tres):
## откройте его в инспекторе, чтобы поменять имя, цену или картинку.
## Новый скин: скопируйте .tres, поменяйте поля и добавьте его в GameData.SKINS.

@export var id := ""             ## уникальный ключ (хранится в сохранении)
@export var display_name := ""   ## название в магазине
@export var price := 0           ## цена в монетах (0 — бесплатно)
@export var texture: Texture2D   ## спрайт-лист 36x14: 3 кадра по 12x14
@export var color := Color.WHITE ## цвет пикселей при взрыве
