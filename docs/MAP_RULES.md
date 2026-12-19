# Map rules: a level cannot be broken by walking

**Кратко по-русски.** У каждого уровня есть файл `bounds.tres`: контур карты (точки на виде сверху). По нему
строятся невидимые стены. Если игрок, машина или предмет всё же оказался за стеной, под картой или в глубокой воде,
хост возвращает его на последнее безопасное место. Для новой карты достаточно нарисовать новый контур и запустить
проверку.

## Adding a level (or a final map)

1. Make `levels/<name>/bounds.tres` (`MapBoundsConfig`): `outline` = corners of the drawn map as (x, z), seen from
   above, with some slack. It can be edited in the Godot inspector.
2. At the end of the level's `_ready()`: `MapBounds.add_to(self, preload("res://levels/<name>/bounds.tres"))`.
   For a level that is only a `.tscn`, add a `Node3D` with `game/world/bounds/map_bounds.gd` and set `config`.
3. Add the level to `Main.LEVELS` and run the check:

```
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gselect=test_map_levels.gd -gexit
```

The check builds every level and fails on: no bounds; a spawn point outside the walls or inside geometry; an
interactable, item, vehicle, checkpoint or monster marker outside the walls; an open wall ring or a wall sticking
into the map; a hole in the ground (a ray from 2.5 m finds nothing, on a 3 m grid). It also prints narrow gaps
between fixed boxes (`MAPCHECK` lines). A hole smaller than the 3 m grid can slip through.

## The edge of a real map (the owner's rule, 2026-12-16)

**Коротко:** невидимая стена стоит только там, где человек объективно уходит за карту. Он в неё упирается и не идёт
дальше. Возврат на место («там ничего нет») в обычной игре не должен срабатывать никогда: это только страховка.

- The edge is collision (a wall the body stops at), placed where the drawn map really ends. Never a teleport.
- `bounds.tres` is the safety net outside those walls. Its outline encloses every wall, road and path with room to
  spare, and `edge_warning = 0` when the walls come before it.
- Water, pits and cracks get a wall or a plug, not a return. A place one visibly falls from gets neither: one dies there
  (`deadly`, `lethal_fall`, see `docs/MAP_EDGES.md`).
- Passages the story uses (a bridge, a door, a gap in a fence) must stay open: a wall across one is a bug.
- Every new or extended map gets a walk test with `WalkFlood` (`game/world/bounds/walk_flood.gd`): it walks the
  level on foot from the spawn, fails on any way out, and checks that the story's places are reachable. See
  `tests/test_riverside_road.gd`. To find where the problems are: run `tools/maps/find_leaks.tscn` headless.
- Limits of the walk: 0.5 m grid, no jumping, no vehicles.

## Rules

| Rule | Value | Where to change it |
|---|---|---|
| Invisible wall: inner face on the outline, 4 m thick outwards, from `kill_y - 2` to 60 m, layer 1 | | `wall_thickness`, `wall_top`, `margin` |
| Kill height | -12 m | `kill_y` |
| A fall that kills (0 = off) and places that kill | riverside: 5 m | `lethal_fall`, `deadly` |
| Edge hint: the screen darkens and "There is nothing out there" | from 8 m | `edge_warning` (0 = off) |
| Deep water: feet deeper than 0.3 m under the surface go back to the shore | per zone | `water` (`MapWaterZone`) |
| Stuck: inside solid geometry for 2 s | | `MapBounds.EMBEDDED_SECONDS` |
| Stuck: pushing a movement key, not moving, and boxed in (all 8 directions) or over nothing | 4 s | `stuck_seconds` |

- **The host decides.** Every peer builds the same walls; only the host teleports (through `Player.respawn`). An
  owner tells the host "I am pushing", because the host cannot see the keys.
- **Never judged:** dead, hidden, riding (the vehicle is judged instead), climbing, during a cutscene, for 2 s after
  a return, and for 1 s after the level appears. The players cannot be carried by each other in this game.
- **Safe spot:** remembered every few metres while the body stands on fixed level ground, dry, at least 1.5 m from
  the wall. With none yet: the level's `spawn_point`.
- **Vehicles** come back empty (riders stand beside them). A head-on hit on the map wall pushes back at 20 % speed
  and never counts as a crash.
- **Items** come back to where they last lay still, else where the level put them.
- **Water** is a return zone, not swimming: there is no swim animation or control, a blocker would need a new
  collision line for every shore of every future map, and a zone works with any terrain mesh.
- Walls only mark the outer edge. A new gap **inside** a map (between two buildings, into a closed house) is closed
  with ordinary collision.

## Conventions taken from other games

Common practice in open and semi-open games, described in our own words (no code or assets copied):

- **Invisible walls set well back from the interesting area**, so most players never touch one; a visual cue comes
  first (darkening, a line of text) so the wall does not read as a bug.
- **A gentle push-back** for vehicles at the edge instead of a crash.
- **Out-of-bounds return**: games often give a short warning and then put the player back inside. We warn by the
  darkening and return at once, because with walls in place being outside already means something went wrong.
- **Last safe ground**: the game remembers the last place the player stood firmly and respawns there after a fall or
  a plunge into deep water, not at a far checkpoint.
- **A kill plane under the map** as the final net. The older `VOID_Y = -50` checks in the player, vehicle and item
  code stay as a second net.

## TODO (needs the final maps)

- Draw final outlines; replace the graybox outlines.
- Visible reasons for each edge (fences, cliffs, thick forest, fog) so the wall is rarely met.
- Water zones for any new lake, canal or river (rectangles only; a polygon shape if a shore needs it).
- Real banks at the riverside end cut (z = 0); today the wall runs round it.
- Collision for final art meshes, then re-run the check; check gaps under 0.6 m around real props.
- Holes inside buildings and upper floors are not scanned (the ray sees only the lowest surface below 2.5 m).
- Ch3 and farm canals: decide whether the water art makes them deep.
