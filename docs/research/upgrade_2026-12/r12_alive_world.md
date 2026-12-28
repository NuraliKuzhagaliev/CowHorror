# R12. A world that is alive: what moves, answers and remembers

> **Кратко (RU).**
> 1. Мир кажется мёртвым не из-за малого числа вещей, а потому что он не отвечает: морозильник, автоматы, касса, 54 из 60 дверок на ферме, Арман, парочка и собака почти никак не реагируют на игрока.
> 2. Почти всё нужное уже есть в коде: машины, вороны, искры, мигающие лампы, собака, парочка, стадо. Не хватает звука, реакции на игрока и событий по дороге.
> 3. Правило: живое = своё дело + замечает игрока + остаётся изменённым. Одного из трёх мало.
> 4. Собрано 40 идей, отобрано 15. Ни одна не трогает сюжет; где нужны новые слова или решение владельца, стоит пометка.
> 5. Начинать с заправки и дороги: там игрок ничего не боится и смотрит по сторонам. На ферме те же мелочи становятся шумом, который слышит фермер.
> 6. Ограничение: не больше одного события на 20–30 секунд пути и ни одного лишнего в сценах, где нужна тишина.

Date: 2026-12-28. Written from the sister notes (a03, a07, a08, a09, a11, r01-r05, r07, r11) and a look at which systems exist.
No new outside pages were read for it. Nothing was run. All costs are estimates.

## 1. The rule

A thing or a person feels alive when it has **all three**:

| Part | Question | Bad example of ours |
|---|---|---|
| Own business | What does it do when I am not there? | the cashier has four clips and stands |
| Notices me | What changes when I come, touch, speak, shine? | no E on Arman, the couple, the fed dog |
| Remembers | What is different afterwards? | a drawer shuts and nothing was inside |

## 2. What exists already (search of `game/`, `levels/`)

`CityTraffic` (silent), `BenchCouple`, `StrayDog`, `CashierNpc`, `HerdCow` / `HerdScatter`, `FarmCrows`, `LampFlicker`, `WireSparks`, `RiverWater`,
`BridgeLed`, `DreadDirector` (random far sounds), `HeadLook`, `Openables` (62 pieces), five map marks nobody reads (`marker_busstop`, `marker_sign_farm_ahead`,
`marker_bridge_collapse_look`, `marker_bridge_strip_look`, `marker_exit_look_back`).

## 3. Forty candidates

**S** small, **M** medium. "Own" = the owner decides (new words or story).

| # | Place | What | Uses | Cost | Own |
|---|---|---|---|---|---|
| 1 | City path | cars are heard, sound the horn when a player stops them | `CityTraffic` | S | |
| 2 | City path | Arman answers the bike bell | `RoadFriend` | S | |
| 3 | City path | 4-6 people: fisherman, walkers, a woman with a bag | couple's bodies | M | |
| 4 | City path | windows light up one after another during the ride | map dress | S | |
| 5 | City path | the couple turn their heads together as one passes or rings | `HeadLook` | S | |
| 6 | Under the bridge | a football and a tin can that can be kicked and thrown | `WorldItem` | M | |
| 7 | Under the bridge | wave at the lens; the wave is on the tape later | `ArmanReel` | M | |
| 8 | City path | swallows or bats over the river at sunset | particles | S | |
| 9 | Station | dog: stroke it any time, it lifts an ear, beats its tail | `StrayDog` | S | |
| 10 | Station | dog gets up, sniffs, eats in bites instead of switching models | `StrayDog` | M | |
| 11 | Shop | bell over the door, fridge hum, compressor cuts in | sounds | S | |
| 12 | Shop | cashier counts coins, wipes, follows with his head whoever carries unpaid goods | `CashierNpc` | M | |
| 13 | Shop | goods are laid on the counter, he moves and beeps each, money from the hand | `AzsShop` | M | |
| 14 | Shop | freezer lid opens, cold fog, hum | part is in the map | S | |
| 15 | Station | vending machine hums, blinks, once drops a can when hit | new small node | S | |
| 16 | Station | tap, flush, hand dryer in the toilet | sounds | S | |
| 17 | Station | the shop door opens for nobody, once, after the scream | `ShopDoor` | S | yes |
| 18 | Station | moths round the lamps | particles | S | |
| 19 | Road | every lamp behind the team goes out, one by one | `LampFlicker` | S | |
| 20 | Road | bus stop lamp dies as the last one passes | `marker_busstop` | S | |
| 21 | Road | sign "farm ahead": a line is said there and not anywhere | `marker_sign_farm_ahead` | S | |
| 22 | Road | insects and wind really stop before "not even insects" | `RiversideAmbience` | S | |
| 23 | Road | a bell rung in the fog is answered by a cow bell far behind | `DreadDirector` | S | yes |
| 24 | Road | tyres on asphalt, sand, soil and corn sound different | surface table | S | |
| 25 | Road | a sleeping bird bursts out of the grass | `FarmCrows` | S | |
| 26 | Tree | friends breathe hard, look round, bend their knees | `idle_scared` | S | |
| 27 | Corn | stalks slap the rider, part before the cow, stay bent behind | `FieldRide` | M | |
| 28 | Herd | hooves and moos when they scatter, heads follow the light | `HerdScatter` | S | |
| 29 | Farm | loose tin, gate chain, creaking boards by the wind | fixed sounds | S | |
| 30 | Farm | radio, tap: they work, and the farmer comes to look | `NoiseSystem` | M | |
| 31 | Farm | drawers hold rags, a nest, spoons, a child's shoe, an ear tag | `Openables` | M | yes |
| 32 | Farm | after each part something in the yard is different | phase of the story | M | yes |
| 33 | Farm | farmer has chores: chops, feeds, sits down, checks the lamp | `FarmsteadFarmer` | L | |
| 34 | Farm | crows fly up from where he walks, so one can read him from afar | `FarmCrows` | S | |
| 35 | Farm | the washing, the scarecrow, a door ajar: changed when nobody looked | `CowSight` | M | yes |
| 36 | Farm | bottles and cans: throw them to lure him | `WorldItem` | S | yes |
| 37 | Tunnels | drip, falling earth, roots move in the draught | sounds, shader | S | |
| 38 | Everywhere | friends: point with the hand, wave, give a thing hand to hand | gestures | M | |
| 39 | Everywhere | sit down on a kerb, a bench, a bale | `SittingPose` | M | |
| 40 | Everywhere | who speaks moves; the others look at them | `StoryNarrator.said` | M | |

## 4. The best fifteen, in order

Chosen by: seen by everybody on the main way, reuses what exists, needs no story change.

| Order | Candidates | Why first |
|---|---|---|
| 1 | 40 | in every scene, all the time |
| 2 | 22, 24, 27 | sounds that are ready or nearly ready; the corn is the climax |
| 3 | 1, 28 | the first ten minutes and the herd are silent now |
| 4 | 19, 20, 21 | fill the worst hole of chapter 1 with marks that are already on the map |
| 5 | 9, 10 | the warmest thing of the game; reviews of other games name petting an animal |
| 6 | 13, 12 | the first thing the team does together |
| 7 | 38 | gives friends something to do with each other |
| 8 | 34, 29 | the farm can be read from afar |

Second row, after the owner's word: 17, 23, 31, 32, 35, 36.

## 5. Limits

- At most one event for 20-30 seconds of way, none in the silent stretch before the thorns and none during talks.
- Nothing that moves may block a door or a bike.
- Everything that makes a noise a monster hears must be heard by the player too.
- What others see is decided by the host; pure decoration (moths, birds, drips) runs on each machine by itself.
- Weak laptop: count draw calls and sounds after each place.
- Nothing of the cow before the bridge (owner, 23 December), so the idea "a wrong cow on the far bank at sunset" (`r03`, L1) is out.
