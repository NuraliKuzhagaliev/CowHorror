class_name FarmUnderground
extends Node
## Everything under the farm (docs/story/SCRIPT_2026-12-22.md, chapter 2): the taking of the team when every part is in
## the truck, the basement of the slaughterhouse, the grate of its vent and the tunnels that nobody saw before, the
## farmer who creeps through them on all fours with the key at his belt. It follows the phase of `FarmsteadStory` on the
## host and tells every peer what stands open; the story goes on by `captured_all` and `out_of_basement`.

## The box of the garage whose lamps go out.
const GARAGE: AABB = AABB(Vector3(86.0, -0.5, -78.0), Vector3(16.0, 6.0, 16.0))
const GRATE: String = "farm_basement_vent_grate*"
## The lower edge of the grate, about which it falls into the basement.
const GRATE_FOOT: Vector3 = Vector3(78.35, -2.98, -88.55)
const GRATE_POINT: Vector3 = Vector3(78.4, -2.45, -88.55)
## Where the hand pulls: one of its upright bars.
const GRATE_GRIP: Vector3 = Vector3(78.4, -2.3, -88.55)
const GRATE_FALL_SECONDS: float = 0.45
## Each pull bends it out a little further (a share of its way down), then it breaks.
const GRATE_PULLS: int = 3
const GRATE_BENDS: float = 0.13
## Where the team gets up when it fails down there: between the cages and the grate.
## Both between the last part (cp2_5) and the start (cp2_6). Numbers, so that the point in the corn (cp2_0) never
## replaces them.
const CP_BASEMENT: String = "cp2_51"
const CP_KEY: String = "cp2_52"
const SPAWN_BELOW: Vector3 = Vector3(81.0, -2.85, -92.5)
const CRAWLS: String = "zone_crawl_*"
## Hiding places under the ground: marker -> the way out of it (degrees), its size and the height of the eyes in it.
const HIDES: Dictionary[String, Array] = {
	"hide_ug_collector_pipes": [0.0, Vector3(0.9, 1.7, 0.9)], "hide_ug_den_clothes": [90.0, Vector3(0.9, 1.7, 0.9)],
	"hide_ug_garage_pit": [270.0, Vector3(0.9, 1.2, 0.9)], "hide_ug_niche_hangar": [90.0, Vector3(0.8, 1.0, 0.8)],
	"hide_ug_niche_shelter": [270.0, Vector3(0.8, 1.0, 0.8)], "hide_ug_niche_west": [180.0, Vector3(0.8, 1.0, 0.8)],
	"hide_ug_shelter_bunk": [0.0, Vector3(1.6, 0.5, 0.8)],
}
## One lies all the way under the bunk, the feet too: so far from the artist's mark.
const MOVED: Dictionary[String, Vector3] = {"hide_ug_shelter_bunk": Vector3(-0.35, 0.0, 0.32)}
## Lower than this one lies flat, and along a place that is as long as that.
const LIES_UNDER: float = 0.62
const LIES_ALONG: float = 1.5
## His key opens the steel door when he comes this near on his way through it; it shuts behind him this far off.
const DOOR_NEAR: float = 2.4
const DOOR_FAR: float = 4.5
const GRATE_NEAR: float = 2.0
## Standing before a hole this many times, one is told to crouch.
const CROUCH_TOLD: int = 2
const CROUCH_EVERY: float = 6.0
const LOOK_EVERY: float = 0.2

static var current: FarmUnderground

## The ways under the ground opened or were closed again, on every peer.
signal ways_changed(is_open: bool)

var stage: UndergroundRules.Stage = UndergroundRules.Stage.SHUT
var grate_open: bool = false
var capture: StoryCapture
var belt: BeltKey
## He shows them once where the key is.
var shown: KeyShown
## The low ways under the ground.
var crawls: Array[AABB] = []

var _level: Node3D
var _farm: Node3D
var _story: FarmsteadStory
var _hunters: FarmHunters
var _cages: FarmCages
var _farmer: FarmsteadFarmer
var _grate: MeshInstance3D
var _grate_shut: Transform3D
var _grate_tween: Tween
var _pry: RepairPoint
var _hides: Array[HideSpot] = []
var _lamps: Array[Node3D] = []
var _door: Door
var _look_in: float = 0.0
var _check_in: float = UndergroundRules.CHECK_EVERY
## Host: who has been in the basement since it opened.
var _was_below: Dictionary[int, bool] = {}
## Host: his ways are those with the tunnels.
var _is_baked_open: bool = false
var _told: int = 0
var _tell_in: float = 0.0


static func create(level: Node3D, farm: Node3D, story: FarmsteadStory, parts: Dictionary) -> FarmUnderground:
	var under: FarmUnderground = FarmUnderground.new()
	under.name = "Underground"
	under._level = level
	under._farm = farm
	under._story = story
	under._hunters = parts["hunters"] as FarmHunters
	under._cages = parts["cages"] as FarmCages
	under._farmer = under._hunters.farmer
	level.add_child(under)
	under._build(parts["pickup"] as FarmPickup, parts["carry"] as FarmCarry)
	return under


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


func _build(pickup: FarmPickup, carry: FarmCarry) -> void:
	for node: Node in _farm.find_children(CRAWLS, "Node3D", true, false):
		crawls.append(UndergroundRules.box_of(node as Node3D))
	for node: Node in _farm.find_children("light_*", "Node3D", true, false):
		if GARAGE.has_point((node as Node3D).global_position):
			_lamps.append(node as Node3D)
	_farmer.crawls = crawls
	_door = _farm.get_node(^"BasementDoor") as Door
	_grate = _farm.find_children(GRATE, "MeshInstance3D", true, false)[0] as MeshInstance3D
	_grate_shut = _grate.global_transform
	_build_pry()
	capture = StoryCapture.create(self, _hunters, _cages, carry, pickup.vehicle)
	capture.all_taken.connect(_on_all_taken)
	belt = BeltKey.create(self, _level, _farmer, _farm)
	belt.taken.connect(func(player: Player) -> void: player.show_message("F2_MSG_KEY_TAKEN"))
	belt.left_in_den.connect(_on_left_in_den)
	shown = KeyShown.create(self, _story, _farmer, _cages, belt)
	_story.has_underground = true
	_story.all_parts_in.connect(_on_all_parts_in)
	# While he takes them the truck does not start any more.
	var before: Callable = pickup.vehicle.can_start
	pickup.vehicle.can_start = func() -> bool: return stage != UndergroundRules.Stage.TAKING and bool(before.call())
	var why: Callable = pickup.vehicle.wont_start_message
	pickup.vehicle.wont_start_message = func() -> String:
		return "F2_WONT_DARK" if stage == UndergroundRules.Stage.TAKING else str(why.call())


func _build_pry() -> void:
	_pry = RepairPoint.new()
	_pry.name = "Grate"
	_pry.prompt_key = "F2_PROMPT_GRATE"
	_pry.seconds = UndergroundRules.GRATE_SECONDS
	_pry.assisted = true
	_pry.noise_radius = UndergroundRules.GRATE_NOISE
	_pry.size = Vector3(0.35, 1.0, 1.0)
	_pry.position = GRATE_POINT
	_level.add_child(_pry)
	_pry.collision_layer = 0
	_pry.completed.connect(func(_player: Player) -> void: open_grate())
	_pry.interactable().kneels = true
	_pry.interactable().shows = _grate
	_pry.moves(_bend_grate, JobMotion.rhythm("grate_screech", GRATE_PULLS, 0.06, 0.72))
	_pry.interactable().grip = DoorHandle.on(_grate, DoorHandle.Kind.BAR,
		Transform3D(Basis(Vector3.UP, PI / 2.0), _grate_shut.affine_inverse() * GRATE_GRIP), true)


# ---- the host follows the story ---------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_tell_to_crouch(delta)
	if not multiplayer.is_server():
		return
	var wanted: UndergroundRules.Stage = UndergroundRules.stage_for(_story.phase)
	if wanted != stage:
		_go_to(wanted)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	_work_the_doors()
	if stage != UndergroundRules.Stage.OPEN:
		return
	# He creeps on his rounds down there only when somebody has got the grate off: that is the team's own work.
	if grate_open and not _farmer.zones.has(&"under"):
		_farmer.zones.append(&"under")
	belt.tick(LOOK_EVERY, _story.phase)
	_check_a_cage()
	if _story.phase == FarmsteadStory.Phase.BASEMENT and _is_somebody_out():
		_story.out_of_basement()
		_story.narrator.player_line("F2_GRP_KEY_GONE", FarmPickup.AT)
		_save(CP_KEY, FarmsteadStory.SPAWN_BY_TRUCK)


## Host: the yard is quiet all of a sudden: he has gone back without his keys.
func _on_left_in_den() -> void:
	_story.say(FarmTalks.DEN, FarmPickup.AT)
	if Notebook.current != null:
		Notebook.current.set_objective("FST_OBJ_DEN")


func _on_all_taken() -> void:
	_story.captured_all()
	_save(CP_BASEMENT, SPAWN_BELOW)


func _save(id: String, spawn: Vector3) -> void:
	if CheckpointService.current != null:
		CheckpointService.current.reach(_level, id, spawn, FarmsteadStory.LEVEL_INDEX)


func _go_to(next: UndergroundRules.Stage) -> void:
	_apply_stage.rpc(next, false)
	_was_below.clear()
	_check_in = UndergroundRules.CHECK_EVERY
	_cages.in_basement = next != UndergroundRules.Stage.SHUT
	if next != UndergroundRules.Stage.TAKING:
		capture.stop()
	var is_open: bool = next == UndergroundRules.Stage.OPEN
	(_farm.get_node(^"ShelterDoor") as Door).lock(not is_open)
	if not is_open:
		_door.shut()
	_farmer.zones = [&"yard", &"house", &"hangar"] as Array[StringName]
	if is_open != _is_baked_open:
		_is_baked_open = is_open
		_hunters.rebake(is_open, _gone())


func _on_all_parts_in() -> void:
	if stage != UndergroundRules.Stage.TAKING:
		_go_to(UndergroundRules.Stage.TAKING)
	capture.begin()
	_story.narrator.player_line("F2_GRP_DARK", FarmPickup.AT)


## The bodies of everything that no longer closes a way (the baker counts them otherwise).
func _gone() -> Array[StaticBody3D]:
	var bodies: Array[StaticBody3D] = []
	for pattern: String in FarmsteadKit.COVERS + ([GRATE] as Array[String]):
		for piece: Node in _farm.find_children(pattern, "MeshInstance3D", true, false):
			for body: Node in piece.find_children("*", "StaticBody3D", true, false):
				bodies.append(body as StaticBody3D)
	return bodies


## Out in the open again: somebody who was down there. When nobody living is down there at all, that is as good; when
## nobody lives, nobody is out.
func _is_somebody_out() -> bool:
	var below: bool = true
	for player: Player in Graybox.players(get_tree()):
		if not player.is_dead:
			below = false
	for player: Player in Graybox.players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		if player.is_dead or _cages.is_held(peer) or player.carrier != null:
			below = below or not player.is_dead
			continue
		if player.global_position.y < UndergroundRules.BELOW:
			_was_below[peer] = true
			below = true
		elif _was_below.has(peer):
			return true
	return not below


# ---- the farmer's own ways ----------------------------------------------------------------------------------------

func _work_the_doors() -> void:
	if not _farmer.is_active or stage == UndergroundRules.Stage.SHUT:
		return
	var middle: Vector3 = _door.global_position + Vector3(0.0, 0.0, 0.8)
	var gap: float = _farmer.global_position.distance_to(middle)
	if _door.is_locked:
		if gap <= DOOR_NEAR and _farmer.goes_by(middle, 1.0):
			_door.lock(false)
	elif gap >= DOOR_FAR and not _stands_somebody_in_it(middle):
		_door.shut()
	# While he shows them the key and goes, the grate stays theirs to pull out.
	if stage == UndergroundRules.Stage.OPEN and not grate_open and not shown.is_on():
		if _farmer.global_position.distance_to(GRATE_FOOT) <= GRATE_NEAR and _farmer.goes_by(GRATE_FOOT, 0.8):
			open_grate()


func _stands_somebody_in_it(middle: Vector3) -> bool:
	return Graybox.players(get_tree()).any(func(player: Player) -> bool: return player.global_position.distance_to(middle) < 1.4)


## Now and then he walks to one of his cages and looks at its bolt, his back to whoever creeps up on him.
func _check_a_cage() -> void:
	if belt.at != UndergroundRules.KeyAt.BELT or _farmer.is_checking() or shown.is_on():
		return
	_check_in -= LOOK_EVERY
	if _check_in > 0.0:
		return
	var free: Array[Player] = Graybox.players(get_tree()).filter(func(player: Player) -> bool:
		return not player.is_dead and not _cages.is_held(player.get_multiplayer_authority()) and player.carrier == null)
	if free.is_empty():
		return
	var best: Vector3 = Vector3.INF
	var best_gap: float = INF
	for place: Vector3 in _cages.gates():
		var gap: float = INF
		for player: Player in free:
			gap = minf(gap, place.distance_to(player.global_position))
		if gap >= UndergroundRules.CHECK_NOT_WITHIN and gap < best_gap:
			best = place
			best_gap = gap
	if best.is_finite() and _farmer.check_cage(best, UndergroundRules.CHECK_SECONDS):
		_check_in = UndergroundRules.CHECK_EVERY


# ---- what every peer sees -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_stage(next: UndergroundRules.Stage, quietly: bool) -> void:
	stage = next
	var is_open: bool = stage == UndergroundRules.Stage.OPEN
	for lamp: Node3D in _lamps:
		lamp.visible = stage != UndergroundRules.Stage.TAKING
	if stage == UndergroundRules.Stage.TAKING and not quietly:
		Sfx.play_at(self, "switch", GARAGE.get_center(), 4.0, 0.6, 40.0)
	FarmsteadKit.reveal_underground(_farm, is_open)
	_farmer.set_gaunt(stage != UndergroundRules.Stage.SHUT)
	_show_hides(is_open)
	ways_changed.emit(is_open)
	if not is_open:
		_show_grate(false, true)
	_pry.collision_layer = VehicleParts.LAYER if is_open and not grate_open else 0


## They are there only while the ways are open: before that the farmer would look for people under the floor.
func _show_hides(shown: bool) -> void:
	if shown != _hides.is_empty():
		return
	if not shown:
		for spot: HideSpot in _hides:
			spot.get_parent().remove_child(spot)
			spot.queue_free()
		_hides.clear()
		return
	for mark: String in HIDES:
		var spot: HideSpot = HideSpot.new()
		spot.name = mark.to_pascal_case()
		spot.bare = true
		spot.size = HIDES[mark][1]
		spot.hide_as(HideSpot.Pose.LIE if spot.size.y < LIES_UNDER else HideSpot.Pose.HUDDLE, PI / 2.0 if spot.size.x > LIES_ALONG else 0.0)
		spot.position = SteppeKit.marker(_farm, mark) + MOVED.get(mark, Vector3.ZERO)
		spot.rotation_degrees.y = HIDES[mark][0]
		Graybox.add_interactable(spot)
		_level.add_child(spot)
		HideCover.dress(spot, mark, null)
		_hides.append(spot)


## Host: the grate of the vent gives way.
func open_grate() -> void:
	if multiplayer.is_server() and not grate_open:
		_apply_grate.rpc(true, false)
		NoiseSystem.report(GRATE_FOOT, UndergroundRules.GRATE_NOISE, NoiseSystem.Kind.ITEM)


@rpc("authority", "call_local", "reliable")
func _apply_grate(open: bool, quietly: bool) -> void:
	if quietly:
		_pry.start_over()
	_show_grate(open, quietly)


func _show_grate(open: bool, quietly: bool) -> void:
	if open == grate_open:
		return
	grate_open = open
	_pry.collision_layer = VehicleParts.LAYER if stage == UndergroundRules.Stage.OPEN and not open else 0
	for shape: Node in _grate.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred(&"disabled", open)
	if _grate_tween != null:
		_grate_tween.kill()
	if quietly:
		_tip_grate(1.0 if open else 0.0)
		return
	Sfx.play_at(self, "slam_metal", GRATE_FOOT, 2.0, 1.1, 40.0)
	_grate_tween = create_tween()
	_grate_tween.tween_method(_tip_grate, GRATE_BENDS, 1.0, GRATE_FALL_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _bend_grate(share: float) -> void:
	if not grate_open:
		_tip_grate(JobMotion.stroked(share, GRATE_PULLS) * GRATE_BENDS)


## 0 in its frame, 1 flat on the floor of the basement (which lies towards +X).
func _tip_grate(share: float) -> void:
	var turn: Transform3D = Transform3D(Basis(Vector3.BACK, -share * PI / 2.0), GRATE_FOOT)
	_grate.global_transform = turn * Transform3D(Basis.IDENTITY, -GRATE_FOOT) * _grate_shut


## Whoever stands before a low way is told how to get in (their own machine).
func _tell_to_crouch(delta: float) -> void:
	_tell_in -= delta
	if stage != UndergroundRules.Stage.OPEN or _told >= CROUCH_TOLD or _tell_in > 0.0:
		return
	for player: Player in Graybox.players(get_tree()):
		if not player.is_multiplayer_authority() or player.is_asleep or player.is_dead:
			continue
		if (player.get_node(^"%Stance") as Stance).is_crouched or not is_by_a_crawl(player.global_position):
			continue
		_tell_in = CROUCH_EVERY
		_told += 1
		player.show_message("F2_MSG_CROUCH")


func is_by_a_crawl(at: Vector3) -> bool:
	return crawls.any(func(way: AABB) -> bool: return way.grow(0.7).has_point(at + Vector3.UP * 0.5))


# ---- checkpoints and late joiners -------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"grate": grate_open, "key": int(belt.at)}


## Host: the story puts its own phase back; the stage follows it in the next tick, or here when it did so already.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_was_below.clear()
	_check_in = UndergroundRules.CHECK_EVERY
	shown.reset()
	_go_to(UndergroundRules.stage_for(_story.phase))
	_apply_grate.rpc(stage == UndergroundRules.Stage.OPEN and str(state.get("grate", false)) == "true", true)
	var saved: Variant = state.get("key", 0)
	belt.restore(clampi(int(saved), 0, UndergroundRules.KeyAt.size() - 1) as UndergroundRules.KeyAt if saved is int or saved is float else UndergroundRules.KeyAt.NOWHERE)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_stage.rpc_id(peer, stage, true)
		_apply_grate.rpc_id(peer, grate_open, true)
