# Liana Drop

Вертикальный пиксельный платформер на **Godot 4**. Персонаж спускается по лианам,
уворачивается от шипов, меняя сторону, и перепрыгивает между лианами и блоками.

Что нового в каждой версии — в [CHANGELOG.md](CHANGELOG.md).

## Управление

| Действие | ПК | Телефон |
|---|---|---|
| Скользить вниз (удерживать) | `S` / `↓` | левая кнопка |
| Сменить сторону | `A` / `D`, стрелки (в сторону лианы) | правая кнопка |
| Прыжок на краю лианы или с блока | `A` / `D` от лианы, 1 раз | правая кнопка 2 раза |
| Прыжок с середины лианы | `A` / `D` от лианы, 2 раза | правая кнопка 2 раза |
| Сменить сторону одной кнопкой | `Пробел` (2 раза — прыжок) | — |
| Пауза | `P` / `Esc` | кнопка в углу |

Отпустил спуск — персонаж сразу останавливается.

Клавиши заданы в **Project → Project Settings → Input Map** как действия
`descend`, `go_left`, `go_right`, `switch_side`, `pause`. Код читает только действия,
а сенсорные кнопки (`TouchScreenButton`) отправляют те же действия,
поэтому логика игры одна для ПК и телефона.

## Как открыть

1. Godot 4 → **Import** → выберите `project.godot`.
2. **F5** — запуск главной сцены `scenes/main.tscn`.

## Структура

```
scenes/
  main.tscn            главная сцена — собирает всё вместе
  player.tscn          персонаж
  vine.tscn            длинная лиана
  block.tscn           короткий блок
  crumbling_block.tscn рассыпающийся блок
  spike.tscn, coin.tscn
  explosion.tscn       взрыв персонажа
  hud.tscn             интерфейс
  touch_controls.tscn  сенсорные кнопки
  skin_row.tscn        строка магазина скинов
skins/                 скины (*.tres, ресурс SkinData)
scripts/               по скрипту на сцену
  pixel_number.gd      число пиксельным шрифтом
  combo_display.gd     комбо с подсветкой и огнём
ui/ui_theme.tres       стиль кнопок и надписей
scripts/game_data.gd   Autoload GameData: рекорд, монеты, скины, сохранение
assets/                пиксельные спрайты
```

### Дерево `main.tscn`

```
Main (Node2D) ─ main.gd               состояния игры, камера, счёт
├── Background (Parallax2D)            фон
├── Level (Node2D) ─ level_generator.gd   лианы, блоки, шипы, монеты
├── Player (player.tscn)
├── Effects (Node2D)                   сюда добавляются взрывы
├── Camera2D
├── TouchControls (touch_controls.tscn)
└── HUD (hud.tscn)
```

Лиана, блок и рассыпающийся блок — одна сцена-основа: `Area2D` со скриптом
`climbable.gd`. Флаги `is_short` и `crumbling` в инспекторе задают тип.

### Что настраивается в инспекторе

- **Скины** (`skins/*.tres`): название, цена, спрайт, цвет взрыва.
  Новый скин: скопируйте `.tres`, поменяйте поля и добавьте его в `GameData.SKINS`.

- **Player**: `acceleration`, `max_speed`, `jump_speed_x`, `jump_speed_y`, `fall_gravity`.
- **Level**: `spawn_ahead`, `first_vine_length`, `min_spike_gap`, `coin_chance`,
  `crumbling_chance`, `parallel_vine_chance`.
- **CrumblingBlock**: `crumble_time` — сколько держится блок.

## Выложить на GitHub

```bash
git add .
git commit -m "сообщение из CHANGELOG"
git push
```

Папка `.godot/` в репозиторий не попадает (см. `.gitignore`).

## Играбельная версия по ссылке (GitHub Pages)

1. **Editor → Manage Export Templates → Download and Install**.
2. **Project → Export → Add… → Web**, выключите **Thread Support**.
3. **Export Project** в папку `docs/` с именем `index.html`, закоммитьте `docs/`.
4. На GitHub: **Settings → Pages → Deploy from a branch → `main` / `/docs`**.
