class_name GiantRig
extends FarmerRig
## The body of the giant of chapter 2: the farmer's model one and a half times as big, moved by `GiantStride` instead of
## the baked clips. It smooths what the walk, the ceiling and the hands ask for, carries the lantern and tells where the
## one on his shoulder lies. Runs on every peer from what each of them sees.

## A foot came down here (the world): the sound of it belongs to whoever owns him.
signal stepped(at: Vector3, running: float)

const SCALE: float = 1.5
## To the top of the hat, upright and folded as low as he goes (measured: tests/test_farm_giant.gd).
const TALL: float = 3.2
const FOLDED: float = 1.78
## He keeps this much air between the hat and a ceiling.
const AIR: float = 0.08
const STOOP_RATE: float = 2.6
## On all fours and up again within so many seconds, about.
const CRAWL_RATE: float = 3.2
const HAT: float = 0.2
const LANTERN_DROP: float = 0.26
## Set down it stands beside his hand: so far outwards and ahead of it, its middle so high.
const LANTERN_DOWN: Vector3 = Vector3(0.3, 0.17, -0.12)
## The lantern's light; held up to a face it shines brighter.
const LIGHT: float = 2.0
## How far it reaches (metres), hanging and held up.
const LIGHT_REACH: Vector2 = Vector2(11.0, 17.0)
## The glass of the lantern: how it glows, its colour burning and out.
const GLASS_GLOW: float = 2.5
const GLASS_LIT: Color = Color(1.0, 0.72, 0.36)
const GLASS_DEAD: Color = Color(0.09, 0.08, 0.07)
## So far to each side his head turns (radians).
const HEAD_TURN: float = 1.1
## His body is lifted onto a step in one tick: what is seen of him goes up and down evenly, this share of the way a second (the
## second number for each metre a second he goes), never further off than LAGS (metres). Further than PUT he was put somewhere.
const FOLLOWS: Vector2 = Vector2(5.0, 1.8)
const LAGS: float = 0.5
const PUT: float = 0.9
## The ground is felt this far above and below his floor (metres); stairs are so steep (metres up for each metre on).
const FEELS_UP: float = 0.75
const FEELS_DOWN: float = 0.9
const STAIRS: float = 0.5

var stride: GiantStride
var carry: float = 0.0
var reach: float = 0.0
## Where the hands go (the world) while `reach` is above 0.
var reach_to: Vector3 = Vector3.ZERO
var one_hand: bool = false
## 0 to 1: the left hand is round a throat at `choke_at` (the world), and how far it is open and how hard it presses.
var choke: float = 0.0
var choke_at: Vector3 = Vector3.ZERO
var choke_open: float = 0.0
var choke_squeeze: float = 0.0
## 0 to 1: the lantern is held up.
var show_light: float = 0.0
## How bright the lantern is while it hangs.
var lantern_light: float = LIGHT
## 0 to 1: nothing of his hunch is left.
var upright: float = 0.0
## 0 to 1: he sits. His back bent forward by so much (radians). 0 to 1: the lantern is turned down till it is out.
var sit: float = 0.0
var bow: float = 0.0
var lantern_out: float = 0.0
## A point he looks at, or INF for straight ahead.
var look_at: Vector3 = Vector3.INF
var effort: float = 0.0
var lantern: Node3D
## He goes on hands and knees.
var on_all_fours: bool = false
## Down there he has set his lantern on the ground; else he goes without a light (the holes).
var sets_light_down: bool = false
## He pushes his lantern along through the holes: whoever is ahead of him sees the light come.
var keeps_light: bool = false

## This machine only: his figure is drawn so far behind where he is (metres; a scare in the soft mode).
var stands_back: float = 0.0

var _model: Node3D
## Part of his body -> its own mesh, while he wears the thin one.
var _full: Dictionary[MeshInstance3D, Mesh] = {}
var _stoop: float = 0.0
## The body whose feet feel the ground, and the height he is shown at (world).
var _walker: CollisionObject3D
var _shown_at: float = NAN
var _was_at: float = NAN
var _climb: float = 0.0
var _glass_out: float = 0.0


func setup(model: Node3D) -> void:
	super.setup(model)
	_model = model
	if _player != null:
		_player.stop()
	stride = GiantStride.new()
	stride.name = "Stride"
	_skeleton.add_child(stride)
	stride.foot_down.connect(_on_foot_down)


## He has the world's ground under him: steps and stairs, each foot for itself.
func walk_on_ground(walker: CollisionObject3D) -> void:
	_walker = walker
	stride.ground = _ground_under


## The height of what a foot at this point of the world would stand on; his own floor where there is nothing near it.
func _ground_under(point: Vector3) -> float:
	var level: float = _walker.global_position.y
	var from: Vector3 = Vector3(point.x, level + FEELS_UP, point.z)
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (FEELS_UP + FEELS_DOWN), 1, [_walker.get_rid()])
	ray.hit_from_inside = true
	var hit: Dictionary = _walker.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.5:
		return level
	return (hit["position"] as Vector3).y


func _climb_evenly(delta: float, speed: float) -> void:
	var now: float = _walker.global_position.y
	if is_nan(_shown_at) or absf(now - _was_at) > PUT:
		_shown_at = now
		_climb = 0.0
	var before: float = _shown_at
	_was_at = now
	_shown_at = clampf(lerpf(_shown_at, now, 1.0 - exp(-(FOLLOWS.x + FOLLOWS.y * speed) * delta)), now - LAGS, now + LAGS)
	if speed > 0.2:
		_climb = lerpf(_climb, absf(_shown_at - before) / (speed * delta), 1.0 - exp(-4.0 * delta))
	stride.steep = smoothstep(0.15, STAIRS, _climb)
	_model.position.y = _shown_at - now
	_model.position.z = stands_back


## For a body without a world of its own (the man with the sack).
func update(speed: float, _wants_lean: bool) -> void:
	drive(get_physics_process_delta_time(), speed, INF)


## Each physics tick: his ground speed (m/s) and the free height above his floor.
func drive(delta: float, speed: float, clearance: float) -> void:
	var wanted: float = stoop_for(clearance)
	# Down quickly, up again slowly: he never straightens up into a lintel.
	_stoop = move_toward(_stoop, wanted, STOOP_RATE * (1.0 if wanted > _stoop else 0.45) * delta)
	stride.speed = speed / SCALE
	if _walker != null:
		_climb_evenly(delta, speed)
	# Sitting he has room enough over him.
	stride.stoop = _stoop * (1.0 - sit)
	stride.sit = sit
	stride.bow = bow
	stride.crawl = move_toward(stride.crawl, 1.0 if on_all_fours else 0.0, CRAWL_RATE * delta)
	stride.peer = move_toward(stride.peer, 1.0 if sets_light_down else 0.0, CRAWL_RATE * delta)
	stride.carry = carry
	stride.reach = reach
	stride.one_hand = one_hand
	stride.upright = upright
	stride.show_light = show_light
	stride.choke = choke
	stride.choke_open = choke_open
	stride.choke_squeeze = choke_squeeze
	if choke > 0.0:
		stride.choke_at = _into_model(choke_at)
	stride.effort = move_toward(stride.effort, effort, delta * 0.5)
	if reach > 0.0:
		stride.reach_at = _into_model(reach_to)
	var yaw: float = 0.0
	var pitch: float = 0.0
	if look_at.is_finite():
		var to: Vector3 = _into_model(look_at) - stride.head_out
		yaw = clampf(atan2(to.x, to.z), -HEAD_TURN, HEAD_TURN)
		pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.5)
	stride.look_yaw = lerpf(stride.look_yaw, yaw, 1.0 - exp(-6.0 * delta))
	stride.look_pitch = lerpf(stride.look_pitch, pitch, 1.0 - exp(-6.0 * delta))


## How far he folds to pass under something at this height.
static func stoop_for(clearance: float) -> float:
	return clampf(inverse_lerp(TALL + AIR, FOLDED + AIR, clearance), 0.0, 1.0)


func stoop() -> float:
	return _stoop


## 0 to 1: how far down he is on all fours.
func crawl() -> float:
	return stride.crawl


## The middle of his hips, in the space of the node the model stands in.
func hips() -> Vector3:
	return _model.transform * stride.hips_out


## Thin, bent and jerky, or as he was.
func set_gaunt(on: bool) -> void:
	stride.gaunt = 1.0 if on else 0.0
	if on == not _full.is_empty():
		return
	if on:
		for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			_full[part] = part.mesh
			part.mesh = GauntMesh.of(part, _skeleton)
		return
	for part: MeshInstance3D in _full:
		part.mesh = _full[part]
	_full.clear()


## The collision body does not follow the pose, and the walk is slowed by `stoop()`: nothing of the old lean is left.
func is_leaning() -> bool:
	return false


func top_height(_floor_y: float) -> float:
	return (stride.head_out.y + HAT) * SCALE


## The middle of somebody on his left shoulder, in the space of the node the model stands in (-Z forward).
func shoulder() -> Vector3:
	return _model.transform * stride.seat_out


## A hand in the same space: 0 left, 1 right.
func hand(side: int) -> Vector3:
	return _model.transform * stride.hand_out[side]


## The joint of his left arm, how far from it a throat in his hand can be, and where it is now.
func arm_root() -> Vector3:
	return _model.transform * stride.arm_out


func arm_length() -> float:
	return stride.throat_reach() * SCALE


func throat() -> Vector3:
	return _model.transform * stride.throat_out


func wrist() -> Vector3:
	return _model.transform * stride.wrist_out


## He stands as usual, his lantern burns.
func rest_body() -> void:
	sit = 0.0
	bow = 0.0
	lantern_out = 0.0


## Both hands are his own again.
func rest_hands() -> void:
	carry = 0.0
	reach = 0.0
	choke = 0.0
	choke_open = 0.0
	choke_squeeze = 0.0
	upright = 0.0
	show_light = 0.0
	one_hand = false


func face() -> Vector3:
	return _model.transform * stride.head_out


## What is seen of him stands so far beside his own place (his own space, level); on this machine only.
func stand_aside(by: Vector3) -> void:
	_model.position.x = by.x
	_model.position.z = by.z


func _into_model(point: Vector3) -> Vector3:
	return _skeleton.global_transform.affine_inverse() * point


func _process(_delta: float) -> void:
	if lantern == null or stride == null:
		return
	# In the holes he goes without a light.
	lantern.visible = stride.crawl < 0.5 or sets_light_down or keeps_light
	# It hangs from the hand and swings with the steps.
	var beat: float = TAU * stride.phase
	var swing: float = clampf(stride.speed / 3.0, 0.0, 1.0) * 0.4
	var light: OmniLight3D = lantern.get_node(^"Light") as OmniLight3D
	light.light_energy = lantern_light * lerpf(1.0, 1.9, stride.show_light) * (1.0 - lantern_out)
	light.visible = lantern_out < 1.0
	_dim_glass()
	light.omni_range = lerpf(LIGHT_REACH.x, LIGHT_REACH.y, stride.show_light)
	var hang: Basis = Basis(Vector3.RIGHT, sin(beat * 2.0) * swing) * Basis(Vector3.BACK, cos(beat) * swing * 0.6)
	lantern.transform = Transform3D(hang, hand(GiantStride.RIGHT) + hang * Vector3.DOWN * LANTERN_DROP)
	if (sets_light_down or keeps_light) and stride.crawl > 0.0:
		var palm: Vector3 = hand(GiantStride.RIGHT)
		var ground: Vector3 = Vector3(palm.x + LANTERN_DOWN.x, LANTERN_DOWN.y, palm.z + LANTERN_DOWN.z)
		lantern.transform = lantern.transform.interpolate_with(Transform3D(Basis.IDENTITY, ground), stride.crawl)


## The glass is as bright as its flame.
func _dim_glass() -> void:
	if is_equal_approx(_glass_out, lantern_out):
		return
	_glass_out = lantern_out
	var glow: StandardMaterial3D = ((lantern as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	glow.emission_energy_multiplier = GLASS_GLOW * (1.0 - lantern_out)
	glow.albedo_color = GLASS_LIT.lerp(GLASS_DEAD, lantern_out)


func _on_foot_down(side: int) -> void:
	var out: float = 1.0 if side == GiantStride.LEFT else -1.0
	stepped.emit(_skeleton.global_transform * Vector3(out * 0.1, 0.0, 0.5), stride.run_share())
