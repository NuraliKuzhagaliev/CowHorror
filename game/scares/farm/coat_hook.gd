class_name CoatHook
extends Node3D
## A long coat and a straw hat hang in the corridor upstairs, over an old chest: twice somebody goes by them, and they are a coat and a hat. Later
## the farmer comes by there on his round, sees that nobody is about, and hangs himself up in their place. What tells of him: he whistled and does not any
## more, and the coat breathes. The host hangs him up only when he has come there on his own feet and nobody sees it; every peer shows him.
## Under that ceiling he cannot stand upright, so it is a smaller likeness that hangs there while he himself is out of sight in the same place.

enum Step { COAT, HANGS, REACHES }

const COAT_MODEL: PackedScene = preload("res://assets/models/farmer/coat_on_hook.glb")
## The floor under the hook, on the north wall of the corridor; the coat looks to +Z, into it.
const FLOOR: Vector3 = Vector3(60.6, 3.6, -41.1)
## The size of coat and likeness: the hat stays under the ceiling.
const SIZE: float = 1.2
## The chest under it is as high as the hem: there are no feet to be seen, and no gap where feet are missing.
const CHEST: Vector3 = Vector3(1.15, 0.5, 0.52)
const HANG_HIGH: float = -0.08
## Off the hook he comes at them: so far from the wall at most, no nearer to their eyes than this, bent so far (radians), within so many seconds.
const COMES_OUT: float = 2.1
const KEEPS_OFF: float = 0.66
const BENDS: float = 0.2
const FACE_OVER_BONE: float = 0.1
## His face in the likeness's own space; he comes down till it hangs so far over their eyes (the long coat hides his knees).
const FACE: Vector3 = Vector3(0.0, 2.02, 0.1)
const OVER_THEM: float = -0.05
const DOWN_AT_MOST: float = 0.85
const COMES_FOR: float = 0.5
const COMES_AFTER: float = 0.12
## The corridor on both sides of it (along it, across it from the wall).
const CORRIDOR: Vector2 = Vector2(5.0, 2.9)
## Somebody is before it; has gone by.
const BEFORE_IT: float = 0.9
const GONE_BY: float = 3.0
## He is on his round this near (metres), on this floor, and sees his coat.
const HE_IS_NEAR: float = 7.0
const HANGS_AT: float = 1.6
const FLOOR_APART: float = 1.2
## Nobody is this near when he does it.
const NOBODY_WITHIN: float = 9.0
## Whoever has gone by so far (metres along) with his back to it; whoever stands before it so near and looks so long.
const BEHIND: Vector2 = Vector2(0.9, 2.6)
const STARES_WITHIN: float = 1.9
const STARES_FOR: float = 1.6
## Where he himself is, unseen, while the likeness hangs there, and when he has come down from it.
const STANDS_IN: float = 0.35
const STEPS_OUT: float = 1.25
const BREATH_DB: float = -10.0

var farmer: FarmsteadFarmer
var step: Step = Step.COAT

var _coat: Node3D
var _likeness: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _head_bone: int = -1
var _face: ScareFace
var _breath: AudioStreamPlayer3D
var _waited: float = 0.0
var _stared: float = 0.0
## Host: somebody was his and it might not be: he is a coat until they have all gone on.
var _lets_be: bool = false


static func create(level: Node3D, who: FarmsteadFarmer) -> CoatHook:
	var made: CoatHook = CoatHook.new()
	made.name = "CoatHook"
	made.farmer = who
	level.add_child(made)
	made.global_position = FLOOR
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(_send_state)
	_coat = PsxMaterial.spawn(COAT_MODEL, SIZE)
	_coat.position.y = HANG_HIGH
	add_child(_coat)
	_likeness = PsxMaterial.spawn(Farmer.FARMER_MODEL, SIZE)
	_likeness.position.y = HANG_HIGH
	ScareFace.dress(_likeness)
	PsxMaterial.apply_to(_likeness)
	_likeness.visible = false
	add_child(_likeness)
	_face = ScareFace.of(_likeness)
	_skeleton = _likeness.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	_head_bone = _skeleton.find_bone("head")
	_player = _likeness.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	_player.get_animation(&"farmer_as_coat").loop_mode = Animation.LOOP_LINEAR
	_build_chest()
	_breath = AudioStreamPlayer3D.new()
	_breath.stream = FarmScareSounds.loop("coat_breath")
	_breath.unit_size = 2.0
	_breath.max_distance = 6.0
	_breath.bus = AudioMix.SCARE
	_breath.position = Vector3(0.0, 1.9, 0.1)
	add_child(_breath)


func _build_chest() -> void:
	var wood: Color = Color(0.21, 0.15, 0.1)
	var chest: Node3D = Node3D.new()
	chest.name = "Chest"
	add_child(chest)
	FarmThings.box(chest, Vector3(CHEST.x, CHEST.y - 0.06, CHEST.z), Vector3(0.0, (CHEST.y - 0.06) / 2.0, 0.0), wood)
	FarmThings.box(chest, Vector3(CHEST.x + 0.06, 0.06, CHEST.z + 0.05), Vector3(0.0, CHEST.y - 0.03, 0.0), wood.lightened(0.06))
	for x: float in [-0.4, 0.4]:
		FarmThings.box(chest, Vector3(0.05, CHEST.y - 0.05, 0.02), Vector3(x, (CHEST.y - 0.05) / 2.0, CHEST.z / 2.0), wood.darkened(0.5))
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var block: BoxShape3D = BoxShape3D.new()
	block.size = CHEST
	shape.shape = block
	shape.position.y = CHEST.y / 2.0
	body.add_child(shape)
	chest.add_child(body)
	# He steps over it.
	farmer.add_collision_exception_with(body)
	# The board on the wall with its two pegs.
	FarmThings.box(self, Vector3(0.9, 0.3, 0.03), Vector3(0.0, 1.95, -0.302), wood)
	for x: float in [-0.2, 0.2]:
		FarmThings.box(self, Vector3(0.03, 0.03, 0.12), Vector3(x, 2.07, -0.24), wood)


func face_point() -> Vector3:
	return to_global(Vector3(0.0, HANG_HIGH, 0.0) + FACE * SIZE)


func is_on() -> bool:
	return step != Step.COAT


# ---- the host --------------------------------------------------------------------------------------------------------------

## x along the corridor from the hook, INF for whoever is not in it.
func along(feet: Vector3) -> float:
	var at: Vector3 = feet - global_position
	if absf(at.y) > FLOOR_APART or at.z < -0.4 or at.z > CORRIDOR.y or absf(at.x) > CORRIDOR.x:
		return INF
	return at.x


## He is up here on his round, after nobody, and neither he nor the coat is seen.
func may_hang(team: Array[Player]) -> bool:
	if step != Step.COAT or not farmer.is_active or farmer.stand.is_on() or farmer.state != Zorka.State.PATROL:
		return false
	var off: Vector3 = farmer.global_position - global_position
	return absf(off.y) < FLOOR_APART and Vector2(off.x, off.z).length() < HE_IS_NEAR and is_unseen(team)


func is_unseen(team: Array[Player]) -> bool:
	return not team.any(func(player: Player) -> bool:
		return player.global_position.distance_to(global_position) < NOBODY_WITHIN \
			or InSight.sees(player, farmer.global_position + Vector3.UP * 1.6, 40.0, 0.2) or InSight.sees(player, face_point(), 40.0, 0.2))


## The last steps he walks up to it himself.
func walk_up() -> void:
	var before: Vector3 = global_position + Vector3(0.0, 0.0, 1.0)
	if ((farmer.global_position - before) * Vector3(1.0, 0.0, 1.0)).length() <= HANGS_AT:
		farmer.drop_errand()
		_waited = 0.0
		_stared = 0.0
		_lets_be = false
		_apply_step.rpc(Step.HANGS)
	else:
		farmer.check_cage(before, 2.0)


## Host, while he hangs there: whoever has passed him with his back to him, or stands and stares.
func who_is_his(team: Array[Player], delta: float) -> Player:
	_waited += delta
	if _lets_be:
		_lets_be = team.any(func(player: Player) -> bool: return absf(along(player.global_position)) < GONE_BY)
		return null
	var stares: bool = false
	for player: Player in team:
		var x: float = along(player.global_position)
		if not is_finite(x) or not player.has_free_hands():
			continue
		var eyes: Transform3D = player.view_transform()
		var ahead: float = (-eyes.basis.z).dot((face_point() - eyes.origin).normalized())
		if absf(x) >= BEHIND.x and absf(x) <= BEHIND.y and ahead < 0.05:
			return player
		if ahead > 0.85 and eyes.origin.distance_to(face_point()) < STARES_WITHIN:
			stares = true
			_stared += delta
			if _stared >= STARES_FOR:
				return player
	if not stares:
		_stared = 0.0
	return null


## Host: not now. A stare that has been counted, or a back that was turned to him, does not come due later.
func let_be() -> void:
	_lets_be = true
	_stared = 0.0


func has_waited(seconds: float) -> bool:
	return _waited >= seconds


## Host: he is down, a step before the wall. When the level goes, he may be gone before this is.
func step_down() -> void:
	if not is_inside_tree() or not farmer.is_inside_tree():
		return
	farmer.global_position = Vector3(global_position.x, farmer.global_position.y, global_position.z + STEPS_OUT)
	farmer.reset_physics_interpolation()


func stop() -> void:
	if is_inside_tree() and multiplayer.is_server() and step != Step.COAT:
		_apply_step.rpc(Step.COAT)
		step_down()


# ---- every peer ------------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_step(to: Step) -> void:
	show_step(to)


func show_step(to: Step) -> void:
	if to < Step.COAT or to > Step.REACHES:
		return
	step = to
	_coat.visible = step == Step.COAT
	_likeness.visible = step != Step.COAT
	farmer.is_kept_hidden = step != Step.COAT
	farmer.visible = step == Step.COAT and farmer.state != Zorka.State.BACKSTAGE
	_breath.stop()
	_face.rest()
	match step:
		Step.COAT:
			_likeness.transform = Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.UP * HANG_HIGH)
			farmer.stand.give_back(self)
		Step.HANGS:
			farmer.stand.take(self, wish)
			farmer.stand.seat = global_position + Vector3(0.0, 0.0, STANDS_IN)
			farmer.stand.faces = Vector3.BACK
			_player.play(&"farmer_as_coat")
			_breath.volume_db = BREATH_DB + FarmScareSounds.soft_db()
			_breath.play()
		Step.REACHES:
			_player.play(&"farmer_off_hook", 0.05)


## Every peer, by the card's clock: his mouth opens, and he comes off the wall towards these eyes, in the soft mode not so near.
func reach_for(eyes: Vector3, clock: float) -> void:
	_face.scream(clampf(clock / COMES_AFTER, 0.0, 1.0))
	var share: float = clampf((clock - COMES_AFTER) / COMES_FOR, 0.0, 1.0)
	share = 1.0 - (1.0 - share) * (1.0 - share)
	var to: Vector3 = to_local(eyes) * Vector3(1.0, 0.0, 1.0)
	_likeness.rotation = Vector3(BENDS * share, atan2(to.x, to.z) * share, 0.0)
	# His head is held where it is to be, whatever his back and his neck do in the clip.
	var out: float = clampf(to.length() - ScareKit.stand_off(KEEPS_OFF), 0.0, COMES_OUT)
	var head: Vector3 = _likeness.basis * (_likeness.global_transform.affine_inverse() * _head())
	var there: Vector3 = to.normalized() * out - head
	there.y = clampf(to_local(eyes).y + OVER_THEM - head.y, -DOWN_AT_MOST, 0.0)
	_likeness.position = (Vector3.UP * HANG_HIGH).lerp(there, share)


func _head() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin


func likeness_face() -> Vector3:
	return _head() + Vector3.UP * FACE_OVER_BONE + _likeness.global_basis.z.normalized() * 0.12


## `FarmsteadFarmer._pose_body`: his lantern is out.
func wish(pose: FarmerPose) -> void:
	pose.wants_dark = 1.0
	pose.wants_bow = 0.4


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and step == Step.HANGS:
		_apply_step.rpc_id(peer, step)
