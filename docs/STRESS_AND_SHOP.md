# Stress, breathing and the petrol-station shop (2026-12-21, updated 2026-12-22)

The developer's list of 2026-12-21, and the notes of 2026-12-22 (more goods, fear ebbs twice as fast, snacks shield). Code: `game/stress/`, `game/shop/`; tests `tests/test_stress.gd`,
`tests/test_winded.gd`, `tests/test_shop.gd`; bot `tools/shop/shop_bot.tscn` (`run=shop`, `run=shop_more`,
`run=stress_levels`, `run=shop_net` with `host` / `join port=<n>`).

## 1. Stress (fear)

| Part | Decision |
|---|---|
| Where it lives | `StressDirector` (a Main system). The host keeps one `StressMeter` (0-100) per player and sends each owner their value 10 times a second. |
| When it starts | Hidden and still until the bridge: the riverside story calls `StressDirector.current.reveal(jump)` (once; story flag `stress_on`, saved). On from the start in the steppe and every level after it. |
| Frights (at once) | The steppe story: the scream +40, the tape +25, the cow on the road +20, the field +10. Story sounds played through `StoryNarrator.cue` (new signal `cued`): scream 30, drag 12, bellow 12, roar 15, breath 10, far moo 8, bell 5 (less with distance, none past the sound's reach). |
| Steady (per second) | The dark 0.5/s; half of that by a lighter or a phone (`PocketLight`), hidden, or with a friend's light within 6 m. "Dark" = flashlight off, not in a `LitArea`, no lamp within 60% of its range, no sun up, not riding. A hunting monster (group `monsters`, `is_hunting()`) 4/s near to 1.5/s at 30 m; a monster in view within 18 m 2/s. Steady fear stops at a ceiling: 60 in the dark with a weak light or hidden, 90 when hunted or seeing a monster. Only the pitch dark reaches 100 by itself, so whoever keeps a light can survive alone (`test_alone_in_the_dark_steppe_the_lighter_is_enough`). |
| Ebb | 2.4/s (twice the first 1.2, 2026-12-22), starting 4 s after the last fright or pressure. |
| Bands | below 30: nothing; 30-70: light camera shake and a haze; above 70: sway, double vision, a red pulse at the edges and a heartbeat. |
| Heart attack | 4 s at 100 (it drains back twice as fast below the top). One scare to the top lets go after 1.5 s and never kills by itself. `heart_attack` signal, "Your heart gave out", `DeathDirector.kill`. |
| Snacks | Eating or drinking (left mouse button, `ItemData.Tool.EAT`, `EatTool`): `calm` points off at once, then for `shield_seconds` every fright and every second of steady fear counts `shield` less (`StressMeter.shield`); `energy` stamina back. See the table below. Shields do not add up or mix: a stronger one replaces the one in force, the same one again renews its time, a weaker one does nothing while a stronger one lasts (at most 50 %, 300 s). Relief is never cut. While shielded the bar's frame and the caption turn blue. Eaten while the fear is off (riverside), a snack does nothing to it. |
| On screen | `StressFx`: `stress_screen.gdshader` over the world (under the HUD), camera offsets and roll added after `CameraFeel`, a 150 px bar with the caption "Fear" bottom left, a synthesised heartbeat. Camera effects follow the camera-shake setting. |
| Monster files | Not touched: the monsters are read through their group only. |

## 2. Breathing

Heavy breathing only after 7 s of non-stop sprint (see `MOVEMENT_CONTROLS.md` §3, "Winded").

## 3. The shop (riverside petrol station)

| Part | Decision |
|---|---|
| Money | One purse for the whole team, 1200 tenge (`ShopGoods.START_PURSE`), in the shop's saved state. |
| Goods | See the table below (`ShopGoods`; the enum is only ever appended to: it orders the menu and the network arrays). The menu shows them in two columns. |
| The till | Coming up to the counter opens `ShopMenu` (mouse free, the player stands). Esc or "Leave" closes it; it opens again on the next coming up. The host checks the player is at the counter, the stock and the money (`ShopLedger.buy`), the cashier rings the till. |
| The shelves | E on a shelf takes one paid-for good into the hands; never more than paid, less is fine, and only your own purchase. Full hands take nothing. The shelf shows what is left. |
| Network | The host keeps the book and sends it to everybody; goods are WorldItems built shut away on every peer and let out one by one. |
| Saves | The book is in the shop's checkpoint state; taken goods keep their own WorldItem state. |
| Taking goods on | A level is freed when the next one loads. `ShopService` notes the goods the players hold and builds the same items in the next level (flag `shop_pockets`, saved with checkpoints), into the same hands. |

## 3a. Items, light and looking things over (script of 2026-12-22)

| Part | Decision |
|---|---|
| Item ids | `ItemCatalog` (`game/items/item_catalog.gd`): the names of the artist's `items.json` mapped onto our `.tres` files. |
| Flashlight | `flashlight.tres`, bought or found. Its charge (`WorldItem.charge`) burns for 270 s and is gone for good; a spare battery from the shop gives half of it back (`Inventory.BATTERY_REFILL`). `FlashlightSpares.create(level, places)` puts out spare flashlights one by one, each when the team's light has died. |
| Lighter and phone | Everybody has them, outside the backpack's count: F with no flashlight lights the lighter, the phone key lights the phone. Weak, endless. The monsters notice only the flashlight. |
| The rim | `ItemAura`: a barely visible rim on every `WorldItem` lying in the world, a little brighter under the crosshair; `ItemAura.attach(node)` for any other prop. |
| Looking over | `ItemInspect` (`player.inspect`): a thing taken with E opens before the eyes the first time; the mouse turns it; with the label towards the camera E shows its text; X looks again at the held thing. A lore item (`ItemData.is_lore`) is put back. Any step closes it. |

## 3b. Death and the ending flags

One death anywhere sends the whole team back to the last checkpoint. `DeathDirector.current.kill(peer)`: the living see a
short scene of it (`DeathScene`, about 4 s), then black and the checkpoint; alone, at once. `start_again()` is for "the
story cannot go on" with nobody dead. While `is_going_back()` no further death or checkpoint counts. `fall(peer)` is only
for a story that restarts its own scene. `EndingFlags`: `note_dog_fed()`, `is_dog_fed()`, `note_lost(character)`,
`is_everybody_alive()`; saved and kept between chapters.

## 4. The goods and what they do

| Good | Price, tg | Stock | Where | Effect |
|---|---|---|---|---|
| Sunflower seeds | 50 | 8 | counter wing | fear -5 at once, then 10 % less fear for 60 s |
| Chocolate bar | 100 | 8 | counter by the till | fear -10, then 15 % less for 60 s; stamina +10; stamina full and spent half as fast for 60 s |
| Soda | 70 | 8 | fridge | fear -15, then 20 % less for 75 s; stamina +25 |
| Energy drink | 100 | 4 | fridge | fear -25, then 30 % less for 90 s; full stamina; 15 % faster for 40 s |
| Firecrackers | 100 | 6 | counter wing | thrown: a 2 s fuse, then a bang and a flash heard 35 m around (`NoiseSystem` ITEM noise): a decoy for the monsters (the existing `firecrackers.tres`) |
| Dog food | 200 | 2 | on a crate by the bottled water | for the station's dog (props-art builds the dog; the item is `res://game/items/data/dog_food.tres`, id `dog_food`) |
| Road flare | 250 | 3 | counter wing | the existing hand flare: thrown, it burns red for 60 s |
| Spare battery | 150 | 6 | counter | recharges the flashlight |
| Tape | 100 | 2 | shelf | mends the bikes (required: the till keeps its price back until one is bought) |
| Water | 100 | 6 | shelf | fear -40 at once |
| Flashlight | 200 | 4 | shelf | 270 s of light |

The prices and the stock are in `ShopGoods`; one purse of 1200 does not buy one of everything, so the team has to choose.

## Known limits

- The soda and energy drinks stand inside the fridges: behind the dithered glass they read weakly.
- Any spare battery, firecracker or road flare a player holds is carried on to the next level like a bought one.
- If a checkpoint is written in the new level before the goods are handed out (1.5 s), a reload puts them on the ground at the spawn.

## Кратко по-русски

Шкала страха считается на хосте у каждого игрока своя, скрыта до моста (`reveal`), дальше включена всегда. Растёт от крика,
записи, коровы, звуков, погони и темноты, сама спадает. От 30 % муть и лёгкая тряска, выше 70 % качка, двоение,
красный пульс и стук сердца; 4 с на 100 % — инфаркт. Сладкое снижает страх. Одышка — только после 7 с бега без
остановки. В магазине на заправке один кошелёк на команду (1200), у кассы меню товаров, после оплаты берёшь с полки не
больше оплаченного, деньги считает хост, купленное переносится в следующую локацию.

Обновление 2026-12-22: страх спадает вдвое быстрее (2,4 в секунду). Еда и напитки сразу снимают страх и на время
дают защиту: семечки −5 и 10 % на 60 с, батончик −10 и 15 % на 60 с, газировка −15 и 20 % на 75 с, энергетик −25
и 30 % на 90 с (защиты не складываются: действует самая сильная; рамка и подпись шкалы голубые). Новые товары: семечки, петарды (бросок — хлопок и
вспышка, монстры идут на звук), собачий корм (для собаки на заправке), фальшфейер.
