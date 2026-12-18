class_name SteppeStory
extends Node
## Chapter 1 after the time skip (docs/story/SCRIPT_2026-12-16.md, location 3). The team rides along the embankment road,
## Arman has to go and walks down to the lone tree, there is a scream, the bikes are broken, only his camera is left,
## a cow stands on the road behind, a herd blocks the way ahead and the only way leads through the corn to the farm.
## Every decision is the host's; the other peers get the sounds, lines and the cow's presence by RPC.

enum Phase { SEAT, RIDE, STOP, LEAVES, WAIT, SCREAM, SEARCH, TAPE, AFTER, WALK, FIELD, DONE }

## This level's index in Main.LEVELS.
const LEVEL_INDEX: int = 13
const SPEAKER: String = "N1_SPK_ARMAN"
const RIDE_SPEED: float = 6.0
const WAIT_SPEED: float = 1.5
const LAG_FROM: float = 8.0
const LAG_SPAN: float = 20.0
const WALK_SPEED: float = 1.7
const NEAR_TEAM: float = 18.0
const HOLD_AT: float = 16.0
const GO_AT: float = 10.0
const SEAT_DELAY: float = 1.5
## Seconds after the stop until those who still sit on a bike are put on their feet.
const DISMOUNT_AFTER: float = 7.0
const WAIT_SECONDS: float = 28.0
## From the scream until the cow breaks the bikes, and how long she is seen there.
const ATTACK_AFTER: float = 4.0
const ATTACK_SECONDS: float = 2.4
const FOUND_REACH: float = 4.5
## How far short of the tree he is gone.
const TREE_STOP_BEFORE: float = 7.0
const CAMLOCK_REACH: float = 7.0
## She is looked at while the view is within this angle of her; unseen for this long she is gone.
const LOOK_HALF_ANGLE: float = deg_to_rad(38.0)
const LOOK_RANGE: float = 170.0
const SEEN_AT_LEAST: float = 1.6
const GONE_AFTER: float = 0.6
const COW_SPEED: float = 13.0
const CATCH_REACH: float = 1.7
const TRIGGER_REACH: float = 3.5
const FARM_REACH: float = 9.0
const FARM_AFTER: float = 2.5
const RETRY_AFTER: float = 1.4
const HERD_YAWS: Array[float] = [0.4, 2.1, -1.3, 3.0, -0.2, 1.1]

var phase: Phase = Phase.SEAT
var phase_time: float = 0.0
var friend: RoadFriend
var narrator: StoryNarrator
var clues: RoadClues
var cow: N1Zorka
var herd: Array[HerdCow] = []
## The camera of the tree is watched.
var tape_seen: bool = false

var _level: Node3D
var _steppe: Node3D
var _route: PackedVector3Array
var _line: int = 0
var _holding: bool = false
var _attack: int = 0
var _resisted: bool = false
var _warned: bool = false
var _field_said: bool = false
var _watched: Dictionary[String, bool] = {}
var _watch_point: Vector3 = Vector3.INF
var _watch_seen: float = 0.0
var _unseen: float = 0.0
var _charging: bool = false
var _retry_at: Vector3 = Vector3.INF
var _farm_clock: float = 0.0
var _marks: Dictionary[String, Vector3] = {}


static func create(level: Node3D) -> SteppeStory:
	var story: SteppeStory = SteppeStory.new()
	story.name = "Story"
	story._level = level
	story._steppe = level.get(&"steppe") as Node3D
	story.narrator = StoryNarrator.new()
	story.narrator.name = "Narrator"
	level.add_child(story.narrator)
	var start: Vector3 = SteppeKit.marker(story._steppe, "spawn_loc03") + Vector3(5.0, 0.2, 0.0)
	story.friend = RoadFriend.new()
	story.friend.name = "Friend"
	story.friend.position = start
	story.friend.rotation.y = -PI / 2.0
	level.add_child(story.friend)
	story.cow = N1Zorka.new()
	story.cow.name = "Cow"
	story.cow.visible = false
	story.cow.collision_layer = 0
	level.add_child(story.cow)
	for label: Node in story.cow.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	level.add_child(story)
	return story


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	multiplayer.peer_connected.connect(_on_peer)
	RoadScenes.register()
	for point: String in [
			"spawn_loc03", "marker_bikes_parked", "marker_friend_leaves_bike", "marker_group_wait", "marker_tree_scream_source",
			"marker_tree_evidence", "marker_bikes_cow_attack", "marker_cow_silhouette", "marker_herd_transform",
			"marker_field_to_farm", "marker_slide_down_04", "marker_slide_bottom_04", "marker_tree_friend_goes",
			"trigger_cow_resist", "trigger_cow_kill", "trigger_herd_warn", "trigger_herd_kill", "trigger_field_enter",
			"event_tree_camcorder", "marker_cow_watch_01", "marker_cow_watch_02", "marker_cow_watch_03",
			"marker_cow_watch_04", "trigger_camlock_02", "trigger_camlock_03", "trigger_camlock_04", "path_swath_01"]:
		_marks[point] = SteppeKit.marker(_steppe, point)
	clues = RoadClues.create(_level, _steppe, _marks["event_tree_camcorder"])
	clues.camera_taken.connect(_on_camera_taken)
	_build_herd()
	_retry_at = _marks["marker_group_wait"]


## The herd of ordinary cows: they stand and chew and turn their heads after those who come near.
func _build_herd() -> void:
	var spots: PackedVector3Array = SteppeKit.markers(_steppe, "marker_herd_cow_")
	for index: int in spots.size():
		var one: HerdCow = HerdCow.new()
		one.name = "HerdCow%d" % index
		one.ear_tag = index + 1
		one.position = spots[index]
		one.rotation.y = HERD_YAWS[index % HERD_YAWS.size()]
		_level.add_child(one)
		herd.append(one)


func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		friend.send_state(peer_id)
		clues.send_state(peer_id)
		_apply_cow.rpc_id(peer_id, cow.visible, cow.global_position, cow.rotation.y)


func _physics_process(delta: float) -> void:
	tick(delta)


## What DreadDirector asks of a story.
func dread_cow_shown() -> bool:
	return cow.visible


func dread_quiet() -> bool:
	return phase == Phase.WAIT


func dread_corn() -> bool:
	return phase == Phase.FIELD


## Host: one step of the story. With nobody in the world nothing moves.
func tick(delta: float) -> void:
	var team: Array[Player] = Graybox.players(get_tree())
	if not multiplayer.is_server() or team.is_empty():
		return
	phase_time += delta
	match phase:
		Phase.SEAT:
			_seat(team)
		Phase.RIDE:
			_follow(team, delta, RIDE_SPEED)
			if not friend.is_moving and _all_within(team, friend.global_position, NEAR_TEAM):
				_stop()
		Phase.STOP:
			_stopped(team)
		Phase.LEAVES:
			if not friend.is_moving:
				_apply_hidden.rpc(true)
				_enter(Phase.WAIT)
		Phase.WAIT:
			if phase_time >= WAIT_SECONDS:
				_scream()
		Phase.SCREAM:
			_scream_step()
		Phase.SEARCH:
			if _any_within(team, _marks["marker_tree_evidence"], FOUND_REACH) and _line == 0:
				_line = 1
				narrator.player_line("FR_WHERE", _marks["marker_tree_evidence"])
		Phase.AFTER:
			_after(team, delta)
		Phase.WALK:
			_walk(team, delta)
		Phase.FIELD:
			_field(team, delta)
		Phase.DONE:
			pass


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0
	_line = 0
	_holding = false


# ---- the ride and the stop ---------------------------------------------------------------------------

## Everyone is put in a saddle, one bike each, and the ride begins with a checkpoint.
func _seat(team: Array[Player]) -> void:
	if phase_time < SEAT_DELAY:
		return
	var bikes: Array[Vehicle] = _bikes()
	var index: int = 0
	for player: Player in team:
		if index < bikes.size() and Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null:
			bikes[index].seat(player)
		index += 1
	var goal: Vector3 = _marks["marker_bikes_parked"]
	_route = ground_route([_marks["spawn_loc03"] + Vector3(5.0, 0.0, 0.0), goal])
	friend.mount()
	friend.start(_route, 0.0)
	_enter(Phase.RIDE)
	_checkpoint("cp1_2", _marks["spawn_loc03"])


## Where he stops on his way to the tree: a few metres short of it, on the side he comes from (the trunk is in the
## way of the straight line, and in the dark, at 80 m, nobody sees where exactly he is gone).
func tree_side_stop() -> Vector3:
	var goes: Vector3 = _marks["marker_tree_friend_goes"]
	var from: Vector3 = SteppeKit.marker(_steppe, "marker_friend_path_03")
	return goes + (from - goes).normalized() * TREE_STOP_BEFORE


## For a test: the stop, without riding there first.
func player_stops_for_test() -> void:
	_stop()


## For a test: the road ahead, with the cow standing far behind.
func enter_walk_for_test() -> void:
	_show_silhouette()
	_enter(Phase.WALK)


func _stop() -> void:
	friend.dismount(Transform3D(Basis(Vector3.UP, friend.rotation.y), friend.global_position))
	narrator.say(SPEAKER, "FR_STOP")
	_enter(Phase.STOP)


## They put the bikes down on the shoulder; he is impatient and goes down the slope to the far lone tree.
func _stopped(team: Array[Player]) -> void:
	var riding: Array[Player] = team.filter(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null)
	if not riding.is_empty():
		if phase_time >= DISMOUNT_AFTER:
			for player: Player in riding:
				var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
				ride.dismount_to_walk(player.get_multiplayer_authority())
		return
	if phase_time < 1.2:
		return
	narrator.say(SPEAKER, "FR_TREE")
	var way: PackedVector3Array = ground_route([
		_marks["marker_friend_leaves_bike"], _marks["marker_slide_down_04"], _marks["marker_slide_bottom_04"],
		SteppeKit.marker(_steppe, "marker_friend_path_01"), SteppeKit.marker(_steppe, "marker_friend_path_02"),
		SteppeKit.marker(_steppe, "marker_friend_path_03"), tree_side_stop()])
	_route = way
	friend.start(way, WALK_SPEED)
	_enter(Phase.LEAVES)
	_checkpoint("cp1_3", _marks["marker_group_wait"])


# ---- the scream, the bikes, the camera ---------------------------------------------------------------

func _scream() -> void:
	narrator.cue(AiSfx.file("scream_far"), _marks["marker_tree_scream_source"] + Vector3.UP, 4.0, 1.0, 140.0)
	clues.show_clues()
	_attack = 0
	_enter(Phase.SCREAM)


## While they run to the tree a cow in the dark breaks the bikes: whoever looks back may see it.
func _scream_step() -> void:
	if _attack == 0 and phase_time >= ATTACK_AFTER:
		_attack = 1
		var at: Vector3 = _marks["marker_bikes_cow_attack"]
		_show_cow(at, _marks["marker_bikes_parked"])
		narrator.cue("ai:cow_alert", at + Vector3.UP, 2.0, 1.0, 120.0)
	elif _attack == 1 and phase_time >= ATTACK_AFTER + 0.9:
		_attack = 2
		for bike: Vehicle in _bikes():
			bike.hurt(1000.0)
		narrator.cue("ai:cow_growl", _marks["marker_bikes_cow_attack"] + Vector3.UP, 4.0, 0.9, 120.0)
	elif _attack == 2 and phase_time >= ATTACK_AFTER + ATTACK_SECONDS:
		_attack = 3
		_hide_cow()
		_enter(Phase.SEARCH)


func _on_camera_taken(player: Player) -> void:
	if phase != Phase.SEARCH or not multiplayer.is_server():
		return
	_enter(Phase.TAPE)
	narrator.player_line("FR_CAMERA", player.global_position)
	var spot: Vector3 = _marks["marker_tree_evidence"]
	var away: Vector3 = (spot - _marks["marker_bikes_parked"]) * Vector3(1.0, 0.0, 1.0)
	var scene: CutscenePlayer = CutscenePlayer.play_story_scene(_level, RoadScenes.TAPE, {"spot": spot, "away": away})
	if scene == null:
		_tape_over()
	else:
		scene.finished.connect(func(_id: StringName, _skipped: bool) -> void: _tape_over(), CONNECT_ONE_SHOT)


## Right after the recording: a bellow that is no cow's, and on the hill one stands and looks.
func _tape_over() -> void:
	tape_seen = true
	narrator.player_line("FR_TAKEN", _marks["marker_tree_evidence"])
	narrator.cue("ai:cow_growl", _marks["marker_cow_watch_01"], 6.0, 0.8, 200.0)
	_show_watch(_marks["marker_cow_watch_01"])
	_enter(Phase.AFTER)
	_checkpoint("cp1_4", _marks["marker_tree_evidence"])


func _after(team: Array[Player], delta: float) -> void:
	if _watch_over(team, delta):
		narrator.player_line("FR_LOOKED", _marks["marker_tree_evidence"])
		_retry_at = _marks["marker_bikes_parked"]
		_show_silhouette()
		_enter(Phase.WALK)


# ---- the road forward --------------------------------------------------------------------------------

## The cow stands far behind, in the dark: nobody goes towards her, and whoever does not stop is torn apart.
func _show_silhouette() -> void:
	_show_cow(_marks["marker_cow_silhouette"], _marks["marker_bikes_parked"])


func _walk(team: Array[Player], delta: float) -> void:
	_charge_step(team)
	if _charging:
		return
	var resist: Vector3 = _marks["trigger_cow_resist"]
	var kill: Vector3 = _marks["trigger_cow_kill"]
	var hit: Array[Player] = team.filter(func(player: Player) -> bool: return player.global_position.x <= kill.x + 1.0)
	if not hit.is_empty() and cow.visible:
		_begin_charge(hit[0])
		return
	if not _resisted and _any_below(team, resist.x):
		_resisted = true
		narrator.player_line("FR_RESIST", resist)
	_camlock_watchers(team, delta)
	if not _warned and _any_within(team, _marks["trigger_herd_warn"], TRIGGER_REACH * 3.0):
		_warned = true
		narrator.player_line("FR_HERD", _marks["trigger_herd_warn"])
	if _any_within(team, _marks["trigger_herd_kill"], TRIGGER_REACH):
		_herd_kills(team)
		return
	if _any_within(team, _marks["trigger_field_enter"], TRIGGER_REACH):
		_hide_cow()
		_enter(Phase.FIELD)
		_retry_at = _marks["path_swath_01"]
		narrator.player_line("FR_FIELD", _marks["trigger_field_enter"])


## The cow of the camera locks: stand at the point and she is on the rise, look away and she is gone, to be there
## again at the next point, driving the team on.
func _camlock_watchers(team: Array[Player], delta: float) -> void:
	for number: String in ["02", "03"]:
		if _watched.get(number, false) or cow.visible and _charging:
			continue
		if _any_within(team, _marks["trigger_camlock_" + number], CAMLOCK_REACH):
			_watched[number] = true
			_show_watch(_marks["marker_cow_watch_" + number])
			narrator.cue("ai:cow_far", _marks["marker_cow_watch_" + number], 4.0, 0.9, 200.0)
	if _watch_point.is_finite() and _watch_over(team, delta):
		narrator.player_line("FR_LOOKED", _watch_point)


func _field(team: Array[Player], delta: float) -> void:
	if not _watched.get("04", false) and _any_within(team, _marks["trigger_camlock_04"], CAMLOCK_REACH):
		_watched["04"] = true
		_show_watch(_marks["marker_cow_watch_04"])
	elif _watch_point.is_finite():
		_watch_over(team, delta)
	_farm_clock = _farm_clock + delta if _any_within(team, _marks["marker_field_to_farm"], FARM_REACH) else 0.0
	if _farm_clock > 0.0 and not _field_said:
		_field_said = true
		narrator.player_line("FR_FARM", _marks["marker_field_to_farm"])
	if _field_said and _farm_clock >= FARM_AFTER:
		_enter(Phase.DONE)
		_hide_cow()
		if ChapterDirector.current != null:
			ChapterDirector.current.complete_chapter(1)


# ---- the cow ------------------------------------------------------------------------------------------

## Host: she stands at `at`, facing `towards`, for every peer.
func _show_cow(at: Vector3, towards: Vector3) -> void:
	var way: Vector3 = (towards - at) * Vector3(1.0, 0.0, 1.0)
	var yaw: float = atan2(-way.x, -way.z)
	cow.hold()
	cow.place(at + Vector3.UP * 0.15, yaw)
	_apply_cow.rpc(true, at + Vector3.UP * 0.15, yaw)


func _hide_cow() -> void:
	_watch_point = Vector3.INF
	_charging = false
	cow.hold()
	_apply_cow.rpc(false, cow.global_position, cow.rotation.y)


@rpc("authority", "call_local", "reliable")
func _apply_cow(shown: bool, at: Vector3, yaw: float) -> void:
	cow.visible = shown
	cow.collision_layer = 1 << 3 if shown else 0
	if not multiplayer.is_server():
		cow.global_position = at
		cow.rotation.y = yaw


@rpc("authority", "call_local", "reliable")
func _apply_hidden(is_hidden: bool) -> void:
	friend.visible = not is_hidden
	if is_hidden:
		(friend.get_node(^"Solid") as AnimatableBody3D).collision_layer = 0


## She stands at a watch point, facing the team.
func _show_watch(at: Vector3) -> void:
	var gaze: Vector3 = _marks["marker_bikes_parked"]
	var living: Array[Player] = Graybox.players(get_tree())
	if not living.is_empty():
		gaze = living[0].global_position
	_watch_point = at
	_watch_seen = 0.0
	_unseen = 0.0
	_show_cow(at, gaze)


## True the moment she is gone: she was seen, and for a moment nobody looked.
func _watch_over(team: Array[Player], delta: float) -> bool:
	if not _watch_point.is_finite():
		return false
	_watch_seen += delta
	var looked: bool = team.any(func(player: Player) -> bool: return _is_looking(player, _watch_point))
	_unseen = 0.0 if looked else _unseen + delta
	if _watch_seen >= SEEN_AT_LEAST and _unseen >= GONE_AFTER:
		_hide_cow()
		return true
	return false


## Whether the view of a player is on the point (the camera's own direction).
func _is_looking(player: Player, point: Vector3) -> bool:
	var camera: Camera3D = player.get_node_or_null(^"Head/Camera3D") as Camera3D
	var forward: Vector3 = -player.global_transform.basis.z
	var eye: Vector3 = player.global_position + Vector3.UP * 1.6
	if camera != null:
		forward = -camera.global_transform.basis.z
		eye = camera.global_position
	var to_point: Vector3 = point + Vector3.UP * 1.2 - eye
	return to_point.length() < LOOK_RANGE and forward.angle_to(to_point) <= LOOK_HALF_ANGLE


## The herd in the way: whoever steps in among them, one of the cows is no cow any more.
func _herd_kills(team: Array[Player]) -> void:
	var spot: Vector3 = _marks["marker_herd_transform"]
	var nearest: HerdCow = null
	for one: HerdCow in herd:
		if nearest == null or one.global_position.distance_to(spot) < nearest.global_position.distance_to(spot):
			nearest = one
	if nearest != null:
		_hide_herd_cow.rpc(nearest.get_path())
	_show_cow(spot, team[0].global_position)
	narrator.cue("ai:cow_growl", spot + Vector3.UP, 6.0, 0.85, 150.0)
	_begin_charge(team[0])


@rpc("authority", "call_local", "reliable")
func _hide_herd_cow(path: NodePath) -> void:
	var one: Node3D = get_node_or_null(path) as Node3D
	if one != null:
		one.visible = false


func _begin_charge(player: Player) -> void:
	_charging = true
	cow.collision_layer = 1 << 3
	narrator.cue("ai:cow_growl", cow.global_position + Vector3.UP, 6.0, 0.85, 150.0)
	cow.drive_to(player.global_position, COW_SPEED)


func _charge_step(team: Array[Player]) -> void:
	if not _charging:
		return
	var victim: Player = _nearest(team, cow.global_position)
	if victim == null:
		return
	cow.drive_to(victim.global_position, COW_SPEED)
	var apart: Vector3 = victim.global_position - cow.global_position
	if Vector2(apart.x, apart.z).length() < CATCH_REACH and absf(apart.y) < 2.0:
		_caught(victim)


## She has him. The kill scene plays when the session has a director; else the card alone.
func _caught(player: Player) -> void:
	_charging = false
	cow.hold()
	var director: KillDirector = KillDirector.current
	if director != null:
		cow.set_meta(KillDirector.HANDLER, _start_over)
		cow.set_combat(true, false)
		if cow.combat:
			cow.catch_player(player)
	if director == null or not director.is_running_for(player.get_multiplayer_authority()):
		narrator.cue("ai:cow_growl", cow.global_position + Vector3.UP, 8.0, 1.0, 80.0)
		_start_over(0, "")


## Host: the card goes up and everybody stands again where the road was last quiet.
func _start_over(victim_peer: int, _kill_id: String) -> void:
	var deaths: DeathDirector = DeathDirector.current
	if deaths != null and victim_peer != 0:
		deaths.fall(victim_peer)
	if _level.has_method(&"card"):
		_level.card.rpc("MSG_CAUGHT", false)
	await get_tree().create_timer(RETRY_AFTER).timeout
	if not is_inside_tree():
		return
	_hide_cow()
	for one: HerdCow in herd:
		_show_herd_cow.rpc(one.get_path())
	if deaths != null:
		deaths.revive_all(_retry_at + Vector3.UP * 0.3)
	_level.call(&"back_to", _retry_at)
	_resisted = false
	_warned = false
	if phase == Phase.WALK:
		_show_silhouette()


@rpc("authority", "call_local", "reliable")
func _show_herd_cow(path: NodePath) -> void:
	var one: Node3D = get_node_or_null(path) as Node3D
	if one != null:
		one.visible = true


# ---- helpers ------------------------------------------------------------------------------------------

func _checkpoint(checkpoint_id: String, spawn: Vector3) -> void:
	var service: CheckpointService = CheckpointService.current
	if service != null:
		service.reach(_level, checkpoint_id, spawn + Vector3.UP * 0.4, LEVEL_INDEX)


func _bikes() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if _level.is_ancestor_of(node) and node is Vehicle:
			out.append(node as Vehicle)
	return out


func _all_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return team.all(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


func _any_within(team: Array[Player], at: Vector3, reach: float) -> bool:
	return at.is_finite() and team.any(func(player: Player) -> bool: return player.global_position.distance_to(at) < reach)


func _any_below(team: Array[Player], x: float) -> bool:
	return team.any(func(player: Player) -> bool: return player.global_position.x <= x)


func _nearest(team: Array[Player], at: Vector3) -> Player:
	var best: Player = null
	for player: Player in team:
		if best == null or player.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = player
	return best


## Arman rides beside the team's pace: he waits for whoever falls behind and is never left behind himself.
func _follow(team: Array[Player], _delta: float, full: float) -> void:
	var behind: float = 0.0
	for player: Player in team:
		behind = maxf(behind, friend.distance - PathWalker.project(_route, player.global_position))
	_holding = behind > (GO_AT if _holding else HOLD_AT)
	friend.speed = 0.0 if _holding else PathWalker.follow_speed(behind, full, WAIT_SPEED, LAG_FROM, LAG_SPAN)


## A way laid onto the ground, a point every metre and a half (world positions in, world positions out).
func ground_route(points: Array) -> PackedVector3Array:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: PackedVector3Array = []
	for index: int in points.size():
		var here: Vector3 = points[index] as Vector3
		var last: bool = index == points.size() - 1
		var next: Vector3 = here if last else points[index + 1] as Vector3
		var steps: int = 1 if last else maxi(ceili(here.distance_to(next) / 1.5), 1)
		for step: int in steps:
			var at: Vector3 = here.lerp(next, float(step) / steps)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, 1)
			if friend != null and friend.has_node(^"Solid"):
				query.exclude = [(friend.get_node(^"Solid") as AnimatableBody3D).get_rid()]
			var hit: Dictionary = space.intersect_ray(query)
			out.append(hit["position"] as Vector3 if not hit.is_empty() else at)
	return out
