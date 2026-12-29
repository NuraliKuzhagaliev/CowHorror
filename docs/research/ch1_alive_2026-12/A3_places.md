# A3. Places of the first half: what is there, what is free, where something can happen

> **Кратко (RU).**
> 1. Закатная дорога не «коридор»: слева от дорожки пологий откос и ровная полоса шириной 11-19 м, по ней уже сейчас можно ехать. Справа за забором пляж 24 м шириной и 420 м длиной до самой воды. На нём не происходит ничего.
> 2. На карте заката нет ни одной метки для событий (только старт, машины и газета). Сцены там некуда «привязать», места надо назначить самим (раздел 8).
> 3. Ночью у заправки открыто почти 2 гектара: шоссе, KEBAB, MINI MARKET, дом с горящими окнами, задний двор. Всё это рядом с дорогой, и код этим не пользуется.
> 4. За магазином есть место прямо под окошком туалета, где Арман видит конечности. Туда можно дойти, но там пусто.
> 5. После моста у дороги стоит дом с горящими окнами (9 м от точки склейки), а с холма видно весь путь назад. Сейчас оба места проезжают молча.
> 6. Маленькая ловушка сегодня: под мостом можно перепрыгнуть трубу на пляж, а обратно, по расчёту, нельзя (нужно 0,95-1,0 м, прыжок 0,9 м). Проверить в игре.

## 0. How this was measured, and how sure it is

I read the three glb files directly (node positions, triangles of every `-col` / `-colonly` mesh) and the level code. Nothing was run in Godot. Distances and heights are **measured on the meshes**.
"Can be reached" is **my own flood fill** over those meshes. It knows nothing of the player's capsule or of bodies made by code, so try each such claim in the game before building on it.
- `m(x, z)` = the artist's model coordinates. World on both river maps = (z + 40.5, y - 0.54, 404 - x). On the steppe, model = world.
- **ch** = metres along the way. Sunset: 0 is just ahead of the spawn (the spawn is ch -10), the cut (`CUT_Z` 90) is about ch 327. Night ride: 0 = `spawn_seg02`. Steppe: 0 = `spawn_loc03`.
- L / R = left / right of the riding direction. Riding speed is 6.5 m/s, so 65 m = 10 s.

**Correction to the brief:** the steppe road is about 470 m to the thorns, but only **174 m to the swarm** (`AT_X` -126), and it is heard from 62 m before. The empty piece is about **112 m, 17 s**. The larger hole is before it: hill, sign, old road.

## 1. River park at sunset (`env_riverside_seg01`)

**Cross-section, the same for 420 m** (left to right, from the middle of the red path):

| Offset | What | Height (path 0.6; crest 2.1) | Solid? |
|---|---|---|---|
| L 26-40 | first houses: private yards from ch 160 on, blocks with shops about ch 80-120 | | seen only |
| L 15-24 | road, two lanes, cars at about L 19 and L 23 | 0.1 | behind the wall |
| **L 11.5-19** | **invisible wall** `bounds_n` (narrowest at ch 380-400, widest at ch 120) | | stops all |
| L 9-15 | ditch, 0.6-0.8 deep | -0.7 | rideable |
| L 3-9 | grass bank and flat strip, 26 poplars at L 7-12 | 0.1 | trunks solid |
| 0 | red path, 3 m | 0.6 to 2.1 | |
| R 1.9 | park lamp every 25-28 m | | solid |
| R 2-4.6 | grey walkway, a bench and a bin at R 4.2 every 33-45 m | | solid |
| **R 5** | iron fence, about 1.0 m above the walkway | | **solid, one merged mesh** |
| R 5-12 | sandy shelf | 0.3 to -0.5 | free |
| R 12-24 | bank to the water, steepest part 33-46 % | to -3.6 | free, bushes not solid |
| R 24-30 | wall `bounds_river_n`; reeds and the water's edge stand right at it | water -3.6 | stops all |
| R 85-118 | the far bank: jetty ch 254, stairs to the beach ch 106 and 291, boats, garages | | seen only |

- **Hill:** one gentle hump, 0.6 at ch 20, **2.1 at ch 105-130**, 0.6 at ch 220. Along the path only about 2.5 %, too flat to feel. **Across** it the crest falls 1.9 m within 6 m to the left (about 30 %) and 5.4 m to the water on the right.
- **Under the bridge (ch -35 to 24):** deck 9 m overhead, two tube lamps by the path, painted piers. A heating pipe replaces the fence here: its top is about 0.7 m above the walkway and 0.95-1.0 m above the sand. `jump_height` is 0.9, so one can hop down to the beach and, by calculation, not back. The way out would be to walk the sand to the cut line, 330 m or about 90 s; `is_past_the_end` checks only z, so the beach counts as arriving.
- **Behind the start:** ground is free to about ch -65. The only newspaper of this map (`paper_news_01`, bench_04, ch -57) lies there, but Arman calls "Wrong way" from 14 m behind the spawn. **The game scolds whoever finds its only secret.**
- **Traffic lights and crossings:** ch 60-68 and ch 246-253, 15-17 m left, at or just behind the wall.
- **Bus stop** `bus_stop_1278`: ch 50, L 15.9, **1 m behind the wall**: near enough to talk to and to throw something at. Kiosk ch 102, L 35.
- **On our beach:** one upturned boat (`boat_130`, ch 144, R 22) and a jetty 7 m long (ch 167, R 24-31). The jetty begins exactly at the wall and has no collision; neither does the boat.
- **Murals:** three long wall paintings (`mural_fence_a/b/c`) stand at ch 360-410, L 26, **after the cut**: nobody ever passes them. Piers near the start: BOOM and a cow before the sun with "IT'S REAL" (`bridge_pier_03`, ch 1, L 7.4). That cow is already in the game before the bridge, and nobody mentions it.
- **No event markers at all**: only `spawn_start`, traffic points and the paper.

## 2. Night road and station yard (`env_riverside_seg02`, near bank)

- **Length:** ride 0-186 (first view of the bridge ch 67, bridge road ch 138, crossing to the station ch 186). The path goes on past the station to ch 274: **88 m nobody uses**.
- **Right:** fence at R 5, wall at R 4.6-6.9, then a 13 m bluff to the river. View only.
- **Left is open.** Ditch at L 9 (0.7 deep), highway L 13-21, then flat ground to the village. About **19 800 m² can be reached**: 65 m deep at the start, about 40 m at the station. The highway has cars that brake for people.
- **What stands there:** yard and house with lit windows (m(1403, -114), ch 30, L 39); **MINI MARKET** (ch 93, L 35) and **KEBAB** (ch 106, L 37), both solid, with lit signs and shopfront windows but no interior; a van (ch 112, L 32). More lit windows are seen behind the back wall.
- **On the path:** benches ch 24, 77, 164. The newspaper `paper_news_03` lies on the second, 10 m after the first view of the bridge.
- **Station lot:** 73 x 47 m, m(1541-1613, -122 to -76), flat, y 9.2. Canopy 17 x 12 m, 5.8 m high, two pumps. Price board at the west entry, GAS sign at the east entry. Lime rows on three sides. East of the shop there are about 26 m of empty concrete up to the wall at x 1612.
- **Around the shop:** four vending machines and barrels on the east wall; bench and bin on the west; dog and bowl by the door; six crows that never move (canopy, roof, GAS sign).
- **Back yard:** 17 x 10 m. Teal shed with the "LOL" mural (m(1574.5-1577, -108.7 to -107)), slate roof over it, service door, one lit lamp, crates, a fenced piece with a 1.3 m fence, mural "OUT OF GAS" on the back wall. The ground behind the shop is free to walk.

## 3. Shop and toilet

- **Hall:** about 14 x 8 m, ceiling 3 m. Door in the front, window front 12.7 m, counter on the right with the STAFF gate, eight fridge doors at the back, freezer by the left wall. Service door behind the counter leads to the back yard. The markers `service_in`, `service_out`, `path_azs_service_01` describe that way; **no code uses their names**.
- **Toilet:** 2.7 x 2.9 m in the far left corner, 2.7 m high. Window at 2.4 m above the floor, m(1571.8, -107.2).
- **The other side of that window** is open ground 3-4 m west of the teal shed: m(1571, -109). A player there would stand **under** what climbs in. Nothing is built for it.

## 4. Broken bridge

- From the blocks to the hill road about **72 m**. Deck 10-12 m wide, rising 9.7 to 10.8 at 35 m; the span that sags is 23 m long; then a ledge 21 m long and 1.7-1.9 m wide in 11 pieces; drop 2.4 m; far part 7.1 down to 5.3.
- Side walls are taken out by code: a fall kills (`deadly` boxes). The ground under the far end is inside those boxes to about m z 25: **do not lure anybody under it**.
- Best view of the whole first half: the top at 35 m. Station lights, village, river and the way ahead are all in sight.

## 5. Far bank: hill, sign, old road

- The way: deck end y 6.3, hill road down between parapets to 3.4 (49 m), then 3.4 to 1.4 in the next 21 m (**about 9 %, the steepest road of the first half**), flat from about 96 m on. The picture cuts near m(1575, 62.6).
- About **9 600 m² are free**: the grassy east flank of the hill (7 to 2 m), a sandy plain to the river on the left (a wire fence runs 5-6 m beside the road from about x 1510 on; one gets behind it from the flank of the hill), a flat field on the right to m z 100.
- **A house with lit windows on two floors**, yard, fence and a sedan: m(1566-1586, 71-100), its fence only **9 m right of the road at the cut**. A town-end sign at m(1586, 68), 12 m after the cut: never reached.
- Big blue sign VILLAGE with two lamps (m(1531, 64)); our own arrow sign at m(1498.7, 56.5).

## 6. Steppe road to the swarm (`env_steppe_loc03`)

| Offset | What |
|---|---|
| road +-3 m | old asphalt, almost level (3.8 down to 3.1); no slope to feel |
| L 3.2 | guard rail **without a gap**, top about 0.7 m above the road: jumped on foot, never by bike |
| L 4-14 | **a grass shelf** 0.5 m lower, 5-10 m wide; rocks 1-2 m long at ch 59, 72, 119, 132, 148 |
| L 12-20 | slope 66-97 % down towards the river; wall `bounds_river` on it (narrowest: L 12 at ch 84). The water is never reached |
| R 3 | guard rail in pieces with gaps |
| **R 5.6** | field fence and invisible wall |
| R 22+ | crops: wheat, then tall **corn from ch 49 to 160**, wheat behind the swarm |

- Lamps every 34 m, poles with sagging wires the whole way.
- `sign_farm_ahead` with a flickering lamp: ch 149, R 8, behind the fence, 25 m before the swarm. The **mosaic bus stop** with a newspaper is after the swarm (ch 247).

## 7. Markers and names nobody uses

Search by name in `game/` and `levels/`. Many of these places are still used through numbers written in the code.
- **Station:** `marker_azs_service_in/out`, `path_azs_service_01`, `marker_azs_cashier_wc`, `path_azs_scare_01-03`, `marker_azs_counter_gap_1-3`, `marker_dog_feed`, `trigger_azs_leave`, `marker_wc_vent`.
- **Bridge and hill:** `marker_bridge_collapse_look`, `marker_bridge_strip_look`, `trigger_bridge_settle`, `marker_hill_bottom`, `marker_far_road_east`, `marker_sign_directions`.
- **Steppe:** `marker_busstop`, `marker_sign_farm_ahead`.
- **Models without any code:** bus stops, kiosks, boats, jetties, all murals, KEBAB, MINI MARKET, village cars, town-end sign.

## 8. The 15 best spots

| # | Place | Where | Why it is good | Limits |
|---|---|---|---|---|
| 1 | **Under the bridge** | sunset ch -35 to 24 | Echo, painted walls, pipe to stand on, everybody is here anyway | Feet are locked now; pipe trap (section 1) |
| 2 | **Bus stop behind the wall** | ch 50, L 16 | People 1 m past the wall: talk, tease, throw, get an answer | They cannot come nearer; add few people (heavy map) |
| 3 | **First traffic light** | ch 60-68, L 15-23 | Cars stop in a row beside the riders: horns, a face at a window | Cars are silent now |
| 4 | **The crest** | ch 105-130 | Highest point: sun, river, city; bank on both sides; natural start of a race | Only 2.1 m high |
| 5 | **Left bank "lower line"** | ch 80-200, L 3-10 | Rideable today: 1.9 m down, flat strip, poplars as a slalom, back up | Ditch and wall at L 15-19 |
| 6 | **Boat and jetty** | ch 144-167, R 22-31 | The only objects on the sand; fishermen, a dog, a fire | Behind the fence; no collision |
| 7 | **The couple and after** | bench_09 ch 195, second light ch 246 | Downhill run from the crest passes them at full speed | Their lines stay |
| 8 | **Bench with the paper** | night ch 67-77 | Bridge comes into view, a stop with a reason 10 m later | Arman rides on now |
| 9 | **KEBAB and MINI MARKET** | night ch 93-106, L 35 | Two lit fronts, closed: a door to knock on, a light that goes out | Across the highway; no interior |
| 10 | **East lot and vending wall** | m(1586-1612, -115 to -80) | Big flat lit field for play while someone waits | The far end is some 35 m from the shop door |
| 11 | **Under the toilet window** | m(1571, -109) | Two players see one event from two sides | Limbs seen here break "only Arman or a peeper" **[OWNER]**; sound, scratches or a shaking frame may not |
| 12 | **Back yard and service door** | m(1580-1592, -115 to -105) | The cashier's hidden way out; crates, shed, lit lamp | Fence 1.3 m |
| 13 | **Top of the bridge** | 35 m in | Last look at the town; everybody is slow | Edges kill |
| 14 | **Hill and its east flank** | m(1492-1530, 25-58) | First free downhill after the fear; soft grass beside the road | Bikes are pushed here now (`HillWalk`) |
| 15 | **Lit house by the old road** | m(1566-1586, 71-100) | Someone is awake, 9 m from the road, in the emptiest minute | Cut happens beside it: move the cut on or start earlier |

Close behind: the corn edge on the steppe, ch 49-160 (stalks could move 22 m away, before the swarm).

## 9. What can be made without rebuilding the artist's map

| Idea | Where | What it takes |
|---|---|---|
| **Side path, free now** | Left bank, ch 60-220 | Nothing in the map. Something to collect or hit there, and `RideLead` must not mind |
| **Side path, beach** | Two openings: about ch 40 down, about ch 285 up | Hide 1-2 panels `fence_deco_e_*` (single nodes, 2.5 m) and cut the same triangles out of the merged `env_seg01_props-colonly`. `MapPropFixes` cuts visible meshes; the collision needs its own small step. Plank ramps as own models. Use the shelf R 5-12, not the steep bank |
| **Hill to roll down** | Across the crest to the left (1.9 m); hill road on the far bank (3.4 to 0.1 over about 47 m) | First: free. Second: end `HillWalk` earlier |
| **Jump** | Earth or plank kicker on the left edge of the crest, ch 95-125, landing on the flat strip 1.9 m lower | Own model with collision. Calculated flight about 0.45 s, 3 m at 6.5 m/s (gravity 20). Keep clear of poplars at ch 78, 79, 116, 141. Below `lethal_fall` 5 |
| **Hidden place** | Behind the teal shed; behind the MINI MARKET (sheds at m(1461-1474, -125 to -118)); under the bridge behind the pipe | Dressing, a light, one find. First repair the way back over the pipe |
| **View** | Crest bench (ch 115); bridge top; hill at y 6; steppe shelf over the river (ch 84) | A reason to stop: a sound, a light far off, Arman's lens |
| **Reward for turning back** | bench_04 with the paper, ch -57 | Let Arman joke once instead of "Wrong way", or move the paper ahead (a07 asked for that too) |
| **Wasted paintings** | Fence murals at ch 360-410 | Move the cut from z 90 to about z 25, 10 s more ride: only worth it if the ride is fun by then. Or repeat the texture earlier |

**Limits to respect.** The town is the heaviest place (about 1360 draw calls, `A2_toolbox.md`): a handful of new things, not a crowd. Keep the city beyond the left wall as a stage. The river cannot be entered (`wade_depth` 0.3 m brings people back). There are no stairs on any ground the players can reach.

**My order of value:** the left bank and the crest (free, skill, first minute), then the station's open ground, then the hill and the lit house (the worst hole, after the bridge).

## 10. Not checked

- Nothing walked in the engine: the pipe trap, the back yard, the jump and the bike on the left bank need one try each.
- How dark KEBAB and the lit house really look at night.
- New solid things must pass `test_riverside_road`.
