class_name HisLight
extends Node3D
## What one sees of the farmer without seeing him (chapter 2). His lantern shines under a shut door, a red-orange line with
## the shadows of his two legs in it, and its light lies on the floor before one's shoes; when he walks overhead the dust
## sifts from the ceiling exactly where he steps, a board groans, and the bulb on its wire begins to turn.
## Every peer reckons it for its own eyes from what it already has: where he is, how he walks, which doors are shut.

const SHADER: Shader = preload("res://assets/shaders/door_light.gdshader")
## A door shows it with his lantern so near behind it and the eyes so near before it (metres).
const LANTERN_NEAR: float = 7.0
const EYES_NEAR: float = 9.0
## He is on the same floor when his lantern is no farther than this over or under the middle of the leaf.
const SAME_FLOOR: float = 2.0
const LEAF_HEIGHT: float = 2.0
## Legs nearer to the leaf than this stand in the light.
const LEGS_NEAR: float = 2.4
const LEG_APART: float = 0.17
## At most so many doors at once.
const DOORS: int = 4
const FAN_REACH: float = 1.0
const LINE_HEIGHT: float = 0.03
## A line is never thinner than a pixel of the 640x360 picture (its height for each metre from the eyes).
const PIXEL: float = 0.0045
const BRIGHT: float = 0.95
const FALLS_OFF: float = 0.3
## His step is overhead when his foot is so much higher than the eyes, and so near sideways.
const OVERHEAD: Vector2 = Vector2(0.4, 4.4)
const SIDEWAYS: float = 7.0
const CEILING: float = 5.0
const DUST_POWER: float = 0.75
const DUST_LATE: float = 0.12
const SIFT_DB: float = -14.0
const SIFT_REACH: float = 9.0
const GROAN_DB: float = -9.0
const GROAN_REACH: float = 14.0
## How far his step swings a bulb under it, and from how far (radians, metres); a slammed door does it too.
const KICK: float = 0.10
const KICK_REACH: float = 5.5
const SLAM_KICK: float = 0.12
const SLAM_REACH: float = 5.0
const BULBS: Array[String] = [
	"farm_house_bulb_cellar", "farm_house_bulb_kitchen", "farm_house_bulb_trophy", "farm_cowshed_bulb_14", "farm_cowshed_bulb_30",
	"farm_slaughter_bulb", "farm_basement_bulb", "farm_basement_bulb_arman",
]
## So many of his steps over somebody's head, one after the other, and somebody whispers it (once in a game).
const STEPS_TO_NOTICE: int = 3
const STEPS_APART: float = 3.0
const LINE_KEY: String = "L4_UPSTAIRS"

## Every peer: dust has fallen here (tests listen).
signal sifted(at: Vector3)

var farmer: FarmsteadFarmer

var _doors: Array[Door] = []
## Door -> the turn it had a moment ago, and how long it has not turned.
var _turns: Dictionary[Door, float] = {}
var _still: Dictionary[Door, float] = {}
var _was_open: Dictionary[Door, bool] = {}
var _lines: Array[MeshInstance3D] = []
var _fans: Array[MeshInstance3D] = []
var _narrator: StoryNarrator
var _steps: int = 0
## Host: whom he has walked over, how often in a row, and when last.
var _over: Dictionary[Player, Vector2] = {}
var _is_said: bool = false
var _time: float = 0.0


static func create(level: Node3D, of: FarmsteadFarmer, farm: Node3D, narrator: StoryNarrator) -> HisLight:
	var made: HisLight = HisLight.new()
	made.name = "HisLight"
	made.farmer = of
	made._narrator = narrator
	for called: String in BULBS:
		SwingLamp.hang(farm, called)
	level.add_child(made)
	return made


func _ready() -> void:
	for index: int in DOORS:
		_lines.append(_plate(false))
		_fans.append(_plate(true))
	farmer.rig().stepped.connect(_on_step)
	_find_doors.call_deferred()


func _plate(is_fan: bool) -> MeshInstance3D:
	var plate: MeshInstance3D = MeshInstance3D.new()
	plate.name = "Fan" if is_fan else "Line"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	plate.mesh = quad
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter(&"fan", is_fan)
	look.set_shader_parameter(&"reach", FAN_REACH)
	plate.material_override = look
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	plate.visible = false
	add_child(plate, true)
	return plate


func _find_doors() -> void:
	_doors.clear()
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if door != null and door.leaf == Door.Leaf.WOOD and get_parent().is_ancestor_of(door):
			_doors.append(door)


# ---- the light under a door ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	_mind_the_doors(delta)
	var shown: int = 0
	var lamp: OmniLight3D = lantern()
	if lamp != null and RoomLight.current != null:
		# Without shadows (the low setting) the walls hold his light by the room he is in.
		var room: int = RoomLight.current.number_at(lamp.global_position)
		RoomLight.mark(lamp, 0 if lamp.shadow_enabled else (room if room > 0 else RoomLight.OPEN_AIR))
	if camera != null and lamp != null:
		for door: Door in _doors:
			if shown < DOORS and is_instance_valid(door) and _show_under(door, lamp, camera.global_position, shown):
				shown += 1
	for index: int in range(shown, DOORS):
		_lines[index].visible = false
		_fans[index].visible = false


## The light of his lantern while he is about, or null.
func lantern() -> OmniLight3D:
	if not is_instance_valid(farmer) or not farmer.is_visible_in_tree() or not farmer.is_active:
		return null
	var held: Node3D = farmer.rig().lantern
	if held == null or not held.is_visible_in_tree():
		return null
	var light: OmniLight3D = held.get_node(^"Light") as OmniLight3D
	return light if light.light_energy > 0.05 else null


## A leaf that is being swung has no crack to shine through, and one that slams shut makes the bulbs near it swing.
func _mind_the_doors(delta: float) -> void:
	for door: Door in _doors:
		if not is_instance_valid(door):
			continue
		var turn: float = door.global_rotation.y
		var moved: float = absf(angle_difference(turn, _turns.get(door, turn)))
		_still[door] = 0.0 if moved > 0.0005 else float(_still.get(door, 1.0)) + delta
		if moved / maxf(delta, 0.0001) > Door.OPEN_ANGLE / Door.SLAM_SECONDS * 0.6 and door.is_open and not _was_open.get(door, true):
			kick_near(door.global_position + Vector3.UP * LEAF_HEIGHT, SLAM_KICK, SLAM_REACH)
		_was_open[door] = door.is_open
		_turns[door] = turn


## How strong his light is under this door for eyes at `eye`; 0 when there is none to see.
func strength_at(door: Door, light: OmniLight3D, eye: Vector3) -> float:
	if door.is_open or float(_still.get(door, 1.0)) < 0.05:
		return 0.0
	var behind: Vector3 = door.to_local(light.global_position)
	var before: Vector3 = door.to_local(eye)
	var leaf: AABB = leaf_of(door)
	var middle: Vector3 = leaf.get_center()
	if absf(behind.y - middle.y) > SAME_FLOOR or absf(before.y - middle.y) > SAME_FLOOR + 1.0:
		return 0.0
	if behind.z * before.z >= 0.0:
		return 0.0
	var way: float = Vector2(behind.x - middle.x, behind.z).length()
	if way > LANTERN_NEAR or Vector2(before.x - middle.x, before.z).length() > EYES_NEAR:
		return 0.0
	# From far aside hardly any of it comes through.
	var straight: float = absf(behind.z) / maxf(way, 0.05)
	return BRIGHT * light.light_energy / GiantRig.LIGHT / (1.0 + FALLS_OFF * way * way) * smoothstep(0.05, 0.5, straight)


## The leaf as its door sees it: x from the hinge, y from the floor.
static func leaf_of(door: Door) -> AABB:
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	var solid: CollisionShape3D = panel.get_node(^"CollisionShape3D") as CollisionShape3D
	var size: Vector3 = (solid.shape as BoxShape3D).size
	return AABB(panel.position + solid.position - size * 0.5, size)


func _show_under(door: Door, light: OmniLight3D, eye: Vector3, index: int) -> bool:
	var power: float = strength_at(door, light, eye)
	if power < 0.02:
		return false
	# The flame trembles.
	power *= 1.0 - 0.12 * (0.5 + 0.5 * (sin(_time * 7.9) * 0.6 + sin(_time * 19.3) * 0.4))
	var behind: Vector3 = door.to_local(light.global_position)
	var side: float = signf(door.to_local(eye).z)
	var legs: Vector2 = legs_under(door, behind)
	var leaf: AABB = leaf_of(door)
	var width: float = leaf.size.x
	var under: float = leaf.position.y
	var height: float = maxf(LINE_HEIGHT, PIXEL * eye.distance_to(door.global_position))
	var face: float = leaf.end.z if side > 0.0 else -leaf.position.z
	var out: Basis = door.global_basis.orthonormalized()
	_lines[index].global_transform = Transform3D(
		out * Basis(Vector3.RIGHT * width, Vector3.UP * height, Vector3.BACK),
		door.to_global(Vector3(leaf.get_center().x, under + height * 0.5, side * (face + 0.012))))
	# Flat on the floor, its near edge (the top of the picture) at the leaf.
	_fans[index].global_transform = Transform3D(
		out * Basis(Vector3.RIGHT * width, Vector3(0.0, 0.0, -side) * FAN_REACH, Vector3.UP * side),
		door.to_global(Vector3(leaf.get_center().x, under + 0.015, side * (face + FAN_REACH * 0.5))))
	for plate: MeshInstance3D in [_lines[index], _fans[index]] as Array[MeshInstance3D]:
		var look: ShaderMaterial = plate.material_override as ShaderMaterial
		look.set_shader_parameter(&"colour", light.light_color)
		look.set_shader_parameter(&"power", power)
		look.set_shader_parameter(&"width", width)
		look.set_shader_parameter(&"lamp", Vector2(behind.x - leaf.position.x, maxf(absf(behind.z), 0.25)))
		look.set_shader_parameter(&"legs", legs)
		plate.visible = true
	return true


## Where the shadows of his legs cross the crack (metres along the leaf from its hinge), -10 for one that throws none there. `behind` is
## where the lantern is, seen from the door.
func legs_under(door: Door, behind: Vector3) -> Vector2:
	var found: Vector2 = Vector2(-10.0, -10.0)
	var leaf: AABB = leaf_of(door)
	var aside: Vector3 = farmer.global_basis.x.normalized() * LEG_APART
	for index: int in 2:
		var foot: Vector3 = door.to_local(farmer.global_position + aside * (1.0 if index == 0 else -1.0))
		if foot.z * behind.z <= 0.0 or absf(foot.z) > LEGS_NEAR:
			continue
		# He holds the lantern beside him: the shadow falls from it past the leg onto the crack. A leg that is no nearer to the
		# door than the lantern still stands in the way of what the floor gives back.
		var crosses: float = foot.x
		if absf(behind.z) > absf(foot.z) + 0.12:
			crosses = behind.x + (foot.x - behind.x) * absf(behind.z) / (absf(behind.z) - absf(foot.z))
		crosses -= leaf.position.x
		if crosses > 0.0 and crosses < leaf.size.x:
			found[index] = crosses
	return found


# ---- overhead -----------------------------------------------------------------------------------------------

func _on_step(at: Vector3, running: float) -> void:
	if not is_inside_tree() or not farmer.is_visible_in_tree():
		return
	_steps += 1
	kick_near(at, KICK * (1.0 + 0.6 * running), KICK_REACH, true)
	if multiplayer.is_server():
		_mind_the_team(at)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var ceiling: Vector3 = ceiling_under(at, camera.global_position)
	if not ceiling.is_finite():
		return
	var dust: AirDust = AirDust.of(self)
	if dust != null:
		dust.fall(ceiling + Vector3.DOWN * 0.03, DUST_POWER * (1.0 + 0.5 * running))
	sifted.emit(ceiling)
	if _steps % 2 == 0:
		AiSfx.play_at(self, "board_groan", ceiling, GROAN_DB, GROAN_REACH)
	await get_tree().create_timer(DUST_LATE, false).timeout
	if is_inside_tree():
		AiSfx.play_at(self, "dust_sift", ceiling, SIFT_DB, SIFT_REACH)


## The point of the ceiling his foot came down on, for somebody under it whose eyes are at `eye`; INF when he does not walk
## over their head.
func ceiling_under(foot: Vector3, eye: Vector3) -> Vector3:
	if not is_overhead(foot, eye):
		return Vector3.INF
	var from: Vector3 = Vector3(foot.x, eye.y + 0.1, foot.z)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * CEILING, 1))
	if hit.is_empty() or (hit["position"] as Vector3).y > foot.y + 0.3:
		return Vector3.INF
	return hit["position"]


static func is_overhead(foot: Vector3, eye: Vector3) -> bool:
	var up: float = foot.y - eye.y
	return up >= OVERHEAD.x and up <= OVERHEAD.y and Vector2(foot.x - eye.x, foot.z - eye.z).length() <= SIDEWAYS


## Bulbs that hang near swing away from it: those under his foot, or any near a door that slams.
func kick_near(from: Vector3, push: float, reach: float, under_only: bool = false) -> void:
	for node: Node in get_tree().get_nodes_in_group(SwingLamp.GROUP):
		var lamp: SwingLamp = node as SwingLamp
		var top: Vector3 = lamp.top()
		if under_only and (top.y > from.y + 0.2 or from.y - top.y > 1.6):
			continue
		var way: Vector3 = top - from
		var far: float = Vector2(way.x, way.z).length()
		if far < reach:
			lamp.kick(push * (1.0 - far / reach), way)


## Host: whoever has him over their head for three steps says so, once.
func _mind_the_team(foot: Vector3) -> void:
	if _is_said or _narrator == null:
		return
	for player: Player in Graybox.players(get_tree()):
		if player.is_dead or not is_overhead(foot, player.global_position + Vector3.UP * 1.5):
			_over.erase(player)
			continue
		var before: Vector2 = _over.get(player, Vector2(0.0, -INF))
		var count: float = before.x + 1.0 if _time - before.y <= STEPS_APART else 1.0
		_over[player] = Vector2(count, _time)
		if int(count) >= STEPS_TO_NOTICE:
			_is_said = true
			_narrator.player_line(LINE_KEY, player.global_position)
			return
