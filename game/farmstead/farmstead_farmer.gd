class_name FarmsteadFarmer
extends FarmFarmer
## The farmer of chapter 2: three metres tall, with a lantern, whistling the tune of the tape. He sees and hears far, runs
## a little faster than anybody sprints and folds himself under ceilings, where he is slower. He is always somewhere on
## the farm: he never leaves the world and comes back elsewhere. When he loses somebody he walks from place to place
## looking for them and for the others. Whom he gets he carries to a cage (`FarmCarry`).

## Host: he has listened before this place and heard nobody.
signal visit_survived(spot: HideSpot)
## Host: he had stopped and lifted his lantern at this one, and has let it be.
signal near_miss(peer: int)
## Host: a noise here would have brought him, but his own work was louder.
signal deafened(at: Vector3)
## Host: he begins with a job of his day.
signal work_begun(job: FarmerDay.Job)

## Half as fast again as the farmer of the old chapters.
const PACE: float = 1.5
## With somebody on his shoulder: three times the old run.
const CARRY_SPEED: float = HURRY * 3.0
const LUNGE: float = 8.0
const LUNGE_RANGE: Vector2 = Vector2(1.6, 4.2)
## The lunge is a burst on the run, never a stop: a lunge that stood for its wind-up and its recovery let every runner
## get away and made him stand in the middle of a chase (owner's playtest, 2026-12-21; `tools/qa/farmer_chase.tscn`).
const LUNGE_BURST: float = 0.6
const LUNGE_EVERY: float = 2.5
## Out of sight in a chase he still knows where they ran for so long (he heard them, saw the door move).
const HUNCH_SECONDS: float = 1.5
const ARMS: float = 2.3
## Folded as low as he goes he moves at this share of his pace.
const FOLDED_PACE: float = 0.55
const SPEED_UP: float = 9.0
const TURN_WALKING: float = 3.0
const TURN_RUNNING: float = 8.0
const EYES_DARK: float = 28.0
const EYES_LIT: float = 55.0
const EYES_HALF: float = deg_to_rad(70.0)
## So near he notices anybody who is not crouched or hidden, also behind his back; somebody running from further off.
const FEELS: float = 4.0
const FEELS_RUNNING: float = 12.0
const HEARS_FROM: float = 6.0
const HEARING: float = 1.4
## Out of sight for so long: he stops running to where he saw them last and looks round.
const LOSES_AFTER: float = 5.0
## He looks in so many places near the last one, each for a moment.
const PLACES_TO_LOOK: int = 4
const LOOK_WITHIN: float = 26.0
const LOOK_SECONDS: float = 1.3
const SEARCH_LIMIT: float = 45.0
## Walking his round he heads for where people are so often, but to a place this far from them.
const DRAWN_TO_PEOPLE: float = 0.6
const NEAR_PEOPLE: Vector2 = Vector2(9.0, 34.0)
## From a cage he has just shut he goes at least this far.
const LEAVES_CAGE: float = 45.0
## He runs off for so long, and does not mind what rattles in there for a while.
const RUNS_OFF_SECONDS: float = 7.0
const DEAF_SECONDS: float = 16.0
const DEAF_WITHIN: float = 16.0
const CLEARANCE_AHEAD: Array[float] = [-0.35, 0.35, 0.9, 1.6, 2.4]
const CLEARANCE_FROM: float = 1.0
const CLEARANCE_TO: float = 3.4

const WHISTLE: AudioStream = preload("res://assets/audio/sfx/whistle.wav")
## The doors and breaches of this house are 1.1 m wide, its thresholds and stairs up to 0.4 m high.
const GIRTH: float = 0.44
## The model folds under a lintel by itself; the body that is stopped by walls never reaches up to one, or he would
## straighten up in front of a threshold and stand there for ever.
const TALL: float = 1.65
## What a shot can hit above that body: his chest, neck and head. It stops nobody.
const CHEST_GIRTH: float = 0.5
const MONSTER_LAYER: int = 1 << 3
const STEP_RISES: Array[float] = [0.22, 0.42, 0.62]
const STEP_AHEAD: float = 0.14
## What he steps on is as flat as a floor (the height of its normal); a lump no higher than the lowest step may be steeper.
const FLAT: float = 0.7
const FLAT_LUMP: float = 0.5
const WAY_ABOVE_GROUND: float = 0.2
## Nearer than usual: at the foot of the stairs he must not turn before he is round the post.
const WAY_POINT_REACH: float = 0.4
## Not a hand further in this time (seconds): he thinks of a new way from where he stands.
const STUCK_LOOK: float = 1.0
const STUCK_MOVE: float = 0.15
## A corner his way leads close round can hold him where he should slide past it. He gets on by less than this share of his
## speed for so long (seconds): then he steps off what touches him (so near, metres), so fast, for a moment.
const HELD_SHARE: float = 0.15
const HELD_AFTER: float = 0.2
const TOUCHES: float = 0.05
const STEPS_OFF_AT: float = 0.8
const STEPS_OFF_FOR: float = 0.15
## On all fours his body is only so high (the holes under the farm are 1.1 m).
const LOW: float = 0.8
const LOW_CLEARANCE_FROM: float = 0.55
## Within this of the place he stands and looks at what he came for, and he gives up getting there after so long.
const ERRAND_AT: float = 0.7
const ERRAND_LIMIT: float = 45.0
const GAUNT_WHISTLE: float = 2.5
## Before a hiding place: so near to where one steps out of it he stands; held up by a table he stands there, after a moment.
const VISIT_AT: float = 0.4
const HELD_UP_SPEED: float = 0.6
const VISIT_SETTLES: float = 0.4
const SETTLES: float = 2.5
## A place he looks at while searching lies this near to where one steps out of a hiding place.
const PLACE_NEAR: float = 1.9
## He does not come back to a place he has just listened at for so long, and goes at least so far from it.
const LETS_BE_SECONDS: float = 60.0
const CHASES: Array[State] = [State.CHASE, State.WINDUP, State.CHARGE, State.RECOVER]
## Whoever threw something at him is no further away than this.
const THROWN_FROM: float = 30.0
## What he may be at when something catches his eye.
const WONDERS: Array[State] = [State.PATROL, State.ALERT, State.INVESTIGATE, State.SEARCH]
## A noise from the one he is looking at says so much (a share of the meter); a near miss frightens by so much.
const GIVEN_AWAY: float = 0.35
const MISS_FRIGHT: float = 6.0
const NEARLY_BENDS: float = 0.25
const CREEP_SPEED: float = 0.9
const CREEPS: float = 1.5
## Crouched in the dark one is seen from this share of the usual distance.
const CROUCHED_SHARE: float = 0.5
const SHOULDERS_AFTER: float = 0.25
const LEAVES_PLACE: float = 18.0
## At his work: so near to the place he stops walking and settles on it, within this he begins, and at the latest then.
const WORK_FROM: float = 0.7
const WORK_AT: float = 0.12
const WORK_SETTLES: float = 1.6
## From job to job he walks so much faster than when he looks about for people.
const WORK_PACE: float = 1.35
## He gives up getting to a job after so long.
const WORK_LIMIT: float = 90.0
## Out of breath: whoever is not right before him he does not see for so long; so long he sits at home when he has lost
## somebody (after a peak the Director says how long).
const SPENT_SECONDS: float = 12.0
const REST_AFTER_LOST: float = 40.0
## A place this much higher or lower is on another floor.
const FLOOR_APART: float = 0.9
## Somebody up to so high over his feet, or down to so far under them, his arms get hold of: three metres tall he takes them
## off a cart or a pile by the ankles. A gallery and the next floor are higher.
const ARMS_UP: float = 2.4
const ARMS_DOWN: float = 1.5
## Whom he has let be within this of the same place before he takes for a post.
const SAME_PLACE: float = 1.0
## So many things that fall somewhere, one after the other within so long, he goes and looks at. Then he comes for the hand.
const LURES_BELIEVED: int = 3
const LURES_WITHIN: float = 90.0

## Takes people away; without it he kills like the farmer of the old chapters.
var carry: FarmCarry
var throat: FarmVoice
## func(peer: int) -> bool: true for a player he does not see.
var is_out_of_play: Callable = Callable()
## 0 to 1: bent down to somebody (FarmCarry).
var bend: float = 0.0

## The team size his numbers are tuned for now (living players, `DifficultyTable.pace_for`); 0 = not yet.
var team: int = 0
var _feels: float = FEELS
var _feels_running: float = FEELS_RUNNING
var _lunge_until: float = 0.0
var _follows_until: float = 0.0

## Door leaves that stand open and do not stop him.
var _passing: Dictionary[Door, bool] = {}
var _look_in: float = 0.0
var _looked_at: Vector3 = Vector3.INF
var _going_at: float = 0.0
var _went: bool = false
var _clear: float = CLEARANCE_TO
var _upper: AnimatableBody3D
var _upper_shape: CylinderShape3D
var _places: Array[Vector3] = []
var _looking_for: float = 0.0
var _deaf_until: float = 0.0
var _deaf_at: Vector3 = Vector3.INF
## The place he runs to at the end and stands still at, and what he looks at from there.
var _last_stand: Vector3 = Vector3.INF
var _last_look: Node3D
## Host: the story sends him after this one, wherever they are (`StoryCapture`).
var quarry: Player
## The low ways under the farm, from the level.
var crawls: Array[AABB] = []
## The engine works his map out in the background, on a busy computer for seconds after the farm is there. Until then he has
## no way to anywhere and stands; that is not being stuck, and what he was sent to do still holds.
var _waits_for_the_map: bool = false
## Since he took them all: thin, bent and jerky, and on all fours in the holes.
var is_gaunt: bool = false
## Host: how long he has come no further though he goes, from where, and which way he steps off what holds him.
var _held_for: float = 0.0
var _held_at: Vector3 = Vector3.INF
var _steps_off: Vector3 = Vector3.ZERO
var _steps_off_for: float = 0.0
## How long something has held him up right before a hiding place.
var _stand_for: float = 0.0
var _errand: Vector3 = Vector3.INF
## Host: he comes to the bars to look at somebody and goes up again (`KeyShown`): a bolt worked at from inside does not
## turn him away.
var has_eyes_for_one: bool = false
var _errand_left: float = 0.0
var _errand_limit: float = 0.0
## Host: he stands at a hiding place, or is on his way to it. What all of them see of it is `visit_show`.
var visit: HideVisit
var visit_show: VisitShow
## Host: what he has made out of somebody before he hunts. The step and whom it is about, on every peer.
var wary: FarmerWary = FarmerWary.new()
var wary_level: int = FarmerWary.CALM
var wary_peer: int = 0
var nerves: FarmerNerves
## A scare may have him for a while.
var stand: FarmerStand = FarmerStand.new()
## What his body does besides walking.
var pose: FarmerPose = FarmerPose.new()
## Host: his day. What all of them see of it is `work`.
var day: FarmerDay = FarmerDay.new()
var work: WorkShow
var _work_limit: float = 0.0
var _settles_for: float = 0.0
## Host: he has hunted somebody since he last rested, and until when he has no eyes for anybody.
var _has_hunted: bool = false
var _spent_until: float = 0.0
## Host: whom he has just let go of, and until when he does not take them again.
var _spared: Dictionary[int, float] = {}
## Where he heard something: his head turns there at once (every peer), his shoulders a moment later.
var _heard_at: Vector3 = Vector3.INF
## Host: how fast each player moves, where they were, and until when he takes one for a post or a bush.
var _speeds: Dictionary[int, float] = {}
var _places_of: Dictionary[int, Vector3] = {}
var _trusts_until: Dictionary[int, float] = {}
## Host: where he let each of them be the last time.
var _let_be_at: Dictionary[int, Vector3] = {}
## Host: when he last went to look at something that was thrown.
var _lures: Array[float] = []
var _crept: float = 0.0
var _alert_for: float = 0.0
## Host: the hiding places he has let be, and when: he does not come back to them at once.
var _let_be: Dictionary[HideSpot, float] = {}


func _ready() -> void:
	super._ready()
	tune_for_team(4)
	team = 0
	charge_min_range = LUNGE_RANGE.x
	charge_max_range = LUNGE_RANGE.y
	attack_range = ARMS
	lose_seconds = LOSES_AFTER
	min_noise_radius = HEARS_FROM
	hearing_bonus = HEARING
	keeps_way = true
	visit_show = VisitShow.new()
	visit_show.name = "Visit"
	visit_show.farmer = self
	add_child(visit_show)
	work = WorkShow.new()
	work.name = "Work"
	work.farmer = self
	add_child(work)
	nerves = FarmerNerves.new()
	nerves.name = "Nerves"
	nerves.farmer = self
	add_child(nerves)
	wary.changed.connect(func(level: int, peer: int) -> void: _apply_wary.rpc(level, peer))
	wary.missed.connect(_on_missed)
	FarmerWords.create(self)
	_agent.path_desired_distance = WAY_POINT_REACH
	# The way lies up to 0.6 m over the ground beside a sill; with less he would stand under such a point for ever.
	_agent.path_height_offset = WAY_ABOVE_GROUND
	throat = FarmVoice.new()
	throat.name = "Voice"
	throat.farmer = self
	add_child(throat)


## His speeds and senses for so many living players: full with four, slower and shorter-sighted with fewer.
func tune_for_team(count: int) -> void:
	team = clampi(count, 1, 4)
	var pace: float = DifficultyTable.pace_for(team)
	var sight: float = DifficultyTable.sight_for(team)
	walk_speed = WALK * PACE * pace
	trot_speed = STALK * PACE * pace
	chase_speed = HURRY * PACE * pace
	charge_speed = LUNGE * pace
	sight_dark = EYES_DARK * sight
	sight_lit = EYES_LIT * sight
	sight_half_angle = EYES_HALF * sight
	_feels = FEELS * sight
	_feels_running = FEELS_RUNNING * sight


## Host, every tick: the team is counted again; a new count is taken only between two hunts, never under a chase.
func _sync_difficulty() -> void:
	super._sync_difficulty()
	# Whoever is in a cage or on his shoulder is no prey: the free ones meet a farmer tuned for them.
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and not player.is_dead and not _is_left_alone(player.get_multiplayer_authority()):
			count += 1
	count = clampi(count, 1, 4)
	if count != team and (team == 0 or not is_hunting()):
		tune_for_team(count)


## Woken anew (the search begins, a checkpoint was loaded): nothing of the last time is left.
func activate(at: Vector3) -> void:
	_last_stand = Vector3.INF
	_deaf_until = 0.0
	_let_be.clear()
	_trusts_until.clear()
	_let_be_at.clear()
	_lures.clear()
	_meters.clear()
	_heat.clear()
	sight_meter = 0.0
	selector.current = 0
	_hurry_until = 0.0
	_lunge_until = 0.0
	_follows_until = 0.0
	_has_hunted = false
	_spent_until = 0.0
	_spared.clear()
	wary.reset()
	drop_errand()
	_leave_work()
	if day.is_on:
		day.begin()
	super.activate(at)


func rig() -> GiantRig:
	return _rig as GiantRig


## His body is narrower than his shoulders, so that he passes the doors of the house.
func _build_body() -> void:
	# Round, so that he slides past the corners his way leads round. `Farmer` measures his pose in a box of its own.
	var round_body: CylinderShape3D = CylinderShape3D.new()
	round_body.radius = GIRTH / 2.0
	round_body.height = TALL
	_body_box = BoxShape3D.new()
	_body_box.size = Vector3(GIRTH, FarmerRig.STAND_HEIGHT, GIRTH)
	_body_shape = CollisionShape3D.new()
	_body_shape.shape = round_body
	_body_shape.position.y = TALL / 2.0
	add_child(_body_shape)
	_rig = dress(self)
	rig().walk_on_ground(self)
	_upper_shape = CylinderShape3D.new()
	_upper_shape.radius = CHEST_GIRTH / 2.0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = _upper_shape
	_upper = AnimatableBody3D.new()
	_upper.name = "Upper"
	_upper.sync_to_physics = false
	_upper.collision_layer = 0
	_upper.collision_mask = 0
	_upper.add_child(shape)
	add_child(_upper)


## The upper body to shoot at goes with the pose: from the top of the body to his hat.
func _place_upper() -> void:
	var face: Vector3 = rig().face()
	var above: float = face.y + 0.15 - TALL
	_upper.collision_layer = collision_layer & MONSTER_LAYER if above > 0.1 else 0
	_upper_shape.height = maxf(above, 0.1)
	_upper.position = Vector3(face.x * 0.7, TALL + above / 2.0, face.z * 0.7)


## Somebody is in his hands: another hunter does not make him give them up.
func yield_hunt() -> void:
	if carry == null or not carry.is_on():
		super.yield_hunt()


## His model with the lantern under `parent` (also used for the man with the sack). Returns the rig that moves him.
static func dress(parent: Node3D) -> GiantRig:
	var model: Node3D = PsxMaterial.spawn(Farmer.FARMER_MODEL, GiantRig.SCALE)
	model.rotation.y = Farmer.MODEL_YAW
	parent.add_child(model)
	var rig: GiantRig = GiantRig.new()
	parent.add_child(rig)
	rig.setup(model)
	var lantern: MeshInstance3D = MeshInstance3D.new()
	lantern.name = "Lantern"
	var glass: BoxMesh = BoxMesh.new()
	glass.size = Vector3(0.16, 0.27, 0.16)
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_color = GiantRig.GLASS_LIT
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.24)
	glow.emission_energy_multiplier = GiantRig.GLASS_GLOW
	glass.material = glow
	lantern.mesh = glass
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The rig hangs it from the hand every frame.
	lantern.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(lantern)
	# Lid, foot and the wire it hangs by.
	for part: Array in [[Vector3(0.2, 0.05, 0.2), 0.155], [Vector3(0.2, 0.04, 0.2), -0.15], [Vector3(0.015, 0.14, 0.015), 0.24]]:
		var iron: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = part[0]
		var rust: StandardMaterial3D = StandardMaterial3D.new()
		rust.albedo_color = Color(0.16, 0.12, 0.1)
		box.material = rust
		iron.mesh = box
		iron.position.y = part[1]
		iron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lantern.add_child(iron)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "Light"
	# Redder than every lamp of the farm: whoever sees this colour on a wall need not see him.
	light.light_color = Color(1.0, 0.5, 0.2)
	light.light_energy = GiantRig.LIGHT
	light.omni_range = 11.0
	light.omni_attenuation = 0.8
	# His legs sweep the walls with their shadows, before every other lamp's.
	light.add_to_group(LampTable.CASTS_FIRST)
	light.add_to_group(RoomLight.CARRIED)
	lantern.add_child(light)
	rig.lantern = lantern
	return rig


## Over or under a place is not there: the house has three floors.
func _flat_distance(point: Vector3) -> float:
	return super._flat_distance(point) + maxf(absf(point.y - global_position.y) - FLOOR_APART, 0.0) * 8.0


## Walking about his house he opens doors by hand: a door that is thrown open means that he hunts.
func _opens_by_hand() -> bool:
	return not is_hunting()


## The navigation knows nothing of the leaf of an open door: he pushes past it.
func _handle_doors() -> void:
	super._handle_doors()
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if door == null or bool(_passing.get(door, false)) == door.is_open:
			continue
		_passing[door] = door.is_open
		var leaf: PhysicsBody3D = door.get_node(^"Panel") as PhysicsBody3D
		if door.is_open:
			add_collision_exception_with(leaf)
		else:
			remove_collision_exception_with(leaf)


## Every peer: the pose follows his real speed and the free height over him.
func _update_rig(delta: float) -> void:
	if _rig == null or delta <= 0.0:
		return
	var flat: Vector3 = Vector3(global_position.x - _last_position.x, 0.0, global_position.z - _last_position.z)
	_last_position = global_position
	# A jump (he wakes somewhere else) is no step.
	if flat.length() < 1.5:
		_ground_speed = lerpf(_ground_speed, flat.length() / delta, 1.0 - exp(-10.0 * delta))
	_pose_body(delta)
	# What he looks into is no ceiling over him.
	_clear = minf(_height_over_him() if visit_show.is_before_it() else _free_height(), lerpf(GiantRig.TALL + 0.2, GiantRig.FOLDED, bend))
	rig().effort = 1.0 if is_hunting() else 0.0
	rig().look_at = pose.look_at if pose.look_at.is_finite() else _stares_at()
	rig().sets_light_down = visit_show.is_down()
	rig().on_all_fours = visit_show.is_down() or UndergroundRules.crawls(_clear, rig().on_all_fours, _is_among_crawls())
	_fit_body()
	rig().drive(delta, _ground_speed, _clear)
	_place_upper()
	if not _went:
		_going_at = move_toward(_going_at, 0.0, SPEED_UP * 2.0 * delta)
	_went = false


## Every peer: his hands and his back, when nobody else moves them (`FarmCarry`, a scene).
func _pose_body(delta: float) -> void:
	if carry != null and carry.is_on():
		pose.drop()
		rig().rest_body()
		return
	pose.begin()
	if is_lurking():
		stand.wish(pose)
	elif visit_show.is_on():
		visit_show.wish(pose)
	elif work.is_on():
		work.wish(pose)
	else:
		_wish_to_see(pose)
	if pose.ease(delta):
		pose.put_on(self)


## The wardrobes and chests of the level he walks in, if it has any.
func furniture() -> Openables:
	return get_parent().get(&"furniture") as Openables


func _height_over_him() -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * CLEARANCE_FROM, global_position + Vector3.UP * CLEARANCE_TO, 1, [get_rid()]
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return CLEARANCE_TO if hit.is_empty() else (hit["position"] as Vector3).y - global_position.y


func _free_height() -> float:
	if not is_inside_tree():
		return CLEARANCE_TO
	return free_height(self, [get_rid()], LOW_CLEARANCE_FROM if _is_among_crawls() else CLEARANCE_FROM)


## Whether a hole he has to creep through is where he is or just ahead.
func _is_among_crawls() -> bool:
	if not is_gaunt:
		return false
	var chest: Vector3 = global_position + Vector3.UP * 0.4
	return crawls.any(func(way: AABB) -> bool: return way.grow(UndergroundRules.CRAWL_MARGIN).has_point(chest))


## On his way through a hole, not on his knees before the hay.
func is_crawling() -> bool:
	return rig().on_all_fours and not visit_show.is_down()


## Whether a point lies in one of the holes.
func is_crawled_to(point: Vector3) -> bool:
	return is_gaunt and crawls.any(func(way: AABB) -> bool: return way.has_point(point + Vector3.UP * 0.4))


## The body that walls stop is as low as he is.
func _fit_body() -> void:
	var height: float = LOW if rig().on_all_fours else TALL
	var round_body: CylinderShape3D = _body_shape.shape as CylinderShape3D
	if not is_equal_approx(round_body.height, height):
		round_body.height = height
		_body_shape.position.y = height / 2.0


## Every peer: thin, bent and jerky since he has taken them, or the big man of before.
func set_gaunt(on: bool) -> void:
	is_gaunt = on
	rig().set_gaunt(on)


## The lowest thing over the few steps ahead of a body and over its back, up to the next wall; looked for from so high.
static func free_height(body: Node3D, without: Array[RID], from_height: float = CLEARANCE_FROM) -> float:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var feet: Vector3 = body.global_position
	var ahead: Vector3 = -body.global_basis.z
	var from: Vector3 = feet + Vector3.UP * from_height
	var wall: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * CLEARANCE_AHEAD[-1], 1, without))
	var reach: float = CLEARANCE_AHEAD[-1]
	if not wall.is_empty() and not _is_door(wall["collider"] as Node):
		reach = from.distance_to(wall["position"]) - 0.05
	var lowest: float = CLEARANCE_TO
	for along: float in CLEARANCE_AHEAD:
		if along > reach:
			break
		var up: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from + ahead * along, feet + ahead * along + Vector3.UP * CLEARANCE_TO, 1, without)
		var hit: Dictionary = space.intersect_ray(up)
		if not hit.is_empty() and not _is_door(hit["collider"] as Node):
			lowest = minf(lowest, (hit["position"] as Vector3).y - feet.y)
	return lowest


static func _is_door(body: Node) -> bool:
	return body != null and body.get_parent() is Door


## Hunting he does not take his eyes off the nearest one; whom he holds up he looks in the face.
func _stares_at() -> Vector3:
	if carry != null and carry.is_choking():
		return carry.choke.gaze()
	if carry != null and carry.is_on():
		return carry.burst if carry.phase == FarmCarry.Phase.STARTLED else Vector3.INF
	if not is_hunting():
		return _wonders_at()
	var prey: Player = null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead or _is_left_alone(player.get_multiplayer_authority()) or player.hiding.is_hidden():
			continue
		if prey == null or global_position.distance_to(player.global_position) < global_position.distance_to(prey.global_position):
			prey = player
	return prey.global_position + Vector3.UP * 1.4 if prey != null else Vector3.INF


## On the ground he goes where he faces and picks up speed; folded under a ceiling he is slower.
func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	if _breaking != null:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = STUCK_LOOK
		if global_position.distance_to(_looked_at) < STUCK_MOVE:
			_way_to = Vector3.INF
		_looked_at = global_position
	if goal.distance_to(_way_to) > WAY_SHIFT:
		_way_to = goal
		_agent.target_position = goal
	var next: Vector3 = goal
	if _has_navigation() and not _agent.is_navigation_finished():
		next = _agent.get_next_path_position()
	_waits_for_the_map = _has_navigation() and _agent.get_current_navigation_path().is_empty()
	if _waits_for_the_map:
		if _clock < _hurry_until:
			_hurry_until += delta
		return
	var way: Vector3 = (next - global_position) * Vector3(1.0, 0.0, 1.0)
	if way.length() < 0.05:
		return
	way = way.normalized()
	var pace: float = (maxf(speed, chase_speed) if _clock < _hurry_until else speed) * _table.pace_scale
	if _clock < _lunge_until and state == State.CHASE:
		pace = maxf(pace, charge_speed)
	if is_crawling():
		pace = UndergroundRules.crawl_pace(is_hunting(), carry != null and carry.is_on())
	else:
		pace *= lerpf(1.0, FOLDED_PACE, rig().stoop())
	_went = true
	_going_at = move_toward(_going_at, pace, SPEED_UP * (1.0 if pace > _going_at else 2.5) * delta)
	if _clock < _lunge_until:
		_going_at = pace
	_face(way, delta, lerpf(TURN_WALKING, TURN_RUNNING, clampf(_going_at / maxf(chase_speed, 0.1), 0.0, 1.0)))
	var forward: Vector3 = -global_basis.z
	var straight: float = maxf(forward.dot(way), 0.0)
	velocity.x = forward.x * _going_at * straight * straight
	velocity.z = forward.z * _going_at * straight * straight
	_step_off_a_corner(delta)
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if is_on_floor() and flat.length() > 0.1:
		_step_up(flat.normalized() * STEP_AHEAD)


func _is_stuck(delta: float) -> bool:
	if _waits_for_the_map:
		_stuck_timer = 0.0
		_stuck_at = global_position
		return false
	return super._is_stuck(delta)


func _step_off_a_corner(delta: float) -> void:
	var got_on: float = Vector2(global_position.x - _held_at.x, global_position.z - _held_at.z).length() if _held_at.is_finite() else INF
	_held_at = global_position
	var wanted: float = Vector2(velocity.x, velocity.z).length() * delta
	if _steps_off_for > 0.0:
		_steps_off_for -= delta
	else:
		_held_for = _held_for + delta if wanted > 0.001 and got_on < wanted * HELD_SHARE else 0.0
		if _held_for < HELD_AFTER:
			return
		_held_for = 0.0
		_steps_off = _away_from_what_touches_him()
		_steps_off_for = STEPS_OFF_FOR
	velocity.x += _steps_off.x * STEPS_OFF_AT
	velocity.z += _steps_off.z * STEPS_OFF_AT


## Flat, from the wall or the post that is right at his body; zero when nothing is.
func _away_from_what_touches_him() -> Vector3:
	var around: CylinderShape3D = CylinderShape3D.new()
	around.radius = GIRTH / 2.0 + TOUCHES
	# Over the floor and what lies on it.
	around.height = LOW * 0.5
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = around
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * LOW * 0.65)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.get_rest_info(query)
	if hit.is_empty():
		return Vector3.ZERO
	return ((global_position - (hit["point"] as Vector3)) * Vector3(1.0, 0.0, 1.0)).normalized()


## Blocked at the feet but free a step higher: he is lifted to the height of the step's top and his own move takes
## him onto it. Only lifted: when he was also put `ahead`, every bump of the ground did it, tick after tick, and carried
## him over uneven ground at more than twice his speed and through the edges of things (2026-12-21).
func _step_up(ahead: Vector3) -> void:
	if not test_move(global_transform, ahead):
		return
	for rise: float in STEP_RISES:
		var up: Vector3 = Vector3.UP * rise
		var raised: Transform3D = global_transform.translated(up)
		if test_move(global_transform, up) or test_move(raised, ahead):
			continue
		var landing: KinematicCollision3D = KinematicCollision3D.new()
		if test_move(raised.translated(ahead), -up, landing) and landing.get_normal().y > (FLAT_LUMP if rise == STEP_RISES[0] else FLAT):
			global_position.y = raised.origin.y + landing.get_travel().y + 0.01
			return


## His sounds are all in `FarmVoice`.
func _update_audio(_delta: float) -> void:
	pass


# ---- what he notices -----------------------------------------------------------------------------------------

func sees_player(offset: Vector3, is_lit: bool, is_running: bool) -> bool:
	return offset.length() <= (_feels_running if is_running else _feels) or super.sees_player(offset, is_lit, is_running)


## Right after he has shut a cage nothing from in there brings him back.
func _on_noise(at: Vector3, radius: float, kind: int, source_peer: int) -> void:
	if carry != null and carry.startle(at, radius, kind):
		return
	if has_eyes_for_one or is_lurking():
		return
	if day.is_on:
		var loud: float = radius
		radius *= _hears_over_himself()
		if radius < loud and _would_hear(at, loud) and not _would_hear(at, radius):
			deafened.emit(at)
	if _last_stand.is_finite() or (_clock < _deaf_until and at.distance_to(_deaf_at) < DEAF_WITHIN):
		return
	if visit != null and is_instance_valid(visit.spot) and visit.spot.occupants.has(source_peer):
		if radius >= min_noise_radius and _flat_distance(at) <= HideVisit.HEARS_WITHIN:
			visit.hear()
		return
	var reaches_him: bool = _would_hear(at, radius)
	if reaches_him and wary.level >= FarmerWary.NOTICED and wary.peer == source_peer and _meters.has(source_peer):
		_meters[source_peer] = minf(_meters[source_peer] + GIVEN_AWAY, 1.0)
		_trusts_until.erase(source_peer)
	var was: State = state
	var went_to: Vector3 = _goal
	super._on_noise(at, radius, kind, source_peer)
	var goes_there: bool = state == State.ALERT and (was not in [State.ALERT, State.INVESTIGATE] or _goal.distance_to(went_to) >= NEW_ALERT_DISTANCE)
	if goes_there and kind == NoiseSystem.Kind.ITEM and source_peer == 0:
		_be_led_there(at)


## Host: something fell there. Too often is too often: he knows that things do not throw themselves.
func _be_led_there(at: Vector3) -> void:
	_lures = _lures.filter(func(when: float) -> bool: return _clock - when < LURES_WITHIN)
	_lures.append(_clock)
	if _lures.size() > LURES_BELIEVED:
		_lures.clear()
		turn_on(at)


func _would_hear(at: Vector3, radius: float) -> bool:
	return radius >= min_noise_radius and global_position.distance_to(at) <= radius * HEARING


## Over a blow of his axe, his own cough and his tune: what is left of a noise. Out of breath he hears nothing at all.
func _hears_over_himself() -> float:
	if work.is_winded():
		return 0.0
	return FarmerDay.cover(work.job, work.clock, throat.is_whistling())


## At once when near; across the yard he needs time to make somebody out (`FarmerWary`).
func sight_rate(distance: float) -> float:
	return FarmerWary.rate(distance, sight_dark)


## From his own height he looks over what hides somebody from a man, and under it as well.
func _has_line_of_sight(player: Player) -> bool:
	# Somebody behind him is only felt, and not if they creep.
	var to: Vector3 = ((player.global_position - global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	var crouched: bool = player.is_low()
	if (-global_basis.z).dot(to) < cos(sight_half_angle) and crouched:
		return false
	var gap: float = global_position.distance_to(player.global_position)
	if crouched and gap > sight_dark * CROUCHED_SHARE and not _is_lit(player):
		return false
	if super._has_line_of_sight(player):
		return true
	if ConcealVolume.hides(get_tree(), player, _flat_distance(player.global_position)):
		return false
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		to_global(rig().face()), player.global_position + Vector3.UP * sight_heights(player)[0], 1, [get_rid()]
	)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## In the light of a lamp or of their own torch.
func _is_lit(player: Player) -> bool:
	return (player.get_node(^"%Flashlight") as Flashlight).is_on or LitArea.any_contains(get_tree(), player.global_position + Vector3.UP)


# ---- before he is sure (`FarmerWary`) ----------------------------------------------------------------------------

## Whoever does not stir in the dark he never quite makes out, and whom he has let be he does not look at again.
func _update_sight(candidates: Array[Dictionary], delta: float) -> void:
	if is_lurking():
		return
	var shows: Dictionary[int, bool] = {}
	for one: Dictionary in candidates:
		var peer: int = int(one["id"])
		if _clock < _spent_until and (work.is_winded() or float(one["distance"]) > FEELS):
			one["visible"] = 0.0
		shows[peer] = FarmerWary.stands_out(float(one["distance"]), float(one["in_light"]) > 0.0, _speed_of(peer, delta))
		if shows[peer]:
			continue
		if _trusts_until.get(peer, 0.0) > _clock:
			one["visible"] = 0.0
		elif _meters.has(peer):
			_meters[peer] = minf(_meters[peer], FarmerWary.STILL_MOST)
	super._update_sight(candidates, delta)
	_look_up_from_it(candidates)
	if state in WONDERS:
		wary.tick(delta, _meters, func(peer: int) -> bool: return shows.get(peer, false))
	else:
		wary.reset()


## Before a hiding place all his mind is on the door, and he has eyes all the same: who steps before them, upright or with a
## light, he goes for. Behind his back they may creep up to his belt.
func _look_up_from_it(candidates: Array[Dictionary]) -> void:
	if state != State.CHECK_SPOT or visit == null or visit.knows or visit.step == HideVisit.Step.OPEN or not _may_hunt():
		return
	for one: Dictionary in candidates:
		var peer: int = int(one["id"])
		if float(one["visible"]) <= 0.0 or float(one["distance"]) > FEELS or _meters.get(peer, 0.0) < 1.0:
			continue
		var player: Player = _player_of(peer)
		var creeps: bool = player.is_low() and not _is_lit(player)
		if creeps or not in_cone(-global_basis.z, player.global_position - global_position, sight_half_angle):
			continue
		selector.current = peer
		_last_known = player.global_position
		_enter(State.CHASE, 0.0)
		return


func _speed_of(peer: int, delta: float) -> float:
	var player: Player = _player_of(peer)
	var moved: float = player.global_position.distance_to(_places_of.get(peer, player.global_position)) / maxf(delta, 0.001)
	_places_of[peer] = player.global_position
	_speeds[peer] = lerpf(_speeds.get(peer, 0.0), moved, 1.0 - exp(-8.0 * delta))
	return _speeds[peer]


@rpc("authority", "call_local", "reliable")
func _apply_wary(level: int, peer: int) -> void:
	var before: int = wary_level
	wary_level = clampi(level, FarmerWary.CALM, FarmerWary.NEARLY)
	wary_peer = peer
	_crept = 0.0 if wary_level < FarmerWary.NEARLY else _crept
	throat.wary(before, wary_level)


func _on_missed(peer: int) -> void:
	_meters.erase(peer)
	var player: Player = _player_of(peer)
	if player != null:
		var is_a_post: bool = _let_be_at.has(peer) and _let_be_at[peer].distance_to(player.global_position) <= SAME_PLACE
		_trusts_until[peer] = _clock + (FarmerWary.TRUSTS_A_POST if is_a_post else FarmerWary.TRUSTS)
		_let_be_at[peer] = player.global_position
	near_miss.emit(peer)
	if StressDirector.current != null:
		StressDirector.current.add_stress(peer, MISS_FRIGHT)
	if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
		_apply_relief.rpc_id(peer)


@rpc("authority", "call_local", "reliable")
func _apply_relief() -> void:
	nerves.relieve()


## Every peer: his lantern is up and his eyes are on this one.
func stares_at(player: Player) -> bool:
	return wary_level >= FarmerWary.NOTICED and is_active and player.get_multiplayer_authority() == wary_peer


## His tune is broken off: he looks or listens.
func has_fallen_silent() -> bool:
	return wary_level > FarmerWary.CALM or state == State.ALERT or visit_show.is_hushed()


## Every peer: the one he has half made out, or where he heard something, or INF.
func _wonders_at() -> Vector3:
	if wary_level > FarmerWary.CALM:
		var player: Player = _player_of(wary_peer)
		return player.global_position + Vector3.UP * 1.2 if player != null else Vector3.INF
	return _heard_at if state == State.ALERT else Vector3.INF


func _wish_to_see(wanted: FarmerPose) -> void:
	if wary_level >= FarmerWary.NOTICED:
		wanted.wants_light = 1.0
	if wary_level >= FarmerWary.NEARLY:
		wanted.wants_bend = NEARLY_BENDS


## Host: he has stopped and looks; nearly sure he comes a step or two nearer.
func _stare(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	var player: Player = _player_of(wary.peer)
	if player == null:
		return
	_face((player.global_position - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_WALKING)
	if wary.level >= FarmerWary.NEARLY and _crept < CREEPS:
		_crept += CREEP_SPEED * delta
		velocity.x = -global_basis.z.x * CREEP_SPEED
		velocity.z = -global_basis.z.z * CREEP_SPEED


@rpc("authority", "call_local", "reliable")
func _apply_heard(at: Vector3) -> void:
	_heard_at = at


func _candidates() -> Array[Dictionary]:
	return super._candidates().filter(func(one: Dictionary) -> bool: return not _is_left_alone(int(one["id"])))


## Whom he has let be, and who is out of play, he does not see though they stand before him.
func sees(peer_id: int) -> bool:
	return super.sees(peer_id) and not _is_left_alone(peer_id) and _trusts_until.get(peer_id, 0.0) <= _clock


## In his arms: near enough on the flat, not too high for his hands, nothing solid between.
func _can_reach(player: Player) -> bool:
	if _is_left_alone(player.get_multiplayer_authority()) or player.is_dead or player.hiding.is_hidden():
		return false
	var off: Vector3 = player.global_position - global_position
	var reach: float = attack_range + (VEHICLE_REACH_BONUS if player.is_riding() else 0.0)
	if off.y > ARMS_UP or off.y < -ARMS_DOWN or Vector2(off.x, off.z).length() > reach:
		return false
	return not LightFearZone.blocks(get_tree(), player.global_position) and _has_line_of_sight(player)


## In a cage, on his shoulder, or just slipped off it.
func _is_left_alone(peer: int) -> bool:
	return _spared.get(peer, 0.0) > _clock or (carry != null and carry.holds(peer)) or (is_out_of_play.is_valid() and bool(is_out_of_play.call(peer)))


# ---- the chase ------------------------------------------------------------------------------------------------

## Near enough he lunges without breaking his run: a burst of speed along his way, then on as before.
func _consider_charge(target: Player) -> void:
	var gap: float = _flat_distance(target.global_position)
	if gap < charge_min_range or gap > charge_max_range:
		return
	_lunge_until = _clock + LUNGE_BURST
	# A smaller team gets more breath between two lunges (solo: every 4 s instead of 2.5).
	var pace: float = DifficultyTable.pace_for(team)
	_next_charge_at = _clock + LUNGE_EVERY / (pace * pace)


## Out of sight he goes on after them for a moment as if he still saw them; where he lost them he does not stand and
## wait, he starts looking round at once.
func _chase_goal(target: Player, sees: bool) -> Vector3:
	if target != null and target.hiding.is_hidden() and target.hiding.was_seen_by(get_instance_id()) and _begin_visit(target.hiding.spot, true):
		return _last_known
	if sees or target == null or target.is_dead or target.hiding.is_hidden():
		return _last_known
	if _lost_for <= HUNCH_SECONDS:
		_last_known = target.global_position
	elif _flat_distance(_last_known) < 1.5:
		_emit_chase_lost()
		_enter(State.SEARCH, difficulty.search_seconds)
	return _last_known


func is_lunging() -> bool:
	return _clock < _lunge_until


# ---- where he goes -------------------------------------------------------------------------------------------

## He has no "backstage": he is seen to go and to come, always. Where the Director ends a hunt he is out of breath.
func go_backstage(seconds: float) -> void:
	if day.is_on and state in CHASES and quarry == null and not _last_stand.is_finite():
		_emit_chase_lost()
		_give_up(seconds)


## Host: he has his day (FarmerDay), or walks about after people as before.
func keep_day(on: bool) -> void:
	if on == day.is_on:
		return
	_leave_work()
	if on:
		day.begin()
	else:
		day.stop()


func keeps_own_day() -> bool:
	return day.is_on


## His round is his own: nobody calls him anywhere.
func patrol_towards(position_hint: Vector3) -> void:
	if not day.is_on:
		super.patrol_towards(position_hint)


## Host: the hunt is over where he stands. He bends double, coughs, goes home and sits.
func _give_up(rests_for: float) -> void:
	_has_hunted = false
	selector.current = 0
	sight_meter = 0.0
	_meters.clear()
	_enter(State.PATROL, 0.0)
	_spent_until = _clock + SPENT_SECONDS
	day.give_up(rests_for)


func _is_anybody_caged() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if is_out_of_play.is_valid() and bool(is_out_of_play.call(node.get_multiplayer_authority())):
			return true
	return false


func _patrol(delta: float) -> void:
	if day.is_on:
		_do_the_day(delta)
	else:
		super._patrol(delta)


## Host: to the next job and at it. A walk past somebody, or away from the cage, comes first.
func _do_the_day(delta: float) -> void:
	if day.strolls:
		if _clock < _patrol_until:
			return
		_walk_to(_goal, walk_speed * speed_scale, delta)
		if _flat_distance(_goal) < 1.5 or _is_stuck(delta):
			day.strolls = false
		return
	var is_caged: bool = _is_anybody_caged()
	if day.job == FarmerDay.Job.NONE or not FarmerDay.is_open(day.job, is_caged):
		_leave_work()
		_next_job(is_caged)
	if day.is_at_it:
		_be_at_work(delta)
		return
	var place: Vector3 = FarmerDay.PLACES.get(day.job, global_position)
	if _flat_distance(place) > WORK_FROM:
		_settles_for = 0.0
		_work_limit -= delta
		_walk_to(place, walk_speed * WORK_PACE * speed_scale, delta)
		if _work_limit <= 0.0:
			_next_job(is_caged)
		return
	_settles_for += delta
	_settle_on(place, delta)
	if _flat_distance(place) <= WORK_AT or _settles_for >= WORK_SETTLES:
		day.is_at_it = true
		work.tell(day.job, day.seconds(), day.parts, day.done_for)
		if day.done_for <= 0.0:
			work_begun.emit(day.job)


func _next_job(is_caged: bool) -> void:
	_work_limit = WORK_LIMIT
	_settles_for = 0.0
	day.go_on(is_caged)


func _be_at_work(delta: float) -> void:
	_settle_on(FarmerDay.PLACES.get(day.job, global_position), delta)
	if work.clock < day.seconds():
		return
	var was: FarmerDay.Job = day.job
	work.tell(FarmerDay.Job.NONE, 0.0, day.parts)
	if was == FarmerDay.Job.WINDED:
		_work_limit = WORK_LIMIT
		day.go_home()
		return
	_next_job(_is_anybody_caged())
	day.strolls = _rng.randf() < FarmerDay.STROLLS and _go_past_somebody()


func _settle_on(place: Vector3, delta: float) -> void:
	var off: Vector3 = (place - global_position) * Vector3(1.0, 0.0, 1.0)
	velocity.x = off.x * SETTLES
	velocity.z = off.z * SETTLES
	if FarmerDay.FACES.has(day.job):
		_face((FarmerDay.FACES[day.job] - place) * Vector3(1.0, 0.0, 1.0), delta, TURN_WALKING)


## Host: whatever he was at, he lets it lie. He comes back to it and goes on from there.
func _leave_work() -> void:
	day.leave_it(work.clock if work != null else 0.0)
	if work != null and work.is_on():
		work.tell(FarmerDay.Job.NONE, 0.0, day.parts)
	_work_limit = WORK_LIMIT
	_settles_for = 0.0


func _enter(next: State, seconds: float) -> void:
	var had_somebody: bool = state == State.HOLD and next != State.HOLD and carry != null and carry.is_on()
	super._enter(next, SEARCH_LIMIT if next == State.SEARCH else seconds)
	if next == State.SEARCH:
		_places.clear()
		_looking_for = LOOK_SECONDS
	if next != State.PATROL:
		drop_errand()
		_leave_work()
		day.strolls = false
	if next == State.CHASE:
		_has_hunted = true
	if next == State.ALERT:
		_alert_for = 0.0
		_apply_heard.rpc(_goal + Vector3.UP * 1.2)
	if next == State.CHECK_SPOT:
		_set_out_for_a_visit()
	elif visit != null:
		_end_visit()
	if had_somebody:
		# A flare, the end of the world: whatever made him stop, he lets go of them.
		carry.drop()


## Host: whatever he was at, he runs there as fast as he can and stands looking after this body.
func run_and_stand(at: Vector3, looking_at: Node3D) -> void:
	_last_stand = at
	_last_look = looking_at
	if state != State.HOLD:
		_enter(State.PATROL, 0.0)


## Host: somebody got out again: he hunts as before.
func hunt_again() -> void:
	_last_stand = Vector3.INF


func is_at_the_last() -> bool:
	return _last_stand.is_finite()


func _stand_at_the_last(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _flat_distance(_last_stand) > 0.6:
		_walk_to(_last_stand, CARRY_SPEED, delta)
	elif is_instance_valid(_last_look):
		_face((_last_look.global_position - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_RUNNING)


# ---- what the story under the farm asks of him ----------------------------------------------------------------

## Whether his ways lead to this point (to within a step or two).
func can_get_to(point: Vector3) -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, global_position, point, true)
	return not way.is_empty() and (way[way.size() - 1] - point).length() <= ARMS


## Whether the way he is on passes this point.
func goes_by(point: Vector3, within: float) -> bool:
	var way: PackedVector3Array = _agent.get_current_navigation_path()
	for index: int in range(1, way.size()):
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(point, way[index - 1], way[index])
		if absf(near.y - point.y) < 1.2 and Vector2(near.x - point.x, near.z - point.z).length() <= within:
			return true
	return false


## Host: he walks there and stands looking ahead (north, where the cages are) for so long. False when he has other business.
func check_cage(at: Vector3, seconds: float) -> bool:
	if state != State.PATROL or quarry != null or _last_stand.is_finite():
		return false
	if _errand.is_finite() and _errand.distance_to(at) < 0.1:
		return true
	_errand = at
	_errand_left = seconds
	_errand_limit = ERRAND_LIMIT
	return true


func drop_errand() -> void:
	_errand = Vector3.INF


## He stands before a cage with his back to the room.
func is_checking() -> bool:
	return _errand.is_finite() and _flat_distance(_errand) <= ERRAND_AT


## Too busy to feel a hand at his belt.
func is_busy() -> bool:
	return is_crawling() or is_checking() or (visit != null and visit.is_listening()) or (carry != null and carry.phase in [FarmCarry.Phase.RUN, FarmCarry.Phase.PUT, FarmCarry.Phase.SHUT])


## Every peer: a scare has him; he sees and hears nobody.
func is_lurking() -> bool:
	return stand.is_on()


## Host: this one, now; he has let them come near enough. `follows_for`: he saw which way they went, and for so long he does not lose them out of sight.
func go_for(player: Player, follows_for: float = 0.0) -> void:
	drop_errand()
	_follows_until = _clock + follows_for
	selector.current = player.get_multiplayer_authority()
	_last_known = player.global_position
	_enter(State.CHASE, 0.0)


## Host: he saw somebody go in there.
func go_to_spot(spot: HideSpot) -> void:
	drop_errand()
	_begin_visit(spot, true)


## Host: whether this one is anybody he could go for.
func may_take(player: Player) -> bool:
	return not player.is_dead and player.carrier == null and not _is_left_alone(player.get_multiplayer_authority())


## Host: he goes after somebody he does not see. In a hiding place he has lost them: he looks round where he is just now.
func _follow(target: Player) -> void:
	if _clock >= _follows_until or target == null:
		return
	if target.is_dead or target.hiding.is_hidden():
		_follows_until = 0.0
		_last_known = global_position
	else:
		_lost_for = 0.0


func _run_errand(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_checking():
		_errand_limit -= delta
		_walk_to(_errand, walk_speed * speed_scale, delta)
		if _errand_limit <= 0.0:
			drop_errand()
		return
	_errand_left -= delta
	_face(Vector3.FORWARD, delta, TURN_WALKING)
	if _errand_left <= 0.0:
		drop_errand()


## Straight to the one the story wants, whatever he sees or hears; he has them as soon as he can touch them.
func _hunt_quarry(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if state != State.CHASE:
		_enter(State.CHASE, 0.0)
	_last_known = quarry.global_position
	var gap: float = _flat_distance(quarry.global_position)
	# Not through a wall; right beside them whatever they are in does not matter.
	if gap <= UndergroundRules.TAKES_NEAR or (gap <= UndergroundRules.TAKES_WITHIN and _has_line_of_sight(quarry)):
		_catch(quarry)
		return
	_walk_to(quarry.global_position, UndergroundRules.TAKING_SPEED, delta)


func _think(candidates: Array[Dictionary], delta: float) -> void:
	if is_lurking():
		var off: Vector3 = (stand.seat - global_position) * Vector3(1.0, 0.0, 1.0)
		velocity.x = off.x * SETTLES
		velocity.z = off.z * SETTLES
		_face(stand.faces, delta, TURN_WALKING)
		return
	if is_instance_valid(quarry) and state not in [State.HOLD, State.STUNNED, State.FLEE]:
		_hunt_quarry(delta)
		return
	if wary.level >= FarmerWary.NOTICED and state in WONDERS and not _last_stand.is_finite():
		_leave_work()
		_stare(delta)
		return
	if state == State.PATROL and _errand.is_finite():
		_run_errand(delta)
		return
	if _last_stand.is_finite() and state != State.HOLD:
		_stand_at_the_last(delta)
		return
	if state == State.CHASE:
		_follow(_player_of(selector.current))
	if state != State.SEARCH:
		super._think(candidates, delta)
		if state == State.ALERT:
			_alert_for += delta
			if _alert_for >= SHOULDERS_AFTER:
				_face((_goal - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_WALKING)
		return
	_timer -= delta
	velocity.x = 0.0
	velocity.z = 0.0
	_consider_checks()
	if state == State.SEARCH:
		_look_round(delta)


## First to where he saw or heard them last, then from place to place near it, at a quick walk.
func _look_round(delta: float) -> void:
	if _places.is_empty():
		_places = _places_near(_last_known)
	if _flat_distance(_last_known) <= 1.6 and _begin_visit(_taken_place_at(_last_known), false):
		return
	if _looking_for > 0.0 and _flat_distance(_last_known) <= 1.6:
		_looking_for -= delta
		rotation.y += SEARCH_TURN_SPEED * 1.6 * delta * (1.0 if _places.size() % 2 == 0 else -1.0)
		return
	if _flat_distance(_last_known) > 1.5 and not _is_stuck(delta):
		_walk_to(_last_known, trot_speed * speed_scale, delta)
	elif _places.size() > 1:
		_last_known = _places.pop_front()
		_looking_for = LOOK_SECONDS
	else:
		_timer = 0.0
	if _timer <= 0.0:
		if day.is_on and _has_hunted:
			_give_up(REST_AFTER_LOST)
		else:
			_enter(State.PATROL, 0.0)


func _places_near(at: Vector3) -> Array[Vector3]:
	var near: Array[Vector3] = []
	for point: Node3D in ZoneRoute.points(get_tree(), POINTS, zones):
		if point.global_position.distance_to(at) < LOOK_WITHIN:
			near.append(point.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if spot.global_position.distance_to(at) < LOOK_WITHIN * 0.6 and not _lets_be(spot):
			near.append(spot.global_position + spot.global_basis.z * -1.2)
	for index: int in range(near.size() - 1, 0, -1):
		var other: int = _rng.randi() % (index + 1)
		var kept: Vector3 = near[index]
		near[index] = near[other]
		near[other] = kept
	return near.slice(0, PLACES_TO_LOOK)


## Mostly to a place near somebody who is free, never straight to them.
func _pick_patrol_goal() -> void:
	super._pick_patrol_goal()
	if _rng.randf() <= DRAWN_TO_PEOPLE:
		_go_past_somebody()


## Host: his way leads to a place near somebody who is free. False when there is nobody, or no such place.
func _go_past_somebody() -> bool:
	var free: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and not _is_left_alone(player.get_multiplayer_authority()):
			free.append(player)
	if free.is_empty():
		return false
	var one: Vector3 = free[_rng.randi() % free.size()].global_position
	var near: Array[Vector3] = []
	for point: Node3D in ZoneRoute.points(get_tree(), POINTS, zones):
		var gap: float = point.global_position.distance_to(one)
		if gap >= NEAR_PEOPLE.x and gap <= NEAR_PEOPLE.y:
			near.append(point.global_position)
	if near.is_empty():
		return false
	_goal = near[_rng.randi() % near.size()]
	return true


# ---- before a hiding place -----------------------------------------------------------------------------------

## Whom he saw go in he always goes for; a sound from inside is a matter of luck, as before.
func _consider_checks() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if _flat_distance(spot.global_position) <= CHECK_REACH and _saw_go_into(spot) and _begin_visit(spot, true):
			return
	super._consider_checks()


func _saw_go_into(spot: HideSpot) -> bool:
	for peer: int in spot.occupants:
		var player: Player = _player_of(peer)
		if player != null and player.hiding.is_hidden() and player.hiding.was_seen_by(get_instance_id()):
			return true
	return false


## The hiding place with somebody in it that this point lies in front of, or null.
func _taken_place_at(at: Vector3) -> HideSpot:
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if not spot.occupants.is_empty() and not _lets_be(spot) and spot.exit_position().distance_to(at) <= PLACE_NEAR:
			return spot
	return null


func _lets_be(spot: HideSpot) -> bool:
	return _let_be.has(spot) and _clock - _let_be[spot] < LETS_BE_SECONDS


## Host: he goes and stands before this place. False when he cannot, or there is nobody in it.
func _begin_visit(spot: HideSpot, saw_them: bool) -> bool:
	if spot == null or spot.occupants.is_empty() or not checks_enabled or not HidingRules.reachable_by(spot.kind, true) or visit != null:
		return false
	if _has_navigation() and not can_get_to(spot.exit_position()):
		return false
	_check_spot = spot
	if saw_them:
		_player_of(spot.occupants[0]).hiding.mark_seen_by(get_instance_id())
	_enter(State.CHECK_SPOT, HideVisit.COME_LIMIT)
	return true


func _set_out_for_a_visit() -> void:
	visit = HideVisit.new(_check_spot, team, _saw_go_into(_check_spot))
	visit.left = HideVisit.comes_within(_metres_to(_check_spot.exit_position()), _visit_pace())
	visit.stepped.connect(_on_visit_step)
	_stand_for = 0.0
	_on_visit_step(visit.step, visit.left)


func _visit_pace() -> float:
	return chase_speed if visit.knows else trot_speed * speed_scale


## How long his way there is (metres).
func _metres_to(point: Vector3) -> float:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, global_position, point, true)
	var metres: float = 0.0
	for index: int in range(1, way.size()):
		metres += way[index - 1].distance_to(way[index])
	return metres


func _on_visit_step(step: HideVisit.Step, seconds: float) -> void:
	visit_show.tell(step, seconds, visit.spot)
	if step == HideVisit.Step.OPEN and furniture() != null:
		furniture().fling(visit.spot)


func _end_visit() -> void:
	visit = null
	visit_show.tell(HideVisit.Step.NONE, 0.0, null)


## Host, every tick at a hiding place or on the way to it.
func _check(delta: float) -> void:
	var place: HideSpot = visit.spot
	if not is_instance_valid(place):
		_enter(State.SEARCH, difficulty.search_seconds)
		return
	if place.occupants.is_empty() and visit.step != HideVisit.Step.LEAVE:
		_they_got_out()
		return
	var stand: Vector3 = place.exit_position()
	var is_there: bool = _flat_distance(stand) <= VISIT_AT or _is_held_up_before(stand, delta)
	if visit.step == HideVisit.Step.COME and not is_there:
		_walk_to(stand, _visit_pace(), delta)
	else:
		var off: Vector3 = (_feet_for(place, stand) - global_position) * Vector3(1.0, 0.0, 1.0)
		velocity.x = off.x * SETTLES
		velocity.z = off.z * SETTLES
		_face((place.global_position - stand) * Vector3(1.0, 0.0, 1.0), delta, TURN_RUNNING)
	var loudest: Player = _loudest_in(place)
	var stamina: Stamina = loudest.get_node(^"%Stamina") as Stamina if loudest != null else null
	visit.tick(
		delta, is_there, loudest == null or loudest.hiding.holding_breath, loudest != null and is_out_of_breath(loudest),
		stamina.breath_factor() if stamina != null else 1.0
	)
	visit_show.tell_doubt(visit.doubt, delta)
	if visit.has_opened():
		_catch(loudest, true)
	elif visit.is_over():
		_leave_the_place()


## Where his feet go for his face to come before the gap: folded his head is a long way ahead of them.
func _feet_for(place: HideSpot, stand: Vector3) -> Vector3:
	if visit.step == HideVisit.Step.COME or visit.step == HideVisit.Step.OPEN:
		return stand
	var ahead: float = -rig().face().z
	var out: Vector3 = -place.global_basis.z
	return visit_show.face_place() + out * ahead


## A table or a wall is where he would stand: as near as he gets with his arms' length to spare is near enough.
func _is_held_up_before(stand: Vector3, delta: float) -> bool:
	if _flat_distance(stand) > ARMS or _ground_speed > HELD_UP_SPEED:
		_stand_for = 0.0
		return false
	_stand_for += delta
	return _stand_for >= VISIT_SETTLES


## Whoever breathes, if any of them does.
func _loudest_in(place: HideSpot) -> Player:
	var found: Player = null
	for peer: int in place.occupants:
		var player: Player = _player_of(peer)
		if player != null and (found == null or not player.hiding.holding_breath):
			found = player
	return found


## Host: only the owner's copy of a player counts their stamina; the others are told by it.
func is_out_of_breath(player: Player) -> bool:
	if player.is_multiplayer_authority():
		return (player.get_node(^"%Stamina") as Stamina).is_exhausted
	return (player.get_node(^"Sync") as PlayerSync).net_exhausted


## They climb out in front of him.
func _they_got_out() -> void:
	for player: Player in Graybox.players(get_tree()):
		if visit.is_listening() and _flat_distance(player.global_position) <= FEELS and not _is_left_alone(player.get_multiplayer_authority()):
			selector.current = player.get_multiplayer_authority()
			_last_known = player.global_position
			_enter(State.CHASE, 0.0)
			return
	_enter(State.SEARCH, difficulty.search_seconds)


## Nobody in there, he thinks. He goes on, and not just round the corner.
func _leave_the_place() -> void:
	var place: HideSpot = visit.spot
	var heard_out: bool = visit.round_number >= HideVisit.ROUNDS
	_let_be[place] = _clock
	for peer: int in place.occupants:
		_rolled_at[peer] = _clock
		_player_of(peer).hiding.has_cue = false
	_enter(State.PATROL, 0.0)
	_go_at_least(LEAVES_PLACE)
	if heard_out and not place.occupants.is_empty():
		visit_survived.emit(place)


# ---- whom he gets --------------------------------------------------------------------------------------------

func _catch(player: Player, from_a_spot: bool = false) -> void:
	if carry == null or _is_doom():
		super._catch(player, from_a_spot)
		return
	if carry.is_on():
		return
	sight_meter = 0.0
	_last_known = player.global_position
	_enter(State.HOLD, INF)
	carry.take(player)


## With his hands full nothing else counts, not even the end of the team.
func _is_doom() -> bool:
	return super._is_doom() and not (carry != null and carry.is_on())


## Host, every tick he has somebody: he stands, or runs to the cage.
func _hold_caught(delta: float) -> void:
	if carry == null or not carry.is_on():
		super._hold_caught(delta)
		return
	if carry.is_choking():
		_face(carry.choke.front() * Vector3(1.0, 0.0, 1.0), delta, TURN_RUNNING)
		return
	var to: Vector3 = carry.seat.ground.origin
	match carry.phase:
		FarmCarry.Phase.RUN:
			if _flat_distance(carry.gate_point()) > 1.4:
				_walk_to(carry.gate_point(), CARRY_SPEED, delta)
				return
			# The last steps straight to the door, turning to it.
			var left: Vector3 = (carry.gate_point() - global_position) * Vector3(1.0, 0.0, 1.0)
			velocity.x = left.x * 4.0
			velocity.z = left.z * 4.0
			to = carry.gate_point() + Vector3.FORWARD * 3.0
		FarmCarry.Phase.PUT, FarmCarry.Phase.SHUT:
			to = global_position + Vector3.FORWARD
		FarmCarry.Phase.STARTLED:
			to = carry.burst
	_face((to - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_RUNNING)


## Host: he does not take this one again for so long.
func spare(peer: int, seconds: float) -> void:
	_spared[peer] = _clock + seconds


## Host: something was thrown at him and burst here. He takes the nearest free one for the thrower: he has nearly made them
## out already, lifts the lantern at them, and goes there.
func turn_on(at: Vector3) -> void:
	_hurry_until = 0.0
	_deaf_until = 0.0
	day.strolls = false
	var thrower: Player = null
	for player: Player in Graybox.players(get_tree()):
		if player.is_dead or player.hiding.is_hidden() or _is_left_alone(player.get_multiplayer_authority()):
			continue
		if thrower == null or player.global_position.distance_to(at) < thrower.global_position.distance_to(at):
			thrower = player
	if thrower == null or thrower.global_position.distance_to(at) > THROWN_FROM:
		investigate(at)
		return
	_meters[thrower.get_multiplayer_authority()] = FarmerWary.FROM[FarmerWary.NEARLY - 1] + 0.05
	investigate(thrower.global_position)


func is_at(point: Vector3) -> bool:
	return _flat_distance(point) < FarmCarry.CLOSE_ENOUGH and (-global_basis.z).dot(Vector3.FORWARD) > 0.9


## Host: his hands are empty. He goes off, away from the cage, to look for the others.
func let_go() -> void:
	var from: Vector3 = global_position
	sight_meter = 0.0
	selector.current = 0
	_has_hunted = false
	_enter(State.PATROL, 0.0)
	if not _go_at_least(LEAVES_CAGE):
		return
	_hurry_until = _clock + RUNS_OFF_SECONDS
	_deaf_until = _clock + DEAF_SECONDS
	_deaf_at = from


## Host: his round goes on at a place this far from here. False when there is none.
func _go_at_least(metres: float) -> bool:
	var far: Array[Vector3] = []
	for point: Node3D in ZoneRoute.points(get_tree(), POINTS, zones):
		if point.global_position.distance_to(global_position) >= metres:
			far.append(point.global_position)
	if far.is_empty():
		return false
	_goal = far[_rng.randi() % far.size()]
	day.strolls = day.is_on
	return true
