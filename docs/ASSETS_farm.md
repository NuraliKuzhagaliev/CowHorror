# CowHorror — Chapter 2 "FARM": `env_farm.glb` + `env_farm_gore.glb` (v3, dead farm)

> **Map set v15 (2026-12-22):** the models in `assets/farm/models` are the ones of v15 (`env_farm`, `env_farm_gore`, `env_farm_dreams`: tunnels, crawl gap, dreams). The layout below describes v3; for what the game uses now see `docs/chapters/ch2_farmstead.md`.

> **Map set v25 (2026-12-29)**, what is new and how the game uses it (coordinates of Godot):
> - **Upstairs** the big room is two, with a breach between them: the nursery (x 60 to 66, z -38.4 to -32) and the wife's room (x 66 to 72), both
>   with furniture that opens (`Openables` finds it by name). More furniture, rugs, curtains and cobwebs everywhere (`farm_house25_*`).
> - **Old photographs:** materials `mat_farm_photo_01` to `_12`, pictures `assets/farm/photos/photo_01.png` to `photo_12.png` (placeholders; 4:3,
>   192x144 is enough). Replace a file and the picture changes wherever it hangs (`HouseDress`): 1 wedding, 2 the family by the house, 3 the
>   child with a calf, 4 the farmer with a cow, 5 the wife, 6 the child on a chair, 7 the farmer, 8 the house, 9 the family at table, 10 the
>   child on a swing, 11 a cow, 12 the family with their faces scratched out.
> - **Tables:** 19 marks `crawl_under_*`, the middle of a table on the floor, scale = half the table and the room under it (`TableCrawl`).
> - **Basement of the slaughterhouse:** tools on a board, a rail with hooks, and a place to hang a body across from the cages:
>   `marker_arman_hang` (2 m over the floor, where the wrists are), `marker_arman_hook`, `marker_friend_body` (the floor under it).
> - The sackcloth in the barn (`marker_friend_sacking`, `prop_friend_sacking_empty`) is empty; the game takes it out and lays its own (`FarmSack`).
> - Lamps on all maps are tubes and bulbs now; what hangs apart from its light goes dark with it (`LampGlass`).

- `assets/farm/models/env_farm.glb` — the location: structures, furniture, gameplay objects and markers.
- `assets/farm/models/env_farm_gore.glb` — **a separate gore layer**: blood, meat chunks, bones, cow skulls, carcasses on hooks, the dead dog and calf. Add it as a child of the farm scene when you need it. Skip it for playtests so the map stays light. It uses the same coordinates as the main file, so it sits on top of it without any offset.
- Demo scene: `godot/demo_farm.tscn`. It loads both files and starts the camera at the spawn in the corn. Hang the scene root on `cowhorror_setup.gd`.
- **No text anywhere on the map**: no newspapers, no wall writing, no tally marks. The monster is now called **It**, and the marker names follow that (`it_*`).

Axes: Blender (X, Y, Z) maps to Godot (X, Z, −Y), so north is −Z in Godot. All coordinates below are in Blender metres.

## Layout (my own, not the sketch)

The yard is 140 × 110 m, surrounded by corn taller than a person, all the way to the edge of the map. Nothing else is around: no trees, no tree belts.

| Where | What it is | Gameplay |
|---|---|---|
| Centre | ruined two-storey house with a cellar | keys (bedroom), battery (cellar); breaches in the walls, hole in the floor |
| West | barn with cages, hayloft, cowshed | cages for captured players; spare wheel (hayloft); fan belt (cowshed) |
| East | garage with the pickup, padlocked gate | repair the pickup, exit off-road |
| North | **slaughterhouse** (X 80..92, Y 88..97) with a locked basement, rusted silo (112, 92), rotten combine (38, 93), haystacks | **jack** is on the workbench in the slaughterhouse; hiding places in the silo, under the combine, behind the stacks |
| Fence | 8 collapsed sections plus the hole in the south (main entry from the corn) | you can step out into the corn, but beyond the safe zone It catches you |

The routes loop around the buildings, so you can always shake the farmer by circling the house, the cowshed or the haystacks. The trip from the north (jack) and from the west (wheel, belt) to the pickup always crosses the open centre of the yard.

## House: dead and ruined

- **Entrance.** From outside it looks like there is only one: the east door off the porch. The back door is boarded up.
- **Ways out through holes:**
  - breaches west (pantry), south (living room) and east (bathroom), each with a rubble ramp;
  - holes inside between rooms;
  - a hole in the floor of the 2nd floor down into the pantry, with a collapsed roof above it.
- **Nothing is in its place:** furniture overturned, drawers on the floor, shelves rotten and collapsed.
  - On the walls: brick patches in the gaps of fallen plaster, and peeled wallpaper strips hanging off the walls (3D).
  - Rugs, curtains, dishes and anything that felt cosy are gone.
- **Jars are now 3D:** dirty glass with murky meat inside, or broken with the meat spilled out. There are not many of them, on rotten shelves in the pantry, the cellar and the kitchen.
- The farmer sleeps on a mattress by the stove in the kitchen. His bedroom has an iron bed and a wardrobe you can hide in. The "altar" of skulls is now in the gore layer; the candles stay in the main file.

## Cowshed and the "heads"

- **9 carcasses** `cow_carcass_01..09`.
  - They lie down and rot, with meat still on them: torn sides, ribs, entrails, hide in tatters.
  - Two are almost bare bones, two are almost whole.
  - Most stalls are empty. One carcass has spilled into the aisle, and players have to walk past it.
- **Heads** are separate child objects, `cow_carcass_NN_head`:
  - the origin is at the neck, the snout points along local +X;
  - the default pose is lying on the floor.
- **The effect:**
  - when a player enters `zone_cowshed_heads` (a box; the node's scale = its half-extents), all heads turn toward the player over 0.3–0.5 s, hold the look for 1–2 s, then go back;
  - store the original rotation in `_ready()`;
  - `trigger_cowshed_heads` is at the entrance.
- Collision for the carcasses: `farm_cowshed_carcasses-colonly`.

## Slaughterhouse and the locked basement

- **Slaughterhouse.**
  - Brick, with a wide doorway to the south (one door leaf torn off) and a roof with a hole.
  - Inside: a hook rail, a steel table, a scalding vat, a workbench with the **jack** (`item_jack`, `prop_jack`), chains, and a drain in the floor.
  - Crows on the roof: `marker_crow_01..03` (noise while you look for the jack).
- **Basement door.**
  - `farm_basement_door` is steel, with collision, so it is **locked**. It is wrapped in a chain with a padlock: `prop_basement_padlock`, marker `marker_basement_door`.
  - You cannot get in until the story allows it.
- **Basement** (floor Z −3.0, X 78.5..93.5, Y 83..97.5), damp and rotten:
  - wet concrete, puddles, drains, rusty pipes, columns, a hook rail;
  - steel tables, a vat of sludge, a chair with straps, a barred cell (`cage_basement_door`);
  - **4 wall chains with shackles**: `marker_basement_captive_01..04`;
  - spawn points `marker_basement_spawn_01..04` (where the farmer throws everyone he has caught);
  - **ventilation grate** `farm_basement_vent_grate-colonly` + `marker_basement_vent`: a possible escape route if the script needs one.
- **Stairs and lights:**
  - the stairs `farm_basement_stairs` + ramp `farm_basement_stairs_ramp-colonly` are walkable;
  - lights `light_d_basement_flicker`, `light_d_basement_2`, `light_d_basement_3_flicker`.
- The blood, meat on the hooks and on the tables, the bones and the jars are in the gore layer.

## Zones and It

- `zone_farm_safe` — the yard plus ~12 m, including the spawn. Safe.
- `zone_it_warning` — the yard plus ~24 m.
- **Idea for the code:**
  - outside `zone_farm_safe`, the corn starts rustling;
  - outside `zone_it_warning`, It comes out of the nearest `it_corn_spawn_01..10` and kills;
  - while the pickup is driving away, the zones are off.
- Its patrol around the fence: `it_fence_patrol_01..08`.

## Items (5)

| Item | Marker / object | Where |
|---|---|---|
| Battery | `item_battery` | cellar of the house, table |
| Spare wheel | `item_spare_wheel-col` + `item_spare_wheel_spot` | hayloft |
| Jack | `item_jack` + `prop_jack` | **slaughterhouse**, workbench |
| Fan belt | `item_fanbelt` + `prop_fanbelt` | cowshed, workbench |
| Keys | `item_keyring` | key rack by the bedroom door, 2nd floor |

## Hiding places (12)

| Where | Markers |
|---|---|
| House | `hide_bedroom_wardrobe`, `hide_under_stairs`, `hide_pantry`, `hide_closet`, `hide_ruined_room` |
| West buildings and garage | `hide_hayloft`, `hide_cowshed_stall`, `hide_barn_sacks`, `hide_garage_shelf` |
| North | `hide_silo` (inside the silo), `hide_combine`, `hide_haystack` |

Removed (along with the vegetable garden, greenhouse, chicken coop, well and outhouse): `hide_greenhouse`, `hide_outhouse`, `hide_coop`, `marker_chickens`, `marker_well`.

## Lights (14)

- **House:** `light_d_house_kitchen`, `light_d_house_cellar_flicker`, `light_d_house_porch_flicker`, `light_d_house_altar_flicker`.
- **West and garage:** `light_d_barn_flicker`, `light_d_cowshed_14`, `light_d_cowshed_30_flicker`, `light_d_garage`, `light_d_garage_gate_flicker`.
- **Slaughterhouse and basement:** `light_d_slaughter_flicker` and the three basement lights.
- **Yard:** `light_s_farm_yard`.

## Checked in Godot 4.7.2

- **Import:** both files import without errors; the demo with the gore layer loads.
- **Markers:** 69 of 73 have a floor under them. The other 4 are intentional: keys on the wall, wheel, cellar hatch, hole in the floor.
- **House:**
  - breaches, holes between rooms, the drop into the pantry, both staircases and the cellar all work;
  - the back door is closed.
- **North:**
  - you can walk into the slaughterhouse and the silo, and through the fence gaps;
  - the basement door is locked; the basement stairs are walkable (checked by ray).
- **Map edge:** no rays escape (0 of 48).

About 121k triangles in the main file. The gore layer is a separate file of ~1.5 MB.
