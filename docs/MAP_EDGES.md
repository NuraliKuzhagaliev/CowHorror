# Edges of the maps, falls and the cuts between them

**Кратко по-русски.** Перед каждой склейкой карта продолжается дальше, чем игрок успевает доехать. Упал с моста или
с высоты больше 5 м: сразу смерть, а не потеря здоровья. Невидимых стен на мосту нет. Поле переходит в ферму без
экрана загрузки: ферма читается заранее, последний кадр держится около 0,6 с и растворяется в новом.

## 1. What is seen before a cut

| Cut | What goes on past it |
|---|---|
| Evening town (world z 0) -> night | `TownAhead` (`levels/riverside_road/town_ahead.gd`): the stretch's own beginning once more, turned 5 degrees. Looks only, hidden at night. The cut begins at `CUT_Z` = 60, so a rider has 48 m before the wall while the others answer |
| Night road -> steppe | the model goes on, the dark and the fog hide its end |
| Steppe field -> farm | the cut lies in the middle of the corn (`FARM_MARK`), not at the bare hill where the field ends |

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

## 4. Field -> farm without a visible cut

| | Before | After |
|---|---|---|
| Loading screen | 0.90 s | none |
| Black title card | 4.5 s | none; the title stands over the picture 5 s later |
| Old picture held still | - | 0.66-0.68 s, then a 0.5 s dissolve |

Measured with `tools/maps/farm_cut.tscn` (RTX 4060 Laptop, 960x540, alone).

1. At the edge of the field the host tells every peer to read the farm (`ChapterDirector.expect_next_level`,
   `LevelLoader.preload_level`).
2. `CornTurning`: the steppe's green corn turns card by card into the farm's yellow corn between z 72 and 112.
3. The team near `FARM_MARK` (or 12 s without the stragglers): `complete_chapter(1, true)`. Everybody plays on until every
   peer has read the level.
4. `SeamlessCut`: last picture over the world, levels swapped, everybody in the same place of the team with the same look and speed, the
   sky turned to the new way, the wind loops going on. If a peer is slow, the still picture darkens after 0.7 s.
5. The cow: the corn breaks behind the team before the cut, she growls behind them 1.6 s after it.
6. `cp2_0` is saved 5 s later, so that its message does not give the cut away.

There are no bikes to carry over: the cow has broken them all before the field.

**Still there:** the 0.6 s is the farm being built, about 0.4 s of it `FarmHunters._bake` (the farmer's navigation, baked on the
main thread). Baked ahead into a resource, or in a thread, the held picture would be about 0.2 s.
