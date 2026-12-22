class_name BotN3
extends RefCounted
## A bot that plays chapter 3 "The Village" the way a team does, through the level's own entry points: it fetches the
## petrol (the full canister, or hose + empty canister + the Moskvich), pours it with a real hold on the filler cap,
## cranks the UAZ and drives to the post, plays the tape on the real police TV, waits out the verdict, the walk-out and
## the 27 s attack, then runs into the forest. Used by `test_n3_playthrough.gd`; the integration bot (WP-I) may chain it.
## `tick` is a Callable(seconds: float) the owner awaits: it advances the story clock and lets physics frames pass
## (holds are measured by the host in physics time), so the bot works with a test clock and with real time alike.

const STEP: float = 0.25
const HOLD_MARGIN: float = 0.6
const DRIVE_SPEED: float = 12.0
const CAMCORDER: ItemData = preload("res://game/items/data/camcorder.tres")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var level: Node3D
var story: N3Story
var players: Array[Player]
var tick: Callable
## Beats reached, in order (the test reads it).
var beats: Array[String] = []


func _init(level_node: Node3D, team: Array[Player], tick_callable: Callable) -> void:
	level = level_node
	story = level_node.get("story") as N3Story
	players = team
	tick = tick_callable


func _uaz() -> Vehicle:
	return level.get("uaz") as Vehicle


func _item(item_name: String) -> WorldItem:
	return level.get_node(NodePath(item_name)) as WorldItem


func _step(seconds: float = STEP) -> void:
	await tick.call(seconds)


func pass_seconds(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		await _step()
		left -= STEP


## Steps until `phase` is reached (or passed); false after `limit` seconds.
func until(phase: N3Rules.Phase, limit: float) -> bool:
	var spent: float = 0.0
	while story.phase < phase and spent < limit:
		await _step()
		spent += STEP
	return story.phase >= phase


func _put(player: Player, at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _put_all(at: Vector3) -> void:
	for index: int in players.size():
		_put(players[index], at + Vector3(float(index) * 0.8, 0.0, 0.0))


## `player` holds E on a repair point (the filler cap, the siphon) for its whole time plus a margin.
func _hold(player: Player, point: RepairPoint, seconds: float) -> void:
	_put(player, point.global_position + Vector3(0.0, -0.3, 1.2))
	await _step(0.1)
	point.interactable().set_holding(player, true)
	await pass_seconds(seconds + HOLD_MARGIN)
	point.interactable().set_holding(player, false)


## The start: the story is at the car, the tank is dry.
func arrive() -> bool:
	await pass_seconds(1.0)
	beats.append("arrive")
	return story.phase == N3Rules.Phase.ARRIVE and _uaz().fuel.litres <= 0.0


## Route A: the full canister from the shed the seed picked, poured at the filler cap.
func fetch_and_pour_canister() -> bool:
	var can: WorldItem = _item("FuelCanister")
	_put(players[0], can.global_position + Vector3(0.0, 0.5, 1.0))
	await _step(0.1)
	players[0].inventory.pick_up(can)
	beats.append("canister")
	await _hold(players[0], _uaz().get_node(^"FillerPad") as RepairPoint, VehicleRules.pour_seconds(FuelCan.litres_of(can)))
	beats.append("poured")
	return N3Rules.fuel_ready(_uaz().fuel.litres)


## Route B: the hose and the empty canister from the garage, 10 s at the Moskvich, the 6 L canister poured.
func siphon_and_pour() -> bool:
	var hose: WorldItem = _item("Hose")
	_put(players[0], hose.global_position + Vector3(0.0, 0.5, 1.0))
	await _step(0.1)
	players[0].inventory.pick_up(hose)
	players[0].inventory.pick_up(_item("CanisterEmpty"))
	beats.append("hose")
	var point: SiphonPoint = level.get_node(^"MoskvichFiller") as SiphonPoint
	await _hold(players[0], point, SiphonPoint.HOLD_SECONDS)
	var made: WorldItem = level.get_node_or_null(^"SiphonedCanister") as WorldItem
	if made == null or not point.is_dry:
		return false
	beats.append("siphoned")
	players[0].inventory.pick_up(made)
	await _hold(players[0], _uaz().get_node(^"FillerPad") as RepairPoint, VehicleRules.pour_seconds(FuelCan.litres_of(made)))
	beats.append("poured")
	return N3Rules.fuel_ready(_uaz().fuel.litres)


## The driver cranks the UAZ (a hold on E in the seat) and the car goes along the road to the post.
func drive_to_the_post() -> bool:
	var uaz: Vehicle = _uaz()
	uaz.occupants[0] = players[0].get_multiplayer_authority()
	for index: int in range(1, mini(players.size(), 3)):
		uaz.occupants[index] = players[index].get_multiplayer_authority()
	uaz._begin_crank()
	await pass_seconds(VehicleRules.CRANK_SECONDS + 0.5)
	if uaz.engine != Vehicle.EngineState.RUNNING:
		return false
	beats.append("cranked")
	# The road: along the village street, then the post road to the parking slab.
	var path: PackedVector3Array = PackedVector3Array([uaz.global_position, Vector3(0.0, 0.1, -320.0)])
	for point: Vector3 in N3Rules.POST_ROAD.slice(1):
		path.append(point + Vector3(0.0, 0.1, 0.0))
	path.append(N3Rules.POST_CENTRE + Vector3(-20.0, 0.1, 18.0))
	var length: float = PathWalker.length(path)
	var travelled: float = 0.0
	while travelled < length:
		travelled = minf(travelled + DRIVE_SPEED * STEP, length)
		uaz.global_position = PathWalker.point_at(path, travelled)
		for index: int in players.size():
			_put(players[index], uaz.global_position + Vector3(0.0, 0.8, 0.0))
		await _step()
	await until(N3Rules.Phase.DRIVE, 5.0)
	beats.append("drive")
	for index: int in uaz.occupants.size():
		uaz.occupants[index] = 0
	_put_all(N3Post.at(0.0, 2.0, 0.3))
	var arrived: bool = await until(N3Rules.Phase.POST, 5.0)
	beats.append("post")
	return arrived


## At the TV: the camcorder in the hands, the clips on the tape (`[[category, quality], ...]`), a 2 s hold. Returns
## true when the story took the showing.
func show_tape(clips: Array[Array]) -> bool:
	var log: TapeLog = TapeLog.current
	for clip: Array in clips:
		log.add_scripted_clip(int(clip[0]), int(clip[1]), [] as Array[Image])
	# The emptied canister is heavy and fills the hands: the player puts everything down first.
	players[0].inventory.drop_all()
	var camcorder: WorldItem = ITEM.instantiate() as WorldItem
	camcorder.name = "BotCamcorder"
	camcorder.data = CAMCORDER
	level.add_child(camcorder)
	players[0].inventory.pick_up(camcorder)
	# Picked up into the backpack; the screen wants it in the hand.
	players[0].inventory.ask_take_out(camcorder)
	var tv: TapeScreen = level.get_node(^"PoliceTV") as TapeScreen
	_put(players[0], tv.global_position + Vector3(0.0, -0.4, 1.4))
	await _step(0.1)
	var use: Interactable = tv.get_node(^"Interactable") as Interactable
	use.set_holding(players[0], true)
	await pass_seconds(TapeScreen.CONNECT_SECONDS + HOLD_MARGIN)
	use.set_holding(players[0], false)
	beats.append("shown")
	return story.was_shown


## Silence instead of a showing: the officers decide after their own timeout.
func stay_silent() -> void:
	await pass_seconds(N3Rules.NO_SHOW_VERDICT + 2.0)
	beats.append("silent")


## The verdict, the walk-out to the Niva (the team follows) and the attack until the run begins.
func follow_the_officers_and_survive_the_attack() -> bool:
	await until(N3Rules.Phase.WALK_OUT, 30.0)
	beats.append("walk_out")
	var niva: Vehicle = level.get("niva") as Vehicle
	_put_all(niva.global_position + Vector3(-5.0, 0.0, 4.0))
	await until(N3Rules.Phase.ATTACK, 40.0)
	beats.append("attack")
	var spent: float = 0.0
	while story.phase < N3Rules.Phase.RUN and spent < N3Rules.ATTACK_SAFE_UNTIL + 10.0:
		await _step()
		spent += STEP
	beats.append("run")
	return story.phase >= N3Rules.Phase.RUN


## Everybody runs to the trail head; the chapter ends.
func run_into_the_forest() -> bool:
	_put_all(N3Rules.TRAILHEAD_AT + Vector3(0.0, 0.5, 0.0))
	var spent: float = 0.0
	while not story.is_finished and spent < N3Rules.END_COUNTDOWN + 5.0:
		await _step()
		spent += STEP
	beats.append("forest")
	return story.is_finished
