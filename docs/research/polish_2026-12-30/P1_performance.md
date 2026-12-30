# P1. Is the game heavier, why, and what was done (2026-12-30)

## Кратко по-русски

- **Да, выпуск 61f75b03 действительно тяжелее прошлого (67033c49).** На качестве «Низкая» кадр стал длиннее в среднем на 55 %
  на ферме, на 44 % на дороге у реки и на 34 % в степи. На RTX 4060 это всё ещё больше 100 кадров в секунду, но ноутбук
  греется: ограничения кадров не было, на экране 240 Гц игра работала на пределе.
- **Главные причины:** тени ламп (одна лампочка на кухне шесть раз рисовала всю ферму), файл предмета в руке читался с диска
  каждый кадр, телефон рисовался даже в кармане, предметов стало больше. Заодно убраны лишние расходы, которые были и раньше:
  проверка всех ящиков и дверей каждый тик и невидимая вечером половина карты у реки.
- **Сейчас:** дорога так же быстра, как в старой версии (-1 %), степь почти так же (+8 %), ферма легче выпуска на 15 %, но всё
  ещё на 31 % тяжелее старой версии (там больше предметов и настоящие тени ламп). Картинка та же, это проверено по пикселям.
- **Ограничение 60 кадров по умолчанию:** видеокарта 15,6 → 8,1 Вт, процессор 111 → 59 % одного ядра. В меню не больше 60,
  и мир за главным меню больше не рисуется.
- **Четыре уровня графики по названию:** очень низкая, низкая, средняя, высокая. Плюс ограничение кадров, вертикальная
  синхронизация, счётчик кадров. Старый файл настроек понимается правильно: «низкая» остаётся «низкой».
- **Чего уровни не меняют:** туман, темноту, кукурузу, дальние огни, фонарь фермера. Никто не видит в темноте больше других.
- **Не доказано:** «Очень низкая» помогает видеокарте, но почти не разгружает процессор. На встроенной графике Intel игра при
  замерах несколько раз падала (и старая версия тоже), поэтому там есть цифры только по ферме.

## 1. How it was measured

`tools/bench/bench.tscn` starts the real game, puts the eyes at fixed places and measures one second at each: 1920x1080, vsync
off, no frame limit, RTX 4060 Laptop, i7-13650HX, quality Low, effects off (the owner's settings). Three rounds, the versions in
turn; the best of the three is in the table, for each number by itself. "Before" is 67033c49, "released" is 61f75b03, "now" is
the branch `perf/levels`. One other headless Godot of another lane may have run at the same time; differences under about 10 %
mean nothing.

| Place | Frame ms: before / released / now | Card ms | Drawing on the processor ms | Tick ms | Shadow calls | Shadow triangles (thousand) |
|---|---|---|---|---|---|---|
| farm yard | 3.49 / 5.04 / 4.12 | 0.37 / 0.58 / 0.48 | 0.92 / 1.26 / 1.20 | 1.91 / 2.24 / 1.27 | 506 / 607 / 383 | 218 / 242 / 227 |
| farm yard torch | 3.60 / 5.59 / 5.77 | 0.38 / 0.82 / 0.62 | 0.97 / 1.52 / 1.75 | 1.87 / 2.22 / 1.41 | 564 / 990 / 552 | 225 / 422 / 370 |
| farm over all | 3.87 / 5.47 / 4.54 | 0.41 / 0.93 / 0.65 | 1.12 / 1.50 / 1.45 | 1.88 / 2.23 / 1.24 | 631 / 769 / 526 | 235 / 256 / 281 |
| house kitchen | 3.99 / 6.58 / 5.13 | 0.39 / 1.22 / 0.81 | 1.04 / 2.01 / 1.67 | 1.87 / 2.18 / 1.14 | 467 / 2361 / 738 | 222 / 1505 / 1097 |
| house upstairs | 3.99 / 5.91 / 5.25 | 0.40 / 0.91 / 0.62 | 1.01 / 1.61 / 1.55 | 1.87 / 2.21 / 1.23 | 457 / 887 / 445 | 213 / 428 / 357 |
| cowshed | 4.22 / 6.38 / 5.36 | 0.43 / 1.10 / 0.74 | 1.20 / 1.88 / 1.84 | 1.84 / 2.20 / 1.19 | 627 / 1257 / 712 | 224 / 917 / 603 |
| basement | 2.67 / 4.73 / 3.99 | 0.31 / 0.88 / 0.52 | 0.48 / 0.93 / 0.88 | 1.83 / 2.22 / 1.26 | 112 / 745 / 287 | 138 / 923 / 335 |
| farmer awake | 4.36 / 7.02 / 5.51 | 0.41 / 1.09 / 0.71 | 1.15 / 2.08 / 1.74 | 2.18 / 2.60 / 1.58 | 499 / 2112 / 725 | 218 / 1336 / 944 |
| park start | 5.35 / 6.67 / 4.26 | 0.69 / 0.86 / 0.40 | 2.15 / 2.28 / 1.25 | 0.99 / 1.10 / 0.92 | 275 / 283 / 271 | 120 / 120 / 119 |
| park middle | 5.05 / 6.26 / 3.89 | 0.69 / 0.53 / 0.37 | 1.83 / 1.99 / 1.04 | 1.03 / 1.09 / 0.91 | 216 / 216 / 209 | 105 / 105 / 103 |
| station yard | 3.02 / 4.65 / 3.36 | 0.43 / 0.42 / 0.45 | 0.98 / 1.15 / 1.04 | 0.84 / 0.94 / 0.72 | 425 / 413 / 405 | 110 / 116 / 116 |
| station torch | 3.03 / 4.92 / 3.77 | 0.39 / 0.50 / 0.50 | 0.92 / 1.27 / 1.17 | 0.84 / 0.93 / 0.70 | 405 / 570 / 554 | 166 / 292 / 292 |
| shop inside | 2.75 / 4.64 / 3.00 | 0.35 / 0.70 / 0.39 | 0.77 / 1.18 / 0.82 | 0.85 / 0.94 / 0.73 | 355 / 709 / 322 | 160 / 702 / 159 |
| bridge | 2.52 / 4.21 / 3.14 | 0.29 / 0.51 / 0.24 | 0.60 / 0.81 / 0.76 | 0.84 / 1.00 / 0.75 | 115 / 142 / 139 | 58 / 91 / 91 |
| steppe road | 3.22 / 3.88 / 3.12 | 0.36 / 0.41 / 0.28 | 0.84 / 0.92 / 0.81 | 0.92 / 1.01 / 0.80 | 74 / 139 / 87 | 134 / 149 / 142 |
| steppe torch | 2.70 / 3.58 / 3.10 | 0.38 / 0.49 / 0.33 | 0.58 / 0.69 / 0.67 | 0.86 / 1.00 / 0.84 | 77 / 96 / 96 | 88 / 152 / 152 |
| corn edge | 2.41 / 3.35 / 2.60 | 0.30 / 0.35 / 0.25 | 0.40 / 0.52 / 0.44 | 0.85 / 1.02 / 0.80 | 26 / 36 / 36 | 59 / 103 / 103 |
| corn | 2.31 / 3.24 / 2.69 | 0.30 / 0.33 / 0.24 | 0.38 / 0.49 / 0.44 | 0.83 / 1.01 / 0.83 | 22 / 32 / 32 | 57 / 101 / 101 |
| bus stop | 2.36 / 3.38 / 2.52 | 0.30 / 0.37 / 0.23 | 0.42 / 0.58 / 0.45 | 0.85 / 1.04 / 0.78 | 43 / 177 / 44 | 80 / 441 / 80 |
| swarm | - / 3.85 / 3.43 | - / 0.56 / 0.40 | - / 0.79 / 0.75 | - / 1.03 / 0.85 | - / 53 / 53 | - / 71 / 71 |

The mean frame: farm 3.77 / 5.84 / 4.96 ms, river road and station 3.62 / 5.22 / 3.57 ms, steppe 2.60 / 3.49 / 2.81 ms.

| | before | released | now |
|---|---|---|---|
| Loading the farm, best of three | 902 ms | 1153 ms | 1650 ms |
| Loading the road / the steppe | 887 / 273 ms | 1030 / 347 ms | 995 / 341 ms |
| Nodes of the farm | 3199 | 3936 | 4195 |
| Memory of the process, farm | 960 MB | 1055 MB | 1068 MB |
| Video memory as Godot counts it, farm / road | 1384 / 1512 MB | 1504 / 1600 MB | 1526 / 1560 MB |

About 1.3 GB of that video memory is there with an almost empty scene, in the old version too. Where it comes from was not found.

With the story running, the player standing where the checkpoint puts him, three seconds, one run each:

| Checkpoint | Frame ms: before / released / now | Worst 1 % |
|---|---|---|
| cp1_0 | 5.27 / 6.10 / 4.63 | 8.69 / 8.11 / 6.88 |
| cp1_1 | 3.79 / 4.95 / 4.22 | 6.07 / 7.76 / 6.76 |
| cp1_2 | 3.35 / 4.44 / 4.29 | 7.03 / 9.24 / 9.05 |
| cp1_3 | 2.47 / 3.28 / 3.05 | 6.01 / 5.81 / 5.91 |
| cp2_10 | 3.14 / 4.41 / 4.60 | 7.42 / 8.91 / 8.63 |
| cp2_5 | 3.37 / 6.03 / 4.80 | 20.54 / 48.80 / 10.26 |
| cp1_4_f | - / 3.85 / 3.41 | - / 7.83 / 9.43 |

### Heat: the same yard with a torch, screen of 240 Hz, vsync on

| Limit | before | released | now |
|---|---|---|---|
| none (the screen's 240) | 180 fps, 15.8 W, 113 % | 105 fps, 13.7 W, 111 % | 206 fps, 15.6 W, 111 % |
| 120 | 120 fps, 12.8 W, 84 % | 111 fps, 14.7 W, 108 % | 120 fps, 14.1 W, 86 % |
| 60 | 8.4 W, 59 % | 8.8 W, 72 % | 8.1 W, 59 % |
| 30 | 3.3 W, 46 % | 5.8 W, 49 % | 2.7 W, 37 % |

Watts are of the graphics card, per cent of one processor core. Without a limit all versions work flat out: that is the fan. One
run each, so read them roughly.

## 2. What it was

| Cost in the release | Size | What was done |
|---|---|---|
| Shadow of the bulb in a room: the walls, the ground, the wires of the farm are single models, drawn whole, six times, once for each of up to 34 materials | kitchen 0.6 ms card, 0.9 ms processor, 1.5 million triangles | `ShadowCasters`: stand-ins that only throw shadows, all materials in one, cut into squares of 16 m |
| The file of the held item read from the disk every frame | 0.6 ms a frame | kept in memory |
| Every drawer and door compared by name every tick (before too) | 1.2 ms a tick | only when something changes |
| Half of the river map a kilometre away looked through all evening (before too) | 0.6 to 1.0 ms processor | hidden until the night (of 230 thousand pixels none to 40 differ from where one rides, 166 from 9 m above the end of the road, all on the horizon) |
| The phone drawn in the pocket; items and bikes at rest asked every tick | small each | asleep until touched |
| No frame limit, menus too | the heat | 60 by default, menus never more, no world behind the main menu |

Proof that the shadows are the same: `tools/bench/same_shadow.tscn` freezes the farm and takes each place with the stand-ins and
with the models themselves. Indoors no pixel differs visibly, outdoors fewer than by themselves (moving light).

What is left on the farm (about 1.2 ms a frame more than before): more things in the yard and real shadows of the bulbs. The
next step would be to join the small things of a room, which needs the artist's model.

## 3. The levels

One table: `core/graphics_levels.gd`.

| | Very low | Low | Medium | High |
|---|---|---|---|---|
| The world is drawn at (1080p window) | 320x180 | 426x240 | 640x360 | 640x360 |
| Shadows of friends' torches | no | no | yes | yes |
| Lamps with shadows at once | 1, no street lamp | 1, no street lamp | 1 | 3 |
| Shadow picture of lamps / of moon and sun | 1024 / 1024 | 1024 / 2048 | 2048 / 4096 | 4096 / 4096 |
| Specks of dust | 40 | 90 | 220 | 220 |
| Fences, bushes, bins of the town drawn to | 90 m | 160 m | 300 m | no end |
| Fog of the old chapters | no | no | yes | yes |

The same on every level: the fog of the maps, the moon and its shadows, the distance of the corn, distant lights, one's own torch
with its shadow, the bulb of the room and the farmer's lantern with their shadows, dust falling where he steps.

Card, ms: yard with torch 0.52 / 0.72 / 0.97 / 1.09, kitchen 0.74 / 0.91 / 1.29 / 1.33, park 0.33 / 0.50 / 0.89 / 0.87. The
processor's part is the same on all levels: Very low helps a weak graphics card, not a weak processor.

Intel UHD of the same laptop, farm, 1080p: before, Low 12.4 ms in the yard and 13.4 in the kitchen; released with the first fixes, kitchen 18.5 ms on Low; with the squares
Low 12.8 ms in the yard and 14.1 in the kitchen, Medium 16.0 and 18.0. Under D3D12 the Intel device was lost several times, in the
old version as well, so the road and the steppe were not measured there, nor was 320x180.

- Frame limit: 30, 60 (default), 120, 144, as the screen, none. Vertical sync and a frame counter have rows of their own.
- First start: a graphics card of its own gets Medium, one inside the processor Very low, an unknown one Medium. It goes by the
  kind of card, not by a measurement. As soon as the file holds a level it is never touched.
- Old files: no `settings_version` means that Low was 0; it is moved up by one when read, once.

## 4. Import flags of the big maps (LODs, shadow meshes, tangents)

Measured by making the forms anew without them (`strip=` of the bench, `tools/bench/import_forms.tscn`); no .import was changed.

| Map | as it is | no LODs | no shadow meshes | neither |
|---|---|---|---|---|
| steppe: disk, loading, buffers | 14.24 MB, 89 ms, 21.1 MB | 13.63, 82, 20.2 | 8.90, 53, 14.3 | 8.31, 47, 13.4 |
| farm | 12.14 MB, 150 ms, 22.3 MB | 11.61, 136, 21.5 | 8.30, 93, 16.4 | 7.79, 77, 15.6 |
| town (seg01) | 4.09 MB, 43 ms, 6.3 MB | 3.82, 41, 5.9 | 2.82, 31, 4.4 | 2.55, 28, 4.0 |
| station (seg02) | 6.56 MB, 81 ms, 11.8 MB | 6.15, 76, 11.1 | 4.66, 63, 9.0 | 4.26, 57, 8.2 |

- **Shadow meshes may go.** On Low and Medium no place became slower on the RTX 4060 (all within the noise: kitchen card 1.11 to
  0.95 ms, park 0.48 to 0.56, steppe road 0.28 to 0.33), nor on the Intel chip for the farm (kitchen 10.68 to 10.76 ms).
- **LODs should stay.** They save half a megabyte a map, and without them twice the triangles are drawn on the steppe (208 to 429
  thousand on Low). On the RTX 4060 that is about 0.1 ms, at the edge of the noise; a weak card would feel it more.
- **Tangents were not measured in frames**: a form rebuilt without them could not be made in the running game.

## 5. The tools

`tools/bench/` (not shipped): `bench` (places, costs by switching off, power), `far_half` and `same_shadow` (pictures for
comparing), `import_forms`, `menu_view`, `real_start` (the game as it really starts).
