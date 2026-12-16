# Map audit (2026-12-16, branch fix/map-bounds)

**Кратко по-русски.** Найдены: дыра в земле на стыке берега реки и степи (главы 1), выход пешком в пустую степь на
сотни метров, возможность зайти в реку и в канал фермы, и второй игрок появлялся внутри щитка на ферме (глава 5).
Всё это закрыто общим правилом из `MAP_RULES.md`.

Method: reading the level code, and `tests/test_map_levels.gd` (every level built headless with real physics).

## Ranked findings

| # | Level | Where (x, z) | Problem | Status |
|---|---|---|---|---|
| 1 | n1_station, ch1_steppe | x 14..140, z 0..12 | **Hole**: the riverside stretch ends in a diagonal cut; walking south from the steppe fell out of the world (the ray grid found about 600 empty samples in the first, looser outline) | Fixed: the wall runs round the hole |
| 2 | n1, ch1, n2, n3, ch2, farm | everywhere | Ground runs hundreds of metres past the play area; nothing stopped walking there (n2: ground 2600 x 1300 m) | Fixed: outline per level |
| 3 | n1, ch1 | riverside river, surface y -4.14, bed -6 | Water has no collision; a body walked in and stood on the bed | Fixed: water zone |
| 4 | farm (ch5) | canal z 628..652, floor -4.5 | 4.5 m deep with vertical banks: no way out | Fixed: water zone |
| 5 | farm (ch5) | spawn (11.8, -3) | Player 2 spawned inside the fuse box (found by the check) | Fixed: `SPAWN_CH5` x 13 -> 11 |
| 6 | n1_station | creek z -1336..-1330, 3 m deep | Already returned by the story script, only while the story runs | Water zone added with the same return point |
| 7 | all | - | No rescue for a body wedged or inside geometry | Fixed: stuck detector |
| 8 | all | - | Fall rescue only at y -50 (about 3 s of falling), players and vehicles only on their own peer | Fixed: host, y -12 |

## Looked at, no change

- **Meshes without collision** are decoration by design: roads, floor mats, signs, corn and sunflowers, tree crowns,
  the water surfaces, the village backdrop houses in n2 (x 1850..2000, outside the walls).
- **Collision without a mesh**: the old edge walls of n3, ch3 and n4 and the riverside `-colonly` bounds. They stay;
  the new wall is outside or beside them.
- **Gaps in `wall_x` / `wall_z`**: every gap found in the code is a doorway with a door, a window with a pane (n3
  shop), a deliberate crawl or boost gap (ch3 fence), the farm yard gate, or an open shed front. The farm
  gatehouse and machinery shed have no door on purpose. No building that should be closed was found open.
- **Farm cellar pit and coal chute** (ch4): holes in the yard floor that lead to the cellar; intended.
- **Canal of ch3**: has ramps down and up, part of the route; left walkable.
- **Narrow gaps** under 0.6 m (`MAPCHECK` lines of the check): furniture against walls and door jambs in n3, n4, n2,
  farm, ch2. The player capsule is 0.6 m wide, so it cannot enter them; a wedge there is covered by the stuck
  detector.
- **Steep slopes**: the n1 elm mound and the ch1 kurgan are cones; a walker slides back down, nothing traps.
- **Test labs** (`levels/test/`) are not game levels and are not checked.

## Not verified

- A walk through every level by hand: the check is geometric.
- Holes smaller than the 3 m ray grid, and holes in upper floors or cellars.
