# CowHorror — предметы, звуки, туман (v15, 2026-12-22)

`assets/items/models/item_*.glb` — то, что берут в руку. Одна текстура 128×128 на предмет, 24–190 треугольников. Лицо предмета в +Z Godot. Собирается `build_items.py`, текстуры — `make_items_textures.py`.

| Предмет | Тип | Особые узлы |
|---|---|---|
| `tape` | скотч, обязателен | `_label_anchor` |
| `lighter` | зажигалка, есть у всех | `_lid` — крышка (петля слева), `_flame_anchor` — огонёк |
| `bike_pump` | насос | `_handle` — шток, `_nozzle_anchor` |
| `flashlight` | фонарик на один заряд | `_light_anchor_beam` — луч |
| `energy`, `bar` | баффы | `_label_anchor` |
| `dogfood` | корм собаке | `_label_anchor` |
| `phone` | кнопочный телефон | `_light_anchor_screen` |
| `camera` | камера Армана | `_screen` — отдельный материал: сюда ставь `ViewportTexture` с меню |
| `note_cashier`, `note_missing`, `note_arman` | записки, прочитать и положить | текст — в `items.json` |
| `backpack` | рюкзак | — |

- `assets/items/items.json` — название, тип, цена, что делает, текст надписи. На группу 500 монет.
- `assets/items/photos/` — 15 картинок 320×240 с датой и `camera_files.json`: порядок, подписи, какие файлы повреждены.
- `assets/audio/*.wav` — 9 черновых звуков (дождь, гром, мост, дверь, лампа, «пип» камеры, погоня).
- `assets/weather/textures/tex_fog_puff.png` — клуб тумана, пыли и чёрной мглы кассира.
