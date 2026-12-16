class_name FarmLayout
extends RefCounted
## Where things stand in the farm level (chapters 4 and 5 share it). Metres, Z grows to the south,
## the same frame as levels/barn_east: the barn is x -14..14, z -30..0 and its far-end doorway is
## the south end (z = 0). Every module of the farm builds from these numbers, so they must not move.
## Changing one means changing every user of it (grep the name first).

# ---- chapter starts ----
## Chapter 4 starts inside the barn at the north (front doors, shut in chapter 3).
const SPAWN_CH4: Vector3 = Vector3(0.0, 0.5, -26.0)
## Chapter 5 continues in the same world; the team stands at the fuse box door of the barn office.
## Players after the first stand along this step (the fuse room is 8 m wide; x grows into the wall).
const SPAWN_STEP_CH5: Vector3 = Vector3(-1.2, 0.0, 0.0)
const SPAWN_CH5: Vector3 = Vector3(11.0, 0.5, -3.0)

# ---- compound ----
const FENCE_X: float = 60.0
const FENCE_Z_NORTH: float = -60.0
const FENCE_Z_SOUTH: float = 50.0
## The electric gate (P14) in the south fence and the gatehouse beside it.
const GATE_CENTRE: Vector3 = Vector3(0.0, 0.0, 50.0)
const GATE_WIDTH: float = 5.0
const GATEHOUSE_CENTRE: Vector3 = Vector3(9.0, 0.0, 46.0)

# ---- the barn (built by FarmBarn from levels/barn_east) ----
const BARN_MIN: Vector3 = Vector3(-14.0, 0.0, -30.0)
const BARN_MAX: Vector3 = Vector3(14.0, 5.0, 0.0)
## The feed-kitchen hatch in the east wall: the way out of the barn at CP4.2 (part 4A).
const HATCH: Vector3 = Vector3(14.0, 0.0, -9.0)
const FUSE_BOX: Vector3 = Vector3(12.0, 1.4, -2.0)

# ---- the farmhouse, with the cellar under it ----
const HOUSE_MIN: Vector3 = Vector3(24.0, 0.0, -54.0)
const HOUSE_MAX: Vector3 = Vector3(44.0, 4.0, -30.0)
const HOUSE_FRONT_DOOR: Vector3 = Vector3(34.0, 0.0, -30.0)
## The back window of part 4B; a crate or a boost reaches it.
const HOUSE_BACK_WINDOW: Vector3 = Vector3(34.0, 1.0, -54.0)
const CELLAR_FLOOR_Y: float = -4.0
const CELLAR_STAIRS_TOP: Vector3 = Vector3(28.0, 0.0, -36.0)
const CELLAR_STAIRS_BOTTOM: Vector3 = Vector3(28.0, -4.0, -42.0)

# ---- sheds and yard things ----
const GENERATOR_SHED: Vector3 = Vector3(-46.0, 0.0, -4.0)
const MACHINERY_SHED: Vector3 = Vector3(-46.0, 0.0, -30.0)
const WATER_TOWER: Vector3 = Vector3(-24.0, 0.0, 22.0)
const SILO: Vector3 = Vector3(24.0, 0.0, 22.0)
const FEEDING_BELL: Vector3 = Vector3(0.0, 0.0, 12.0)
## Bekov's police car (dead battery, chapter 5 car) and Kremen's truck on blocks.
const POLICE_CAR: Vector3 = Vector3(14.0, 0.0, 18.0)
const KREMEN_TRUCK: Vector3 = Vector3(-14.0, 0.0, 20.0)

# ---- the escape (chapter 5) ----
## The farm road runs straight south from the gate to the canal bridge.
const ROAD_START: Vector3 = Vector3(0.0, 0.0, 56.0)
const BRIDGE_CENTRE: Vector3 = Vector3(0.0, 0.0, 640.0)
const ROAD_WIDTH: float = 6.0
