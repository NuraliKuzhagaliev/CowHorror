class_name BedGuest
extends Node3D
## Somebody rides along (docs/SCARES.md, S16). In the bed of the truck lies an old tarpaulin, rolled up over something; whoever looks at it long enough
## sees that it breathes. At the gate the farmer counts them with his finger, and then he points once more, past them: at the tarpaulin. It moves.
## Asel, tag 0406; her finger is at her lips. Then the cow has him, and she is gone under it again. When they drive the tarpaulin lies flat, and on
## it her tag. Nobody is startled here: it is told. Every peer sees it by the clock of `FarmFinaleShow`; nothing of the finale waits for it.

const NODE_NAME: String = "BedGuest"
## In the truck's sprung body: where she lies, on the floor of the bed by the tail gate.
const LIES: Vector3 = Vector3(0.08, 0.76, 2.1)
const NUMBER: String = "0406"
## The cloth: how much of it, in so many squares, how high over her and how high when there is nothing under it.
const CLOTH: Vector2 = Vector2(1.08, 0.98)
const SQUARES: Vector2i = Vector2i(12, 10)
const LUMP: float = 0.36
## With her up it lies round her hips.
const DOWN_TO: float = 0.42
const FLAT: float = 0.012
const BREATHES: float = 0.05
const BREATH_SECONDS: float = 3.4
## `FarmFinaleShow.clock`: after his last finger at them he points at it for so long; so soon it moves, so soon she is up; so long she stays.
const POINTS_FOR: float = 0.95
const STIRS_AFTER: float = 0.12
const UP_AFTER: float = 0.3
const RISES_FOR: float = 0.32
const DUCKS_AT: float = 0.6
const DUCKS_FOR: float = 0.4
## Since the team drives off (`gone_for`): she is no longer under it.
const GONE_AT: float = 0.9
const SINKS_FOR: float = 0.5
const UNDER: float = 1.0
## Kneeling up, and what little light there is on her face.
const KNEELS: float = 0.36
const SHOWS: float = 0.55
## Up she kneels so far behind the middle of the cloth. Whoever leans against the tail gate has her beside them: to their eyes she comes up further in.
const KNEELS_AT: float = 0.1
const FURTHER_IN: float = 0.5
const BY_THE_TAIL: float = 2.0
## Her face over the place where she kneels, and before it.
const FACE_HIGH: float = 0.72
const FACE_AHEAD: float = 0.16

var asel: Asel
## 0 under the cloth, 1 up.
var risen: float = 0.0
## 1 with her under it, 0 flat.
var filled: float = 1.0

var _truck: PickupTruck
var _finale: FarmFinale
var _kit: ScareKit
var _cloth: MeshInstance3D
var _tag: Node3D
var _light: OmniLight3D
var _clock: float = 0.0
var _shape: Vector2 = Vector2(-1.0, -1.0)
var _has_stirred: bool = false
var _is_up: bool = false


static func create(truck: PickupTruck, finale: FarmFinale, girl: Asel, kit: ScareKit, cloth: Material) -> BedGuest:
	var made: BedGuest = BedGuest.new()
	made.name = NODE_NAME
	made.asel = girl
	made._truck = truck
	made._finale = finale
	made._kit = kit
	made.position = LIES
	truck.body.sprung.add_child(made)
	made._cloth.material_override = cloth
	return made


static func of(truck: Node) -> BedGuest:
	var pickup: PickupTruck = truck as PickupTruck
	return pickup.body.sprung.get_node_or_null(NODE_NAME) as BedGuest if pickup != null else null


func _init() -> void:
	_cloth = MeshInstance3D.new()
	_cloth.name = "Cloth"
	add_child(_cloth)
	_tag = Node3D.new()
	_tag.name = "Tag"
	_tag.position = Vector3(-0.12, FLAT + 0.035, -0.22)
	_tag.rotation = Vector3(-PI / 2.0 + 0.06, 0.35, 0.0)
	_tag.scale = Vector3.ONE * 1.8
	_tag.visible = false
	add_child(_tag)
	var plate: MeshInstance3D = FarmThings.box(_tag, EarTag.PLATE, Vector3.ZERO, EarTag.PLASTIC[EarTag.Colour.YELLOW])
	FarmThings.written(plate, NUMBER, Vector3(0.0, -0.006, EarTag.PLATE.z * 0.5 + 0.0012), Vector2(EarTag.PLATE.x, EarTag.PLATE.y * 0.62), EarTag.INK)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.86, 0.88, 1.0)
	_light.omni_range = 1.1
	_light.visible = false
	add_child(_light)
	_drape(LUMP, 1.0)


## Where the farmer points after them; INF when he does not.
func pointed_at(clock: float, counted_until: float) -> Vector3:
	return global_position + Vector3.UP * 0.35 if clock >= counted_until and clock < minf(counted_until + POINTS_FOR, -0.1) else Vector3.INF


func _process(delta: float) -> void:
	_clock += delta
	var show: FarmFinaleShow = _finale.show if is_instance_valid(_finale) else null
	if show == null:
		_rest()
		return
	var until: float = show.counted_until()
	var clock: float = show.clock
	if clock < until + STIRS_AFTER:
		_rest()
		return
	if not _has_stirred:
		_has_stirred = true
		if clock < 0.0:
			_rustle(-3.0)
	var up_at: float = until + UP_AFTER
	risen = smoothstep(up_at, up_at + RISES_FOR, clock) * (1.0 - smoothstep(DUCKS_AT, DUCKS_AT + DUCKS_FOR, clock))
	filled = 1.0 - smoothstep(GONE_AT, GONE_AT + SINKS_FOR, show.gone_for)
	_cloth.scale.y = 1.0
	var stirs: float = sin(clock * 21.0) * 0.03 * (1.0 - smoothstep(up_at, up_at + 0.2, clock))
	_drape(lerpf(lerpf(LUMP, DOWN_TO, risen) + stirs, FLAT, 1.0 - filled), filled)
	_tag.visible = filled <= 0.02
	_show_her(risen)


## Nobody has pointed at anything: it lies there and breathes.
func _rest() -> void:
	if _is_up:
		_show_her(0.0)
	_has_stirred = false
	risen = 0.0
	filled = 1.0
	_tag.visible = false
	_drape(LUMP, 1.0)
	_cloth.scale.y = 1.0 + sin(_clock * TAU / BREATH_SECONDS) * BREATHES


func _show_her(share: float) -> void:
	if share <= 0.02:
		if _is_up:
			_is_up = false
			_light.visible = false
			asel.vanish()
			if _has_stirred:
				_rustle(-6.0)
		return
	if not _is_up:
		_is_up = true
		asel.appear(_her_place(share), &"asel_hush")
		asel.face.put(ScareFace.HAIR, 1.0)
		asel.face.put(ScareFace.WIDE, 0.6)
	asel.global_transform = _her_place(share)
	_light.visible = true
	_light.light_energy = SHOWS * share
	_light.global_position = asel.face_point() + asel.global_basis * Vector3(0.12, 0.16, -0.42)


## Beside the tail gate, turned to whoever looks: every one of them has her eyes on themselves.
func _her_place(share: float) -> Transform3D:
	var kneels: Transform3D = _kneels_for(_truck.occupants.find(multiplayer.get_unique_id()))
	return global_transform.orthonormalized() * kneels.translated(Vector3.UP * (share - 1.0) * UNDER)


## Where she comes up for whoever sits there (from the cab, or on foot: turned to the cab).
func _kneels_for(seat: int) -> Transform3D:
	var at: Vector3 = Vector3(0.0, KNEELS, KNEELS_AT)
	if not TruckLayout.is_bed(seat):
		return Transform3D(Basis.IDENTITY, at)
	var sits: Vector3 = TruckLayout.SEATS[seat] - LIES
	if is_by_the_tail(seat):
		at.z -= FURTHER_IN
	return Transform3D(Basis(Vector3.UP, atan2(at.x - sits.x, at.z - sits.z)), at)


static func is_by_the_tail(seat: int) -> bool:
	return TruckLayout.is_bed(seat) and TruckLayout.SEATS[seat].z > BY_THE_TAIL


## Her face as whoever sits there will see it (the world).
func face_for(seat: int) -> Vector3:
	return global_transform.orthonormalized() * _kneels_for(seat) * Vector3(0.0, FACE_HIGH, -FACE_AHEAD)


func _rustle(volume_db: float) -> void:
	FarmScareSounds.hit(_kit, "tarp_stirs", global_position + Vector3.UP * 0.3, volume_db, 14.0)


## The cloth over a lump of this height; it lies in creases when nothing is under it.
func _drape(lump: float, full: float) -> void:
	var shape: Vector2 = Vector2(snappedf(lump, 0.002), snappedf(full, 0.02))
	if shape == _shape:
		return
	_shape = shape
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for x: int in SQUARES.x:
		for z: int in SQUARES.y:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var share: Vector2 = Vector2(x + corner.x, z + corner.y) / Vector2(SQUARES)
				tool.set_uv(share * 1.4)
				tool.add_vertex(_at(share, lump))
	tool.generate_normals()
	_cloth.mesh = tool.commit()


static func _at(share: Vector2, lump: float) -> Vector3:
	var from_middle: Vector2 = (share - Vector2(0.5, 0.5)) * 2.0
	var over_her: float = clampf(1.0 - pow(from_middle.length() / 0.98, 2.6), 0.0, 1.0)
	# A shoulder is higher than a hip.
	var body: float = 0.78 + 0.22 * sin(share.x * 5.2 + 0.4) * cos(share.y * 2.4)
	var creases: float = 0.022 * (sin(share.x * 17.0 + share.y * 6.0) + sin(share.y * 23.0 - share.x * 4.0) * 0.6)
	return Vector3(from_middle.x * CLOTH.x / 2.0, maxf(over_her * lump * body + creases * (0.35 + over_her), 0.004) + 0.01, from_middle.y * CLOTH.y / 2.0)
