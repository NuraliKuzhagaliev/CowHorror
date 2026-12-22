class_name StoryCapture
extends Node
## Every part is in the truck: the light of the garage goes out and the farmer takes them all, one after the other, to
## the basement of the slaughterhouse (docs/story/SCRIPT_2026-12-22.md). It is no failure and counts as no catch. Whoever
## he cannot get to (behind the fence, on a roof, in a barn cage, faster than he is) is taken without being seen: they scream
## and wake up in the cage like the others, so the story always goes on. Host only.

## Every living player lies in a cage of the basement.
signal all_taken

var is_on: bool = false

var _farmer: FarmsteadFarmer
var _cages: FarmCages
var _carry: FarmCarry
var _hunters: FarmHunters
var _truck: Vehicle
var _quarry: int = 0
var _hunted_for: float = 0.0
var _no_way_for: float = 0.0
var _time: float = 0.0
var _look_in: float = 0.0
var _farmer_was: Vector3 = Vector3.INF
## Peer -> seconds until they lie in the cage.
var _snatched: Dictionary[int, float] = {}


static func create(parent: Node, hunters: FarmHunters, cages: FarmCages, carry: FarmCarry, truck: Vehicle) -> StoryCapture:
	var capture: StoryCapture = StoryCapture.new()
	capture.name = "Capture"
	capture._hunters = hunters
	capture._farmer = hunters.farmer
	capture._cages = cages
	capture._carry = carry
	capture._truck = truck
	parent.add_child(capture)
	return capture


## Host: he comes for all of them (again, when a checkpoint of this moment was loaded).
func begin() -> void:
	if not multiplayer.is_server():
		return
	stop()
	is_on = true
	_time = 0.0


func stop() -> void:
	is_on = false
	_forget()
	_snatched.clear()
	_carry.is_story = false


func quarry() -> int:
	return _quarry


func _physics_process(delta: float) -> void:
	if is_on and multiplayer.is_server():
		tick(delta)


func tick(delta: float) -> void:
	_carry.is_story = true
	_time += delta
	_calm(UndergroundRules.TAKING_STRESS)
	_finish_snatches(delta)
	if _time < UndergroundRules.DARK_BEFORE:
		return
	if _time - delta < UndergroundRules.DARK_BEFORE:
		_come_out_of_the_dark()
	if _carry.is_on():
		_forget()
		return
	var left: Array[Player] = _left()
	if left.is_empty():
		_forget()
		if _snatched.is_empty() and _somebody_lives():
			stop()
			_calm(UndergroundRules.WAKING_STRESS)
			all_taken.emit()
		return
	var one: Player = _find(left, _quarry)
	if one == null:
		one = _next(left)
		_quarry = one.get_multiplayer_authority()
		_hunted_for = 0.0
		_no_way_for = 0.0
	_hunt(one, delta)


## Nobody's stress stays above `most`.
func _calm(most: float) -> void:
	var stress: StressDirector = StressDirector.current
	if stress == null:
		return
	for player: Player in Graybox.players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		if stress.value_of(peer) > most:
			stress.relieve(peer, stress.value_of(peer) - most)


## Everybody he has not brought there yet; the dead he leaves.
func _left() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool:
		var peer: int = player.get_multiplayer_authority()
		return not player.is_dead and not _cages.has_below(peer) and not _snatched.has(peer))


func _somebody_lives() -> bool:
	return Graybox.players(get_tree()).any(func(player: Player) -> bool: return not player.is_dead)


func _next(left: Array[Player]) -> Player:
	var gaps: Dictionary[int, float] = {}
	for player: Player in left:
		gaps[player.get_multiplayer_authority()] = player.global_position.distance_to(_truck.global_position)
	return _find(left, UndergroundRules.order(gaps)[0])


static func _find(among: Array[Player], peer: int) -> Player:
	for player: Player in among:
		if player.get_multiplayer_authority() == peer:
			return player
	return null


func _hunt(player: Player, delta: float) -> void:
	_farmer.quarry = player
	_hunted_for += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		# Held up by something his ways do not know is no way either.
		var goes_on: bool = _farmer.global_position.distance_to(_farmer_was) > UndergroundRules.STANDS_STILL
		_farmer_was = _farmer.global_position
		_no_way_for = 0.0 if goes_on and _farmer.can_get_to(player.global_position) else _no_way_for + 0.5
	# Who sleeps in a cage of the barn already is simply somewhere else when they wake.
	if _cages.is_held(player.get_multiplayer_authority()) or UndergroundRules.must_snatch(_hunted_for, _no_way_for, _time):
		_snatch(player)


func _forget() -> void:
	_quarry = 0
	if is_instance_valid(_farmer):
		_farmer.quarry = null


# ---- where he comes from ---------------------------------------------------------------------------------------

## He is far off somewhere: he steps out of the dark near the garage, where nobody looks.
func _come_out_of_the_dark() -> void:
	var team: Array[Player] = _left()
	if team.is_empty() or _farmer.global_position.distance_to(_truck.global_position) <= UndergroundRules.COMES_FROM.y:
		return
	var best: Vector3 = Vector3.INF
	for point: Node3D in ZoneRoute.points(get_tree(), FarmFarmer.POINTS, [&"yard"] as Array[StringName]):
		var at: Vector3 = point.global_position
		var gap: float = at.distance_to(_truck.global_position)
		if gap > UndergroundRules.COMES_FROM.y or (best.is_finite() and gap >= best.distance_to(_truck.global_position)):
			continue
		if not _is_seen(at, team):
			best = at
	if best.is_finite():
		_farmer.activate(best)


func _is_seen(at: Vector3, team: Array[Player]) -> bool:
	for player: Player in team:
		if player.global_position.distance_to(at) < UndergroundRules.COMES_FROM.x:
			return true
		for height: float in [0.5, 2.4]:
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				player.global_position + Vector3.UP * Stance.STAND_EYE, at + Vector3.UP * height, 1)
			if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return true
	return false


# ---- whom he cannot get to ------------------------------------------------------------------------------------

func _snatch(player: Player) -> void:
	var peer: int = player.get_multiplayer_authority()
	_forget()
	player.inventory.drop_all()
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	if ride != null:
		ride.release_rider(peer)
	var push: BikePush = BikePush.of_peer(peer, get_tree())
	if push != null:
		push.release()
	if not _cages.dreams.is_asleep(peer):
		_apply_scream.rpc(player.global_position)
	# Their eyes shut first; the body is moved behind them.
	_cages.dreams.sleep(peer)
	_snatched[peer] = UndergroundRules.SNATCH_SECONDS


@rpc("authority", "call_local", "reliable")
func _apply_scream(at: Vector3) -> void:
	Sfx.play_at(self, "hurt", at + Vector3.UP, 3.0, 0.9, 45.0)


func _finish_snatches(delta: float) -> void:
	for peer: int in _snatched.keys():
		_snatched[peer] -= delta
		if _snatched[peer] > 0.0:
			continue
		_snatched.erase(peer)
		var player: Player = _find(Graybox.players(get_tree()), peer)
		if player != null and not player.is_dead:
			_cages.move_below(player)
