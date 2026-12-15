# Character 5: Arman (yellow windbreaker)

Replaces the old `arman.glb` model of `ArmanNpc` (`game/npc/arman_npc.gd`). Files: `assets/models/characters/p5/`
(`char_p5.glb`, `tex_p5_body.png`, `tex_p5_dead.png`, `ASSETS.md` of the art pack). Shared `rig_human` (30 bones),
scale 1.764 m, PS1 look (`PsxMaterial`, nearest filter, both textures imported lossless without mipmaps).

| Where | What |
|---|---|
| Ride (N1 RIDE) | A `BikeModel` sibling that is visible puts him on the saddle (`bike_seat` bone on the saddle marker, same sink as the players): `bike_ride` moving, `bike_ride_talk` while a line is spoken (`talk_for`), `bike_idle` standing |
| Talk on foot | `talk_for()` plays `talk` from idle (the "Talk" prompt, station lines) |
| Walk to the tree (N1 TREE) | `walk_away()` plays `p5_walk_away` once (4.8 s), the mover walks 1.02 m/s for that time, then `walk` at 2.5 m/s |
| At the tree | `p5_at_tree` loops; he faces the way he walked, a trunk stands 0.8 m ahead (`N1Station._build_trunks`, visible 0.24 m cylinder + the poplar) |
| Last pose | `pose_dead_at_trunk(trunk, away)`: back to the trunk, clip `p5_dead` held, material variant `dead` on both meshes |

The glb has KHR_materials_variants (`alive`, `dead`); Godot 4.7 keeps only the first material, so `set_variant()` puts
`tex_p5_dead.png` on `p5_body` and `p5_head` as the base colour (the fallback of the art notes).

Not wired: no story scene shows his body yet (the chapter 1 find is the torn jacket and the camcorder, see
`docs/story/NEW_STORY_SPEC.md` 1.2). `pose_dead_at_trunk` is ready, tested and captured (`tools/capture_arman.tscn`).
Not used: `bike_mount`, `bike_dismount`, `idle_scared`, `caught`, hold clips, lockers.
