# Stress, breathing and the petrol-station shop (2026-12-21, updated 2026-12-22)

The developer's list of 2026-12-21, and the notes of 2026-12-22 (more goods, fear ebbs twice as fast, snacks shield). Code: `game/stress/`, `game/shop/`; tests `tests/test_stress.gd`,
`tests/test_winded.gd`, `tests/test_shop.gd`; bot `tools/shop/shop_bot.tscn` (`run=shop`, `run=shop_more`,
`run=stress_levels`, `run=shop_net` with `host` / `join port=<n>`).

## 1. Stress (fear)

| Part | Decision |
|---|---|
| Where it lives | `StressDirector` (a Main system). The host keeps one `StressMeter` (0-100) per player and sends each owner their value 10 times a second. |
| When it starts | When Arman walks off to the tree (`SteppeStory.Phase.LEAVES`); on from the start in the levels after it (farmstead, n2-n4). Never on the riverside. |
| Frights (at once) | The steppe story: the scream +40, the tape +25, the cow on the road +20, the field +10. Story sounds played through `StoryNarrator.cue` (new signal `cued`): scream 30, drag 12, bellow 12, roar 15, breath 10, far moo 8, bell 5 (less with distance, none past the sound's reach). |
| Steady (per second) | The dark 0.5/s (half with a friend's lit flashlight within 6 m). "Dark" = flashlight off, not in a `LitArea`, no lamp within 60% of its range, no sun up, not riding. A hunting monster (group `monsters`, `is_hunting()`) 4/s near to 1.5/s at 30 m; a monster in view within 18 m 2/s. |
| Ebb | 2.4/s (twice the first 1.2, 2026-12-22), starting 4 s after the last fright or pressure. |
| Playing alone | A team of one feels half of every fright, steady or sudden (`ALONE_SHARE`, 2026-12-22). The last one alive of a bigger team has no discount. |
| Bands | below 30: nothing; 30-70: light camera shake and a haze; above 70: sway, double vision, a red pulse at the edges and a heartbeat. |
| Heart attack | 4 s at 100 (12 before the script of 2026-12-22) (it drains back twice as fast below the top): `heart_attack` signal, "Your heart gave out", `DeathDirector.kill`. |
| Arman's tape | While it plays the dark adds nothing, fear ebbs and no heart gives out; the haze stays off the picture (group `sharp_picture`). |
| Snacks | Eating or drinking (left mouse button, `ItemData.Tool.EAT`, `EatTool`): `calm` points off at once, then for `shield_seconds` every fright and every second of steady fear counts `shield` less (`StressMeter.shield`); `energy` stamina back. See the table below. Shields do not add up or mix: a stronger one replaces the one in force, the same one again renews its time, a weaker one does nothing while a stronger one lasts (at most 50 %, 300 s). Relief is never cut. While shielded the bar's frame and the caption turn blue. Eaten while the fear is off (riverside), a snack does nothing to it. |
| On screen | `StressFx`: `stress_screen.gdshader` over the world (under the HUD), camera offsets and roll added after `CameraFeel`, a 150 px bar with the caption "Fear" bottom left, a synthesised heartbeat. Camera effects follow the camera-shake setting. |
| Monster files | Not touched: the monsters are read through their group only. |

## 2. Breathing

Heavy breathing only after 7 s of non-stop sprint (see `MOVEMENT_CONTROLS.md` §3, "Winded").

## 3. The shop (riverside petrol station)

| Part | Decision |
|---|---|
| Money | One purse for the whole team, 1000 coins (`ShopGoods.START_PURSE`), in the shop's saved state. |
| Goods | See the table below (`ShopGoods`; the enum is only ever appended to: it orders the bill and the network arrays). |
| The till | Nobody is there at first; the whole scene is in `docs/story/STATION_V15.md`. With the cashier back and something on the bill, coming up to the counter opens `ShopMenu` (mouse free, the player stands): the bill, "−" gives one back, Pay, Leave. The host checks the place, the tape and the money (`ShopLedger.pay`). |
| The shelves | E takes one good into the hands and puts it on the team's bill; nothing is paid yet. Refused when the purse would not cover it or the tape. Unpaid goods never leave the shop. Full hands take nothing. |
| Network | The host keeps the book and sends it to everybody; goods are WorldItems built shut away on every peer and let out one by one. |
| Saves | The book is in the shop's checkpoint state; taken goods keep their own WorldItem state. |
| Taking goods on | A level is freed when the next one loads. `ShopService` notes the goods the players hold and builds the same items in the next level (flag `shop_pockets`, saved with checkpoints), into the same hands. |

## 4. The goods and what they do

| Good | Price, tg | Stock | Where | Effect |
|---|---|---|---|---|
| Sunflower seeds | 50 | 8 | counter wing | fear -5 at once, then 10 % less fear for 60 s |
| Chocolate bar | 90 | 8 | counter by the till | fear -10, then 15 % less for 60 s; stamina +10 |
| Soda | 120 | 8 | fridge | fear -15, then 20 % less for 75 s; stamina +25 |
| Energy drink | 250 | 4 | fridge | fear -25, then 30 % less for 90 s; full stamina |
| Firecrackers | 100 | 6 | counter wing | thrown: a 2 s fuse, then a bang and a flash heard 35 m around (`NoiseSystem` ITEM noise): a decoy for the monsters (the existing `firecrackers.tres`) |
| Dog food | 200 | 2 | on a crate by the bottled water | for the station's dog (props-art builds the dog; the item is `res://game/items/data/dog_food.tres`, id `dog_food`) |
| Road flare | 350 | 3 | counter wing | the existing hand flare: thrown, it burns red for 60 s |
| Spare battery | 150 | 6 | counter | recharges the flashlight |

Prices against the money: the poorest (Danil, 250) can still buy a snack and a pack of firecrackers; the richest
(Kira, 1000) cannot buy one of everything (1310). All the stock together (6030) costs far more than all four purses
(2400), so the team has to choose.

## Known limits

- The soda and energy drinks stand inside the fridges: behind the dithered glass they read weakly.
- Any spare battery, firecracker or road flare a player holds is carried on to the next level like a bought one.
- If a checkpoint is written in the new level before the goods are handed out (1.5 s), a reload puts them on the ground at the spawn.

## Кратко по-русски

Шкала страха считается на хосте у каждого игрока своя, включается, когда Арман уходит за дерево. Растёт от крика,
записи, коровы, звуков, погони и темноты, сама спадает. От 30 % муть и лёгкая тряска, выше 70 % качка, двоение,
красный пульс и стук сердца; 12 с на 100 % — инфаркт. Сладкое снижает страх. Одышка — только после 7 с бега без
остановки. В магазине на заправке у каждого свои деньги, у кассы меню из 8 товаров, после оплаты берёшь с полки не
больше оплаченного, деньги считает хост, купленное переносится в следующую локацию.

Обновление 2026-12-22: страх спадает вдвое быстрее (2,4 в секунду). Еда и напитки сразу снимают страх и на время
дают защиту: семечки −5 и 10 % на 60 с, батончик −10 и 15 % на 60 с, газировка −15 и 20 % на 75 с, энергетик −25
и 30 % на 90 с (защиты не складываются: действует самая сильная; рамка и подпись шкалы голубые). Новые товары: семечки, петарды (бросок — хлопок и
вспышка, монстры идут на звук), собачий корм (для собаки на заправке), фальшфейер.
