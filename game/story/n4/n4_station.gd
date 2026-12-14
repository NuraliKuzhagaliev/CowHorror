class_name N4Station
extends Node3D
## The ranger tower of chapter 4: the cabin (radio room with the PC, the CCTV monitor, the base radio, the walkie dock and the
## wall diagram; the kitchen with the kettle, food, bunk and the signal-pistol locker), the outhouse, the lookout tower, the
## four floodlights with their light pool and the light-fear zone, and the power (`TowerPower`) that feeds them
## (docs/story/NEW_STORY_SPEC.md 4.1, NEW_MECHANICS M17, M19). Built on every peer in `_ready()`; the story (host) drives it.
## The node must stand at the level's origin (the CCTV camera lives in a SubViewport, whose coordinates are the level's).

signal radio_used(player: Player)
signal coffee_used(player: Player)
signal monitor_used(player: Player)

const WALL: Color = Color(0.55, 0.5, 0.42)
const FLOOR: Color = Color(0.36, 0.3, 0.24)
const FURNITURE: Color = Color(0.4, 0.3, 0.2)
const METAL: Color = Color(0.28, 0.3, 0.32)
const SCREEN_ON: Color = Color(0.45, 0.8, 0.55)
const DATA_DIR: String = "res://game/items/data/"
const CCTV_CAMERA_AT: Vector3 = Vector3(0.0, 3.2, -257.6)
const CCTV_SIZE: Vector2i = Vector2i(192, 144)
## Layer 21 is not drawn by any normal camera: only the CCTV camera sees the silhouette.
const SILHOUETTE_LAYER: int = 1 << 20

var door: Door
var power: TowerPower
var zone: LightFearZone
var pool: LitArea
var pc: TapeScreen
var dock: WalkieDock
var locker: SearchSpot
var diagram: NoteSheet
var cctv_camera: Camera3D
var silhouette: Node3D
var kettle_steam: CPUParticles3D
var cabin_lamps: Array[OmniLight3D] = []
var bulbs: Array[MeshInstance3D] = []
var floods: Array[SpotLight3D] = []
var glows: Array[OmniLight3D] = []
var outhouse_door: Door
## True once the military call is done and the PC may send clips.
var upload_open: bool = false
## Items lying in the cabin (batteries, bottles, flares...), by node name.
var supplies: Array[WorldItem] = []

var pc_screen: MeshInstance3D
var _screen: MeshInstance3D
var _viewport: SubViewport
var _pan: Tween


func _ready() -> void:
	add_to_group(N4Forest.NAV_GROUP)
	_build_shell()
	_build_radio_room()
	_build_kitchen()
	_build_outhouse()
	_build_lookout()
	_build_floodlights()
	_build_power()
	_place_supplies()
	apply_power_look()


## True while the lights burn (the PC, the monitor and the radio work only then).
func is_powered() -> bool:
	return power != null and power.is_powered()


# ---- the cabin -------------------------------------------------------------------------------------

func _build_shell() -> void:
	var low: Vector2 = N4Rules.CABIN_MIN
	var high: Vector2 = N4Rules.CABIN_MAX
	var height: float = N4Rules.CABIN_HEIGHT
	Graybox.box(self, Vector3(12.4, 0.2, 8.4), Vector3(0.0, 0.0, (low.y + high.y) / 2.0), FLOOR).name = "CabinFloor"
	# South wall (the door side) has the 1 m gap; the others are whole.
	Graybox.wall_x(self, low.x, high.x, high.y, [Vector2(-0.5, 0.5)] as Array[Vector2], height, 0.3, WALL)
	Graybox.wall_x(self, low.x, high.x, low.y, [] as Array[Vector2], height, 0.3, WALL)
	Graybox.wall_z(self, low.y, high.y, low.x, [] as Array[Vector2], height, 0.3, WALL)
	Graybox.wall_z(self, low.y, high.y, high.x, [] as Array[Vector2], height, 0.3, WALL)
	# The partition between the radio room and the kitchen has a 1.5 m opening.
	Graybox.wall_z(self, low.y, high.y, 2.0, [Vector2(-263.0, -261.5)] as Array[Vector2], height, 0.2, WALL)
	Graybox.box(self, Vector3(12.8, 0.3, 8.8), Vector3(0.0, height + 0.15, (low.y + high.y) / 2.0), Color(0.25, 0.22, 0.2)).name = "CabinRoof"
	door = Graybox.door(self, "CabinDoor", Vector3(-0.5, 0.0, high.y), 0.0, false)
	door.breakable_by_monsters = false
	for lamp_at: Vector3 in [Vector3(-2.0, 2.7, -262.0), Vector3(4.0, 2.7, -262.0)]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.name = "CabinLamp%d" % cabin_lamps.size()
		lamp.position = lamp_at
		lamp.omni_range = 9.0
		lamp.light_energy = 1.4
		lamp.light_color = Color(1.0, 0.85, 0.6)
		add_child(lamp)
		cabin_lamps.append(lamp)
		# The bulb itself.
		bulbs.append(Graybox.visual(self, Vector3(0.3, 0.1, 0.3), lamp_at + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.9, 0.6), true))


func _build_radio_room() -> void:
	# The desk along the west wall: PC, CCTV monitor, walkie dock.
	Graybox.box(self, Vector3(1.0, 0.8, 5.0), Vector3(-5.3, 0.4, -262.0), FURNITURE).name = "Desk"
	_build_pc()
	_build_monitor()
	dock = WalkieDock.new()
	dock.name = "WalkieDock"
	dock.position = Vector3(-5.3, 0.8, -259.4)
	add_child(dock)
	Graybox.visual(self, Vector3(0.7, 0.12, 0.35), Vector3(-5.3, 0.86, -259.4), METAL)
	# The base radio on the north wall.
	var radio_use: Interactable = _prop("BaseRadio", Vector3(0.9, 0.5, 0.4), Vector3(-1.5, 1.05, -265.6), METAL, "N4_PROMPT_RADIO", 0.0)
	radio_use.interacted.connect(func(player: Player) -> void: radio_used.emit(player))
	Graybox.box(self, Vector3(1.4, 0.8, 0.5), Vector3(-1.5, 0.4, -265.6), FURNITURE).name = "RadioTable"
	Graybox.visual(self, Vector3(0.06, 1.2, 0.06), Vector3(-1.1, 1.8, -265.6), METAL)
	# The wall diagram of the line (read it: the panels, the time relays, the 2 s rule).
	diagram = NoteSheet.new()
	diagram.name = "WallDiagram"
	diagram.title_key = "N4_NOTE_LINE_TITLE"
	diagram.text_key = "N4_DOC_LINE"
	diagram.position = Vector3(-3.4, 1.7, -265.8)
	Graybox.add_parts(diagram, Vector3(1.2, 0.9, 0.05), Color(0.8, 0.78, 0.7))
	Graybox.add_interactable(diagram, "PROMPT_READ")
	add_child(diagram)
	Graybox.label(self, tr("N4_LABEL_DIAGRAM"), Vector3(-3.4, 2.4, -265.6), 24)


func _build_pc() -> void:
	pc = TapeScreen.new()
	pc.name = "ForestryPC"
	pc.mode = TapeScreen.Mode.UPLOAD_PC
	pc.power_check = is_powered
	pc.collision_layer = 1
	pc.position = Vector3(-5.3, 1.05, -263.3)
	Graybox.add_parts(pc, Vector3(0.5, 0.5, 0.5), Color(0.24, 0.25, 0.27))
	pc_screen = Graybox.visual(pc, Vector3(0.02, 0.3, 0.4), Vector3(0.26, 0.05, 0.0), Color(0.15, 0.3, 0.45), true)
	add_child(pc)


## The CCTV monitor: a real second camera above the door renders into the screen (a SubViewport texture).
func _build_monitor() -> void:
	var body: StaticBody3D = Graybox.box(self, Vector3(0.7, 0.6, 0.6), Vector3(-5.3, 1.1, -261.3), Color(0.2, 0.2, 0.22))
	body.name = "Monitor"
	var interactable: Interactable = Graybox.add_interactable(body, "N4_PROMPT_WATCH")
	interactable.interacted.connect(func(player: Player) -> void: monitor_used.emit(player))
	_viewport = SubViewport.new()
	_viewport.name = "CctvView"
	_viewport.size = CCTV_SIZE
	_viewport.own_world_3d = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	cctv_camera = Camera3D.new()
	cctv_camera.name = "CctvCamera"
	# Moved from _process, not from the physics tick: no interpolation for it.
	cctv_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cctv_camera.fov = 75.0
	cctv_camera.cull_mask = 1048575 | SILHOUETTE_LAYER
	_viewport.add_child(cctv_camera)
	cctv_camera.position = CCTV_CAMERA_AT
	cctv_camera.look_at_from_position(CCTV_CAMERA_AT, Vector3(0.0, 1.0, -250.0))
	_screen = MeshInstance3D.new()
	_screen.name = "Screen"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.56, 0.42)
	_screen.mesh = quad
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = _viewport.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen.material_override = material
	# The desk stands against the west wall: the screen faces east, into the room.
	_screen.position = Vector3(0.355, 0.0, 0.0)
	_screen.rotation.y = PI / 2.0
	body.add_child(_screen)
	# The silhouette: a black figure in front of the door camera, drawn only for it.
	silhouette = Node3D.new()
	silhouette.name = "Silhouette"
	silhouette.position = Vector3(0.0, 0.0, -255.3)
	silhouette.visible = false
	add_child(silhouette)
	for part: Array in [[Vector3(0.6, 0.9, 0.3), 1.15], [Vector3(0.26, 0.28, 0.26), 1.75], [Vector3(0.25, 0.8, 0.25), 0.4]]:
		var mesh: MeshInstance3D = Graybox.visual(silhouette, part[0] as Vector3, Vector3(0.0, float(part[1]), 0.0), Color(0.0, 0.0, 0.0), true)
		mesh.layers = SILHOUETTE_LAYER
	Graybox.label(self, tr("N4_LABEL_CCTV"), Vector3(-5.3, 1.65, -261.3), 20)


func _build_kitchen() -> void:
	# The east half: a table, a kettle, food, a bunk and the signal-pistol locker.
	Graybox.box(self, Vector3(1.4, 0.8, 2.6), Vector3(4.6, 0.4, -263.0), FURNITURE).name = "KitchenTable"
	var kettle: Interactable = _prop("Kettle", Vector3(0.28, 0.32, 0.28), Vector3(4.6, 0.96, -262.2), Color(0.55, 0.55, 0.58), "N4_PROMPT_COFFEE", 2.0)
	kettle.interacted.connect(func(player: Player) -> void: coffee_used.emit(player))
	kettle_steam = CPUParticles3D.new()
	kettle_steam.name = "Steam"
	kettle_steam.position = Vector3(4.6, 1.2, -262.2)
	kettle_steam.amount = 14
	kettle_steam.lifetime = 1.6
	kettle_steam.direction = Vector3.UP
	kettle_steam.spread = 12.0
	kettle_steam.initial_velocity_min = 0.25
	kettle_steam.initial_velocity_max = 0.45
	kettle_steam.gravity = Vector3.ZERO
	var puff: SphereMesh = SphereMesh.new()
	puff.radius = 0.05
	puff.height = 0.1
	puff.material = Graybox.material(Color(0.85, 0.85, 0.85))
	kettle_steam.mesh = puff
	add_child(kettle_steam)
	Graybox.visual(self, Vector3(0.3, 0.1, 0.3), Vector3(4.6, 0.85, -263.4), Color(0.7, 0.55, 0.3))
	Graybox.visual(self, Vector3(0.18, 0.12, 0.18), Vector3(4.9, 0.86, -263.9), Color(0.55, 0.2, 0.15))
	Graybox.box(self, Vector3(1.0, 0.5, 2.2), Vector3(5.2, 0.25, -264.9), Color(0.3, 0.3, 0.4)).name = "Bunk"
	Graybox.visual(self, Vector3(0.9, 0.12, 2.0), Vector3(5.2, 0.56, -264.9), Color(0.5, 0.45, 0.4))
	# The signal-pistol locker on the east wall: opens to the pistol and the flares of the team size.
	var players: int = _team()
	var names: Array[StringName] = [&"LockerPistol"]
	var pistol: WorldItem = Graybox.item(self, "LockerPistol", load(DATA_DIR + "flare_pistol.tres") as ItemData, Vector3(5.6, 1.2, -260.0))
	supplies.append(pistol)
	for index: int in N4Rules.locker_flares(players):
		var name_text: String = "LockerFlare%d" % index
		names.append(StringName(name_text))
		supplies.append(Graybox.item(self, name_text, load(DATA_DIR + "flare_round.tres") as ItemData, Vector3(5.6, 1.2, -260.0 + 0.1 * float(index))))
	locker = SearchSpot.build(self, "SignalLocker", Vector3(0.5, 1.8, 0.9), Vector3(5.6, 0.9, -259.7), Color(0.25, 0.3, 0.25), names)
	locker.prompt_key = "PROMPT_OPEN"
	locker.seconds = 0.4


func _build_outhouse() -> void:
	var at: Vector3 = N4Rules.OUTHOUSE
	var parts: Node3D = Node3D.new()
	parts.name = "Outhouse"
	parts.position = at
	add_child(parts)
	Graybox.wall_x(parts, -0.8, 0.8, 0.8, [Vector2(-0.4, 0.4)] as Array[Vector2], 2.3, 0.1, Color(0.4, 0.3, 0.2))
	Graybox.wall_x(parts, -0.8, 0.8, -0.8, [] as Array[Vector2], 2.3, 0.1, Color(0.4, 0.3, 0.2))
	Graybox.wall_z(parts, -0.8, 0.8, -0.8, [] as Array[Vector2], 2.3, 0.1, Color(0.4, 0.3, 0.2))
	Graybox.wall_z(parts, -0.8, 0.8, 0.8, [] as Array[Vector2], 2.3, 0.1, Color(0.4, 0.3, 0.2))
	Graybox.box(parts, Vector3(1.8, 0.1, 1.8), Vector3(0.0, 2.35, 0.0), Color(0.3, 0.22, 0.15))
	outhouse_door = Graybox.door(parts, "OuthouseDoor", Vector3(-0.4, 0.0, 0.8), 0.0, false)


## The lookout: a 4 x 4 m tower core, four stacked ramp flights up to a top cabin with the antenna (optional climb).
func _build_lookout() -> void:
	var base: Vector3 = N4Rules.LOOKOUT_BASE
	var tower: Node3D = Node3D.new()
	tower.name = "Lookout"
	tower.position = base
	add_child(tower)
	var rise: float = N4Rules.LOOKOUT_HEIGHT / 4.0
	Graybox.box(tower, Vector3(4.0, N4Rules.LOOKOUT_HEIGHT, 4.0), Vector3(0.0, N4Rules.LOOKOUT_HEIGHT / 2.0, 0.0), Color(0.3, 0.32, 0.3)).name = "Core"
	# Four flights of 14 m at 24 degrees, side by side in z: even flights climb away from the core, odd ones back to it.
	var run: float = 14.0
	var flight_length: float = sqrt(run * run + rise * rise)
	var angle: float = atan2(rise, run)
	for index: int in 4:
		var z: float = (float(index) - 1.5) * 2.4
		var low_y: float = rise * float(index)
		var ramp: StaticBody3D = Graybox.box(tower, Vector3(flight_length, 0.2, 2.0), Vector3(4.0 + run / 2.0, low_y + rise / 2.0, z), METAL)
		ramp.name = "Flight%d" % index
		ramp.rotation.z = angle if index % 2 == 0 else -angle
		# The landing at the end of this flight joins it to the next one (the last joins the top floor).
		var next_z: float = z + 2.4 if index < 3 else z
		var landing_x: float = 4.0 + run + 1.0 if index % 2 == 0 else 3.0
		Graybox.box(tower, Vector3(2.0, 0.2, 2.0 + (next_z - z)), Vector3(landing_x, low_y + rise, (z + next_z) / 2.0), METAL).name = "Landing%d" % index
	Graybox.box(tower, Vector3(5.0, 0.3, 5.0), Vector3(0.0, N4Rules.LOOKOUT_HEIGHT + 0.15, 0.0), METAL).name = "TopFloor"
	Graybox.box(tower, Vector3(4.4, 2.4, 4.4), Vector3(0.0, N4Rules.LOOKOUT_HEIGHT + 1.5, 0.0), WALL).name = "TopCabin"
	Graybox.visual(tower, Vector3(0.12, 6.0, 0.12), Vector3(1.6, N4Rules.LOOKOUT_HEIGHT + 5.2, 1.6), METAL)
	Graybox.visual(tower, Vector3(0.1, 0.1, 0.1), Vector3(1.6, N4Rules.LOOKOUT_HEIGHT + 8.3, 1.6), Color(1.0, 0.1, 0.1), true)


# ---- the light and the power ------------------------------------------------------------------------

func _build_floodlights() -> void:
	for spot: Vector3 in N4Rules.flood_positions():
		var pole: Node3D = Node3D.new()
		pole.name = "Flood%d" % floods.size()
		pole.position = spot
		add_child(pole)
		Graybox.box(pole, Vector3(0.25, 7.0, 0.25), Vector3(0.0, 3.5, 0.0), METAL)
		var light: SpotLight3D = SpotLight3D.new()
		light.name = "Lamp"
		light.position = Vector3(0.0, 7.0, 0.0)
		light.spot_range = 40.0
		light.spot_angle = 70.0
		light.spot_attenuation = 0.6
		light.light_energy = 22.0
		light.light_color = Color(1.0, 0.95, 0.8)
		pole.add_child(light)
		# Aimed outwards and down: away from the tower so the pool reaches 36 m.
		var outward: Vector3 = (spot - N4Rules.TOWER) * Vector3(1.0, 0.0, 1.0)
		light.look_at_from_position(pole.to_global(Vector3(0.0, 7.0, 0.0)), pole.to_global(Vector3(0.0, 7.0, 0.0)) + outward.normalized() * 20.0 + Vector3.DOWN * 9.0)
		Graybox.visual(pole, Vector3(0.6, 0.35, 0.3), Vector3(0.0, 7.1, 0.0), Color(1.0, 0.95, 0.7), true)
		# A soft glow around the lamp so the pool of light reads from far away in the fog.
		var glow: OmniLight3D = OmniLight3D.new()
		glow.name = "Glow"
		glow.position = Vector3(0.0, 6.5, 0.0)
		glow.omni_range = 22.0
		glow.light_energy = 1.6
		glow.light_color = Color(1.0, 0.95, 0.8)
		pole.add_child(glow)
		glows.append(glow)
		floods.append(light)


func _build_power() -> void:
	power = TowerPower.new()
	power.name = "Power"
	add_child(power)
	var lamps: Array[Light3D] = []
	for lamp: OmniLight3D in cabin_lamps:
		lamps.append(lamp)
	for flood: SpotLight3D in floods:
		lamps.append(flood)
	for glow: OmniLight3D in glows:
		lamps.append(glow)
	power.lamps = lamps
	pool = LitArea.new()
	pool.name = "LightPool"
	pool.position = N4Rules.TOWER + Vector3(0.0, 2.0, 0.0)
	pool.size = Vector3(N4Rules.POOL_SIZE, 6.0, N4Rules.POOL_SIZE)
	pool.lamps = lamps
	add_child(pool)
	zone = LightFearZone.new()
	zone.name = "LightZone"
	zone.position = N4Rules.TOWER
	zone.radius = N4Rules.ZONE_RADIUS
	add_child(zone)
	power.add_zone(zone)
	power.state_changed.connect(_on_power_changed)


func _on_power_changed(_state: int) -> void:
	apply_power_look()


## Every peer: the zone, the monitor and the PC follow the power (the lamps are `TowerPower`'s own).
func apply_power_look() -> void:
	var on: bool = is_powered()
	zone.active = on
	_screen.visible = on
	pc_screen.visible = on
	for bulb: MeshInstance3D in bulbs:
		bulb.visible = on
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_refresh_pc()


## Every peer: the PC accepts the upload only while the power is on and the story has opened the line.
func set_upload_open(open: bool) -> void:
	upload_open = open
	_refresh_pc()


func _refresh_pc() -> void:
	# The screen checks the power itself (`power_check`); the story only keeps it shut until the call is made.
	pc.process_mode = Node.PROCESS_MODE_INHERIT if upload_open else Node.PROCESS_MODE_DISABLED


## Every peer, from the story: the monitor's view pans (the camera motor), then settles on the door.
func pan_camera() -> void:
	if _pan != null:
		_pan.kill()
	_pan = create_tween()
	var yaw: float = cctv_camera.rotation.y
	_pan.tween_property(cctv_camera, "rotation:y", yaw - 0.45, 1.6).set_trans(Tween.TRANS_SINE)
	_pan.tween_property(cctv_camera, "rotation:y", yaw + 0.45, 2.4).set_trans(Tween.TRANS_SINE)
	_pan.tween_property(cctv_camera, "rotation:y", yaw, 1.6).set_trans(Tween.TRANS_SINE)


func show_silhouette(on: bool) -> void:
	silhouette.visible = on


# ---- supplies ---------------------------------------------------------------------------------------

## The batteries, bottles, firecrackers and hand flares of ResourcePlanner (chapter 4), on the shelf and the table.
func _place_supplies() -> void:
	var players: int = _team()
	var wanted: Array[Array] = [
		["battery", ResourcePlanner.batteries(N4Rules.CHAPTER, players)],
		["bottle", ResourcePlanner.bottles(N4Rules.CHAPTER)],
		["firecrackers", ResourcePlanner.firecrackers(N4Rules.CHAPTER, players)],
		["hand_flare", ResourcePlanner.hand_flares(N4Rules.CHAPTER)],
	]
	var slot: int = 0
	for entry: Array in wanted:
		var data: ItemData = load(DATA_DIR + String(entry[0]) + ".tres") as ItemData
		for index: int in int(entry[1]):
			var at: Vector3 = Vector3(3.6 + 0.35 * float(slot % 4), 0.95, -263.9 + 0.3 * float(slot / 4))
			supplies.append(Graybox.item(self, "Supply_%s_%d" % [entry[0], index], data, at))
			slot += 1


func _team() -> int:
	return clampi(maxi(Net.registry.entries.size(), 1), 1, 4)


# ---- helpers ----------------------------------------------------------------------------------------

## A solid box the player can use (E): returns its Interactable. `hold` > 0 makes it a hold.
func _prop(node_name: String, size: Vector3, at: Vector3, colour: Color, prompt: String, hold: float) -> Interactable:
	var body: StaticBody3D = Graybox.box(self, size, at, colour)
	body.name = node_name
	var interactable: Interactable = Graybox.add_interactable(body, prompt)
	if hold > 0.0:
		interactable.kind = Interactable.Kind.HOLD
		interactable.hold_seconds = hold
	return interactable
