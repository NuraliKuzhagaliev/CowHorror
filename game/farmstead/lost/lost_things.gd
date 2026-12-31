class_name LostThings
extends Node
## What the truck still needs and somebody has lost (the owner, 2026-12-31): caught, dead, dropped in a fright, it may lie
## anywhere, and nobody finds a bunch of keys in the dark. So:
## at once the notebook says by which building it lies, and falling it comes to lie where a friend can walk (`SoftFall`);
## in the beam of a torch it glints (`ItemGlint`);
## and when nobody has been near it for some minutes the farmer, who keeps his place tidy, has picked it up and hung it on
## the nail of whoever lost it, on his board across from the cages. The host decides; where a thing lies every peer knows.

## Item (`FarmsteadScene.parts`) -> the step of the truck it is for: once that is done nobody misses it.
const NEEDED_FOR: Dictionary[String, FarmsteadRules.Step] = {
	"pickup_fuel": FarmsteadRules.Step.FUEL, "pickup_battery": FarmsteadRules.Step.BATTERY, "pickup_jack": FarmsteadRules.Step.JACK_UP,
	"wrench": FarmsteadRules.Step.NUTS, "pickup_wheel": FarmsteadRules.Step.WHEEL_ON, "pickup_belt": FarmsteadRules.Step.BELT,
	"pickup_keys": FarmsteadRules.Step.KEYS,
}
## What of each catches the light: a ring of keys, two poles, the rim.
const GLINTS: Dictionary[String, Color] = {
	"pickup_fuel": Color(1.0, 0.62, 0.42), "pickup_battery": Color(0.82, 0.88, 1.0), "pickup_jack": Color(1.0, 0.72, 0.5),
	"wrench": Color(0.86, 0.93, 1.0), "pickup_wheel": Color(0.86, 0.93, 1.0), "pickup_belt": Color(0.7, 0.8, 0.86),
	"pickup_keys": Color(1.0, 0.94, 0.74),
}
const KEYS: String = "pickup_keys"
const LINE: String = "FST_LOST_LINE"
const TIDIED: String = "FST_HINT_TIDIED"
## Moved by less than this it still lies where it has always been (along the ground, and up or down).
const STILL_THERE: Vector2 = Vector2(1.5, 1.0)
const LOOK_EVERY: float = 0.5
## Nobody has been near it for so long altogether, no nearer than this: he has found it first.
const TIDIES_AFTER: float = 180.0
const NOBODY_WITHIN: float = 15.0
## By the truck the team keeps its things: he does not touch them there (metres round the garage).
const ROUND_THE_GARAGE: float = 1.5
## He is seen, or a thing that goes and comes: from so far, in so wide a view (the cosine). So near one would hear him.
const SEEN_WITHIN: float = 45.0
const SEEN_AHEAD: float = 0.4
const HEARD_WITHIN: float = 9.0
## The plates of the board knock when he hangs something up; heard all over the yard, and then the thing itself.
const KNOCK_REACH: float = 90.0
const THING_AFTER: float = 0.7
## Slower than this it has come to rest.
const RESTS: float = 0.05

## Host: item -> how long nobody has been near it.
var alone_for: Dictionary[String, float] = {}
## Host: item -> the character who had it last.
var lost_by: Dictionary[String, int] = {}

var _parts: Dictionary[String, WorldItem]
var _story: FarmsteadStory
var _pickup: FarmPickup
var _cages: FarmCages
var _carry: FarmCarry
var _farmer: FarmsteadFarmer
var _board: HerdBoard
var _belt: BeltKey
var _garage: AABB
var _glints: Dictionary[String, ItemGlint] = {}
var _look_in: float = 0.0


static func create(level: Node3D, parts: Dictionary[String, WorldItem], others: Dictionary) -> LostThings:
	var lost: LostThings = LostThings.new()
	lost.name = "LostThings"
	lost._parts = parts
	lost._story = others["story"] as FarmsteadStory
	lost._pickup = others["pickup"] as FarmPickup
	lost._cages = others["cages"] as FarmCages
	lost._carry = others["carry"] as FarmCarry
	lost._farmer = others["farmer"] as FarmsteadFarmer
	lost._board = others["board"] as HerdBoard
	lost._belt = others["belt"] as BeltKey
	for plan: Array in RoomPlans.FARM:
		if plan[0] == "garage":
			lost._garage = AABB(plan[1] as Vector3, (plan[2] as Vector3) - (plan[1] as Vector3)).grow(ROUND_THE_GARAGE)
	level.add_child(lost)
	return lost


func _ready() -> void:
	add_to_group(&"stateful")
	for called: String in _parts:
		_glints[called] = ItemGlint.on(_parts[called], GLINTS[called])


func _enter_tree() -> void:
	Inventory.falls_to = floors_for


func _exit_tree() -> void:
	if Inventory.falls_to == floors_for:
		Inventory.falls_to = Callable()


# ---- where things are -------------------------------------------------------------------------------------------------

## Every peer: the truck needs it still, and it lies about somewhere else than at first.
func is_astray(called: String) -> bool:
	var item: WorldItem = _parts[called]
	if item.state != WorldItem.State.IN_WORLD or item.dormant or not is_needed(called):
		return false
	var off: Vector3 = item.global_position - item.home
	return Vector2(off.x, off.z).length() > STILL_THERE.x or absf(off.y) > STILL_THERE.y


func is_needed(called: String) -> bool:
	return not _pickup.done.has(int(NEEDED_FOR[called]))


## The keys lie in his den because he left them there: the story tells of that itself.
func _is_his_doing(called: String) -> bool:
	return called == KEYS and _belt != null and _belt.at == UndergroundRules.KeyAt.DEN


func is_carried(called: String) -> bool:
	return _parts[called].state == WorldItem.State.HELD


## The parts of the truck (`FarmsteadRules.PARTS`, and the spanner) that somebody has with them: all there is to look for.
func carried_parts() -> Array[StringName]:
	var found: Array[StringName] = []
	for called: String in NEEDED_FOR:
		if is_needed(called) and is_carried(called):
			found.append(&"spanner" if called == "wrench" else StringName(called.trim_prefix("pickup_")))
	# The wheel is two things: whoever has one of them still looks for the other.
	if found.has(&"wheel") and is_needed("pickup_jack") and not found.has(&"jack"):
		found.erase(&"wheel")
	elif found.has(&"jack") and is_carried("pickup_wheel") and not found.has(&"wheel"):
		found.append(&"wheel")
	return found


## Host: what the notebook says of it, {} when it is not astray.
func line_for(called: String) -> Dictionary:
	if not is_astray(called) or _is_his_doing(called):
		return {}
	var item: WorldItem = _parts[called]
	if FarmsteadRules.corn_at(item.global_position) != FarmsteadRules.Corn.SAFE:
		# Out in the corn it is hers: nobody is sent there, and in half a minute it is back where it was (KeyItemKeeper).
		return {}
	var place: String = FarmPlaces.BY_THE_BOARD if item.is_hung else FarmPlaces.name_at(item.global_position)
	return {"text": LINE, "codes": {"thing": item.data.name_key, "place": place}}


func lines() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for called: String in NEEDED_FOR:
		var line: Dictionary = line_for(called)
		if not line.is_empty():
			found.append(line)
	return found


## Host: a floor for each thing that falls out of the hands of somebody who is caught or dies.
func floors_for(player: Player, count: int) -> Array[Vector3]:
	var fall: SoftFall = SoftFall.new(player.get_world_3d(), get_tree(), _story.nav_map())
	var first: Vector3 = fall.floor_for(player)
	var found: Array[Vector3] = []
	for index: int in count:
		found.append(fall.beside(first, index))
	return found


# ---- every half a second ------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	for called: String in _glints:
		_glints[called].is_wanted = is_astray(called)
		_glints[called].lamplight = _board.lamplight_on if _parts[called].is_hung else Callable()
	if multiplayer.is_server():
		tick(LOOK_EVERY)


## Host.
func tick(delta: float) -> void:
	for called: String in _parts:
		_mind(called, delta)
	_story.tell_of_the_lost()


func _mind(called: String, delta: float) -> void:
	var item: WorldItem = _parts[called]
	if item.state == WorldItem.State.HELD:
		var bearer: Player = item._holder()
		if bearer != null:
			lost_by[called] = bearer.character
	if not is_astray(called) or item.is_hung or not _may_be_his(called):
		alone_for.erase(called)
		return
	if _is_somebody_near(item.global_position):
		return
	alone_for[called] = float(alone_for.get(called, 0.0)) + delta
	if alone_for[called] >= TIDIES_AFTER and _is_he_free() and not _is_watched(item.global_position) and not _is_board_watched():
		_tidy(called)


## He goes about his place, and it lies where he goes: not beside the truck, not in the corn, not at his own den.
func _may_be_his(called: String) -> bool:
	var item: WorldItem = _parts[called]
	return (_story.phase == FarmsteadStory.Phase.SEARCH or _story.phase == FarmsteadStory.Phase.KEY) and not _is_his_doing(called) \
		and not _garage.has_point(item.global_position) and FarmsteadRules.corn_at(item.global_position) == FarmsteadRules.Corn.SAFE \
		and item.linear_velocity.length() < RESTS


## Not while he hunts or has somebody in his hands, nor while he hangs as a coat, sits in his den or is on his way there: he is in one place.
func _is_he_free() -> bool:
	return _farmer.is_active and not _farmer.is_hunting() and not _carry.is_on() and not _farmer.is_lurking() and not _farmer.stand.is_awaited


func _is_somebody_near(at: Vector3) -> bool:
	return _awake().any(func(player: Player) -> bool: return player.global_position.distance_to(at) <= NOBODY_WITHIN)


func _awake() -> Array[Player]:
	return Graybox.players(get_tree()).filter(func(player: Player) -> bool: return not player.is_asleep and player.carrier == null)


func _is_watched(at: Vector3) -> bool:
	return _awake().any(func(player: Player) -> bool: return _looks_towards(player, at) and _has_clear_sight(player, at))


static func _looks_towards(player: Player, at: Vector3) -> bool:
	var eyes: Transform3D = player.view_transform()
	var to: Vector3 = at - eyes.origin
	return to.length() <= SEEN_WITHIN and (-eyes.basis.z).dot(to.normalized()) >= SEEN_AHEAD


static func _has_clear_sight(player: Player, at: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(player.view_transform().origin, at + Vector3.UP * 0.15, 1)
	return player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Whoever is about in the barn would hear and see him at it. A prisoner opposite is always near: it is enough that they
## sleep or look away (the bars stop a ray, not the eyes).
func _is_board_watched() -> bool:
	var before_it: Vector3 = _board.global_position + _board.global_basis.z * 0.3
	for player: Player in _awake():
		var is_near: bool = player.global_position.distance_to(_board.global_position) <= HEARD_WITHIN
		if is_near and (not _cages.is_held(player.get_multiplayer_authority()) or _looks_towards(player, before_it)):
			return true
	return _is_watched(before_it) or _is_watched(before_it + Vector3.DOWN * 1.2)


## Host: he has found it and put it where he keeps what belongs to this one of his herd.
func _tidy(called: String) -> void:
	var item: WorldItem = _parts[called]
	alone_for.erase(called)
	var there: Array[WorldItem] = []
	there.assign(_parts.values().filter(func(other: WorldItem) -> bool: return other.is_hung))
	item.hang_up(_board.place_for(_number_for(called), called, item.data, there))
	_apply_tidied.rpc(called)
	_story.tell_of_the_lost()
	if Notebook.current != null:
		Notebook.current.give_hint(TIDIED)


## The number of whoever lost it, also when they have left the game. Not known (an old save): the first of the team.
func _number_for(called: String) -> int:
	var character: int = lost_by.get(called, -1)
	if character < 0:
		for player: Player in Graybox.players(get_tree()):
			character = player.character if character < 0 else mini(character, player.character)
	return EarTag.number_of(maxi(character, 0)).to_int()


@rpc("authority", "call_local", "reliable")
func _apply_tidied(called: String) -> void:
	_board.knock(KNOCK_REACH)
	if not _parts.has(called):
		return
	var sound: String = _parts[called].data.impact_sound
	get_tree().create_timer(THING_AFTER, false).timeout.connect(func() -> void:
		Sfx.play_at(self, sound, _board.global_position, 2.0, 0.85, KNOCK_REACH))


# ---- checkpoints ----------------------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"alone_for": alone_for.duplicate(), "lost_by": lost_by.duplicate()}


## Host: the things themselves are put back by their own saves.
func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	alone_for.clear()
	lost_by.clear()
	for called: String in _parts:
		var alone: Variant = _of(state, "alone_for", called)
		if alone != null and is_finite(float(alone)):
			alone_for[called] = clampf(float(alone), 0.0, TIDIES_AFTER)
		var who: Variant = _of(state, "lost_by", called)
		if who != null and is_finite(float(who)):
			lost_by[called] = clampi(int(who), 0, PlayerRegistry.CHARACTERS.size() - 1)


## A number of the save, or null.
static func _of(state: Dictionary, table: String, called: String) -> Variant:
	var saved: Variant = state.get(table)
	var value: Variant = (saved as Dictionary).get(called) if saved is Dictionary else null
	return value if value is float or value is int else null
