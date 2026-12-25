# Edges of the maps, falls and the cuts between them

**Кратко по-русски.** Перед каждой склейкой карта продолжается дальше, чем игрок успевает доехать. Упал с моста или
с высоты больше 5 м: сразу смерть, а не потеря здоровья. Невидимых стен на мосту нет. Поле переходит в ферму без
экрана загрузки и без затемнения: ферма готовится заранее, пока команда едет по кукурузе.

## 1. What is seen before a cut

| Cut | What goes on past it |
|---|---|
| Evening town (world z 0) -> night | `TownAhead` (`levels/riverside_road/town_ahead.gd`): the stretch's own beginning once more, turned 5 degrees. Looks only, hidden at night. The cut begins at `CUT_Z` = 60, so a rider has 48 m before the wall while the others answer |
| Night road -> steppe | the model goes on, the dark and the fog hide its end |
| Steppe field -> farm | the cut lies at the far end of the corn (`FARM_MARK` = `trigger_load_farm`, map v15), with the farm's lights ahead |

Look at them: `tools/maps/seam_view.tscn`.

## 2. Falls

`FallWatch` (added by `MapBounds`, host only) kills through `DeathDirector`, so checkpoint, doom and the rest of the team
work as for any other death. Two rules per map, in `bounds.tres`:

- `lethal_fall`: landing from higher than this kills. 0 = off.
- `deadly`: boxes where one is dead on the spot (the river under the bridge, so nobody lands and walks about).

**Riverside: 5 m.** Measured (model height): deck 9.4-10.8, sunken span 5.2-7.2, river bed -6. The planned jump to the span
is 2.1-2.5 m, with a hop up to 3.7. So 5 leaves more than a metre above the planned jump, and everything else off
the bridge is 10 m and more.

Not judged: the dead, climbing, hiding, cutscenes, and half a second after the game has moved somebody (over 3 m in a tick).
The steppe has no limit: its highest drop is the embankment, about 5.2 m with a slope one slides down. The farm has none yet.

Checkpoint `cp1_1_b` stands on the road before the concrete blocks and is taken when Arman sets off over the bridge. After
a death the team, the bikes and Arman are put there.

## 3. The bridge

- The artist's walls along the sides (`bridge2_walls_edge_*`), our curtain, three `PLUGS` and the `GATE` behind the team are gone.
- Without them one could step off the first metres onto the river bank and walk out of the map. The walkway's fence goes
  on there (`RiversideKit.CORNER_FENCE_LEFT` / `_RIGHT`), with the same high wall over it as the artist's fence has.
- `TrapFinder` looks for places one can get into and neither leave nor die in. None on or under the bridge, before and after the edge falls
  (`tests/test_bridge_falls.gd`, `tools/maps/find_traps.tscn`).
- A bike that falls off comes back to its last place that still has ground.

## 4. Field -> farm: nobody sees the change (2026-12-25)

The script of 2026-12-25 wants one map without black and without a loading screen. They are still two levels, but the corn
at the end of the steppe and at the start of the farm is the same, with the same lights ahead, so one takes the place of
the other while the team rides (`SeamlessCut`).

1. At the edge of the field the host tells every peer to read the farm (`expect_next_level`, `LevelLoader.preload_level`).
   As soon as it is read, `FarmsteadKit.prepare` makes its model outside the world, one step in a frame.
2. All the living are at `FARM_MARK` (`TeamPatience` brings idle ones): `complete_chapter(1, true)`. The levels change at
   once. `steppe_road.exit_point` is the spawn point of the farm: everybody keeps their distance from it, the look and the speed.
3. Every peer lets everybody it sees glide on until the host has seated them (`Traveller`), then the bikes ride by themselves.
4. The farmer's navigation is baked in the background; he sleeps long enough.
5. `cp2_0` is saved 5 s later. The cow growls behind them 1.6 s after the change.

Only when somebody's computer has not read the farm within `LevelLoader.LATE_SECONDS` does the picture go black until it has.

| | 2026-12-23 | now |
|---|---|---|
| Black picture | 1.5-2.8 s | none |
| Longest frame | 0.6-1.2 s (in the black) | 0.16 s, once |

Measured with the QA bot (`run=farm_cut`), RTX 4060 Laptop, 960x540, one copy. What is left is the model entering the world.

## The farm: two ways in (2026-12-22)

The owner: the farm is entered through the gate (the pickup rams it at the end) or through a low gap under the fence on
the south side, where the team arrives from the corn. `levels/farmstead/farm_fence.gd` (`FarmFence`):

- Every hole of the artist's fence (`HOLES`, found by rays across the fence lines z 0, z -110, x 0, x 140) is covered by a
  sheet of roofing iron with a 4 m collider. Over the south hole at x 76 the sheet leaves the gap: 1.0 m wide, 1.25 m high
  (crouched 1.10 m passes, standing 1.75 m does not). Its position is one constant, `FarmFence.GAP_AT`: change it when
  the owner's map with the real gap comes (it must lie in one of `HOLES`, or add the new hole there).
- Bikes do not pass: nobody crouches while walking a bike, and `GapWalkBikes` (a `WalkBikeZone`) puts riders on their
  feet 3 m before the fence.
- The level's `spawn_point` is 6.5 m outside the gap (`FarmFence.wait_spot()`), `Checkpoint0` (cp2_0) too; four bikes
  `Bike0..3` stand there. `SeamlessCut` puts whoever rode into the cut in the saddle of a free `BikeN` of the new level,
  with the same heading.
- Who is outside (host): `FarmFence.current.outside() -> Array[Player]` (living, outside the fence), static
  `FarmFence.is_inside(point)`, signals `waiting_started` (the level began with somebody outside: start the 60 s),
  `crawled_in(player)`, `everyone_in`, and `is_waiting`. The 60 s kill is the monsters' rule, not the fence's.
- Tests: `tests/test_farm_fence.gd`, the walk in `tests/test_farmstead_level.gd` (from the corn standing up nothing gets
  into the yard), `tests/test_seamless_cut.gd` (a rider comes out on a bike). Pictures: `tools/maps/farm_gap_view.tscn`.
