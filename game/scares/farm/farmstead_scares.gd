class_name FarmsteadScares
extends Node
## The scares of the farm that answer to what somebody does there (docs/SCARES.md, section 5, chapter 2): the host watches the fridge, the
## wardrobes, the coat, the niche, the den and the starter, asks the rules and the evening's rhythm, and lets the director play the card.
## Every one of them may be refused, and then nothing at all is missing: no way, no thing and no goal hangs on them.

const NODE_NAME: String = "FarmsteadScares"
const LOOK_EVERY: float = 0.1
## Whoever has a hand on the fridge stands no further from it than this; turned away, no further than that.
const AT_FRIDGE: Vector3 = Vector3(65.2, 1.5, -46.85)
const FRIDGE_NEAR: Vector2 = Vector2(2.6, 3.4)
## Further from it than this he has left the kitchen, and she lets him go.
const FRIDGE_GONE: float = 6.0
## It stands open and somebody looks into it: so straight (cosine), for so long, and going away counts. A hand on its door or what
## lies in it counts at once.
const LOOKS_IN: float = 0.7
const LOOKED_IN: float = 0.4
## Turned away: so far off his view it is (cosine).
const TURNED: float = 0.1

var director: ScareDirector
var asel: Asel
## How often somebody has hidden, and how often when the fridge had just been (-1 before it).
var hidings: int = 0
var hidings_at_fridge: int = -1

var _level: Node3D
var _story: FarmsteadStory
var _hunters: FarmHunters
var _furniture: Openables
var _fridge: AselFridge
var _look_in: float = 0.0
## Host: whoever has looked into the open fridge (or had a hand in it), and for how long.
var _looks: Dictionary[int, float] = {}
## Host: what lay in it a moment ago.
var _lay_in: Dictionary[WorldItem, bool] = {}
var _wardrobe: AselWardrobe
var _niche: AselNiche
var lurk: DenLurk
var _match: DenMatch
var _belt: BeltKey
var glass: FarmerAtGlass
var _pickup: FarmPickup
var hook: CoatHook
## Those that lie in wait at places of their own (docs/SCARES.md, section 8).
var ambushes: Ambushes
## Nothing lies in wait for whoever has only just come back (seconds).
const SETTLES: float = 20.0
## One evening has the coat or the hand from the hollow, not both: the id of the one it is.
var one_of_two: String = ""
var _by_coat: int = 0
var _is_by_coat: bool = false
var _tries: int = 0
## Host: how often somebody has gone by each hollow, and who is before it now.
var _gone_by: Dictionary[String, int] = {}
var _before_it: Dictionary[String, bool] = {}
## Host: whoever is in a hiding place, and for how long.
var _hidden_for: Dictionary[int, float] = {}
## Host: seconds since somebody was caught or she was there.
var _since_hit: float = INF
var _warm: Array[Resource] = []


static func create(level: Node3D, farm: Node3D, scares: ScareDirector, story: FarmsteadStory, hunters: FarmHunters, furniture: Openables) -> FarmsteadScares:
	var made: FarmsteadScares = FarmsteadScares.new()
	made.name = NODE_NAME
	made._level = level
	made.director = scares
	made._story = story
	made._hunters = hunters
	made._furniture = furniture
	made.asel = Asel.make()
	level.add_child(made.asel)
	level.add_child(FoodNote.make())
	made._niche = AselNiche.new()
	made._niche.furnish(level, farm)
	made.lurk = DenLurk.create(level, farm, hunters.farmer)
	made.hook = CoatHook.create(level, hunters.farmer)
	level.add_child(made)
	return made


func _ready() -> void:
	add_to_group(&"stateful")
	_warm = FarmScareSounds.warm()
	_fridge = AselFridge.new()
	_fridge.asel = asel
	_fridge.furniture = _furniture
	director.add(_fridge)
	_wardrobe = AselWardrobe.new()
	_wardrobe.asel = asel
	_wardrobe.furniture = _furniture
	_wardrobe.hunters = _hunters
	director.add(_wardrobe)
	_niche.asel = asel
	director.add(_niche)
	var coat: CoatComesOff = CoatComesOff.new()
	coat.hook = hook
	director.add(coat)
	one_of_two = the_older_of_two()
	_match = DenMatch.new()
	_match.lurk = lurk
	director.add(_match)
	_belt = (_level.get(&"under") as FarmUnderground).belt
	_belt.left_in_den.connect(_on_left_in_den)
	_belt.taken.connect(_strike)
	_pickup = _level.get(&"pickup") as FarmPickup
	glass = FarmerAtGlass.create(_level, _hunters.farmer, _pickup.vehicle)
	var palm: StarterPalm = StarterPalm.new()
	palm.glass = glass
	director.add(palm)
	BedGuest.create(_pickup.vehicle as PickupTruck, _level.get(&"finale") as FarmFinale, asel, director.kit, _pickup.cloth())
	_pickup.vehicle.engine_changed.connect(_on_engine)
	_furniture.used.connect(_on_used)
	ScareWarmUp.show_once(_level, asel)
	var letter: YourLetter = YourLetter.new()
	letter.furniture = _furniture
	ambushes = Ambushes.create(_level, director, [FourthCarcass.new(), letter, TheFitting.new(), UnderTheBed.new(), HeRuns.new()], may_ambush)
	ambushes.settles = SETTLES


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	var team: Array[Player] = director.team()
	_since_hit = 0.0 if director.is_playing() or team.any(func(player: Player) -> bool: return player.carrier != null) else _since_hit + delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_watch_the_fridge(LOOK_EVERY)
		_watch_the_wardrobes(LOOK_EVERY)
		_watch_the_hollows()
		_watch_the_den(LOOK_EVERY)
		_watch_the_coat(LOOK_EVERY)


## Nothing of these beside what the evening has going on, nor while he counts in his den: whoever crawls for his life has enough.
func _is_free() -> bool:
	return director.is_free() and not lurk.is_counting()


## Before the farmer is home, or while he is well away from the place; not while one of them already has somebody in hand.
func may_ambush(at: Vector3) -> bool:
	var farmer: FarmsteadFarmer = _hunters.farmer
	if _story.phase not in [FarmsteadStory.Phase.LOOK, FarmsteadStory.Phase.SEARCH, FarmsteadStory.Phase.KEY, FarmsteadStory.Phase.START] or lurk.is_counting() or glass.is_on():
		return false
	return not farmer.is_active or farmer.global_position.distance_to(at) >= Ambushes.HE_IS_OFF


func _has_been(id: String) -> bool:
	return ScareDirector.evening.has(id)


# ---- the fridge ---------------------------------------------------------------------------------------------------------

## The hand on the door decides, and nothing it would have to wait for: no time, no rhythm of the evening. What really is in
## the way (a chase, a scene, another scare, the farmer beside it) leaves it for the next time.
func may_fridge() -> bool:
	var is_before_him: bool = _story.phase == FarmsteadStory.Phase.LOOK
	if _has_been(AselFridge.ID) or not director.is_clear() or lurk.is_counting() or not (is_before_him or _story.phase == FarmsteadStory.Phase.SEARCH):
		return false
	return FarmScareRules.may_fridge(is_before_him, _hunters.farmer.global_position.distance_to(AT_FRIDGE))


## Host: a hand on its door.
func _on_used(part: Openables.Part, player: Player) -> void:
	if player == null or _furniture.furniture_of(part.id) != AselFridge.FURNITURE:
		return
	if part.state == Openables.State.OPEN:
		_looks[player.get_multiplayer_authority()] = LOOKED_IN
		if may_fridge():
			_hold_breath.rpc()
	elif part.state == Openables.State.SHUT:
		_looks.clear()
		_startle(player)


## Somebody has looked in, or has taken what lay there, and goes away without shutting it.
func _watch_the_fridge(delta: float) -> void:
	if _has_been(AselFridge.ID):
		return
	_watch_its_loot()
	if not _fridge.is_open():
		_looks.clear()
		return
	for player: Player in director.team():
		var peer: int = player.get_multiplayer_authority()
		var eyes: Transform3D = player.view_transform()
		var to: Vector3 = AT_FRIDGE - eyes.origin
		var straight: float = (-eyes.basis.z).dot(to.normalized())
		if not player.has_free_hands() or to.length() > FRIDGE_GONE:
			_looks.erase(peer)
		elif to.length() <= FRIDGE_NEAR.x and straight >= LOOKS_IN:
			_looks[peer] = _looks.get(peer, 0.0) + delta
		elif _looks.get(peer, 0.0) >= LOOKED_IN and (straight < TURNED or to.length() > FRIDGE_NEAR.y):
			_looks.erase(peer)
			_startle(player)


func _watch_its_loot() -> void:
	for item: WorldItem in (_level.get(&"fridge") as FridgeStore).items.values():
		if not is_instance_valid(item):
			continue
		if _lay_in.get(item, false) and item.state == WorldItem.State.HELD:
			_looks[item.holder_id] = LOOKED_IN
		_lay_in[item] = item.state == WorldItem.State.IN_WORLD and not item.dormant and item.global_position.distance_to(AT_FRIDGE) < FRIDGE_NEAR.x


func _startle(victim: Player) -> void:
	if victim.has_free_hands() and may_fridge():
		hidings_at_fridge = hidings
		director.start(AselFridge.ID, victim.get_multiplayer_authority())


## Every peer: the crickets stop while he looks in.
@rpc("authority", "call_local", "reliable")
func _hold_breath() -> void:
	director.kit.hush(0.8, 7.0)


# ---- the wardrobe -------------------------------------------------------------------------------------------------------

func _watch_the_wardrobes(delta: float) -> void:
	for player: Player in director.team():
		var peer: int = player.get_multiplayer_authority()
		if not player.hiding.is_in_spot():
			_hidden_for.erase(peer)
			continue
		if not _hidden_for.has(peer):
			hidings += 1
		_hidden_for[peer] = _hidden_for.get(peer, 0.0) + delta
		if _hidden_for[peer] >= FarmScareRules.NUMBERS[&"wardrobe_hidden"] and may_wardrobe(player):
			_wardrobe.next_spot = player.hiding.spot
			director.start(AselWardrobe.ID, peer)


func may_wardrobe(player: Player) -> bool:
	var spot: HideSpot = player.hiding.spot
	if _has_been(AselWardrobe.ID) or not AselWardrobe.WAYS.has(String(spot.name)) or spot.occupants.size() != 1 or not _is_free():
		return false
	var farmer: FarmsteadFarmer = _hunters.farmer
	# Whom he saw go in he takes out: there is nobody beside them. And nobody sees her come.
	if not farmer.is_active or player.hiding.was_seen_by(farmer.get_instance_id()) or not _looks_away(player, spot):
		return false
	return FarmScareRules.may_wardrobe(
		hidings, hidings - hidings_at_fridge if hidings_at_fridge >= 0 else -1, _since_hit, farmer.global_position.distance_to(spot.global_position)
	)


static func _looks_away(player: Player, spot: HideSpot) -> bool:
	return (-player.view_transform().basis.z).dot(spot.global_basis.x) < 0.4


# ---- the hollow in the passage --------------------------------------------------------------------------------------------

func _watch_the_hollows() -> void:
	for mark: String in _niche.hollows:
		var hollow: Node3D = _niche.hollows[mark]
		var team: Array[Player] = director.team()
		if _before_it.get(mark, false):
			_before_it[mark] = team.any(func(player: Player) -> bool: return absf(AselNiche.along(hollow, player.global_position)) < AselNiche.GONE_BY)
			continue
		for player: Player in team:
			if _gone_by.get(mark, 0) >= 1 and AselNiche.comes_up(hollow, player) and may_niche(hollow):
				_niche.next_hollow = hollow
				director.start(AselNiche.ID, player.get_multiplayer_authority())
		if team.any(func(player: Player) -> bool: return absf(AselNiche.along(hollow, player.global_position)) < AselNiche.COMES_AT.x):
			_before_it[mark] = true
			_gone_by[mark] = _gone_by.get(mark, 0) + 1


func may_niche(hollow: Node3D) -> bool:
	if one_of_two != AselNiche.ID or _has_been(AselNiche.ID) or not _is_free() or not ScareDirector.rhythm.may(ScareRhythm.Kind.MEDIUM):
		return false
	if director.team().any(func(player: Player) -> bool: return player.global_position.distance_to(hollow.global_position) < AselNiche.TAKEN):
		return false
	return _story.phase in [FarmsteadStory.Phase.SEARCH, FarmsteadStory.Phase.KEY, FarmsteadStory.Phase.START] \
		and _hunters.farmer.global_position.distance_to(hollow.global_position) >= FarmScareRules.NUMBERS[&"niche_he_is_off"]


# ---- the coat upstairs ----------------------------------------------------------------------------------------------------

## The one this table has not had for longer; both new: whichever it is.
func the_older_of_two() -> String:
	var coat: int = director.memory.age_of(CoatComesOff.ID)
	var hand: int = director.memory.age_of(AselNiche.ID)
	if coat == hand:
		return CoatComesOff.ID if randi() % 2 == 0 else AselNiche.ID
	return CoatComesOff.ID if coat < hand else AselNiche.ID


func _watch_the_coat(delta: float) -> void:
	var team: Array[Player] = director.team()
	if director.playing() == CoatComesOff.ID:
		return
	if hook.step == CoatHook.Step.HANGS:
		_while_he_hangs(team, delta)
		return
	if _is_by_coat:
		_is_by_coat = team.any(func(player: Player) -> bool: return absf(hook.along(player.global_position)) < CoatHook.GONE_BY)
	elif team.any(func(player: Player) -> bool: return absf(hook.along(player.global_position)) < CoatHook.BEFORE_IT):
		_is_by_coat = true
		_by_coat += 1
	if may_coat() and hook.may_hang(team):
		hook.walk_up()


func may_coat() -> bool:
	return one_of_two == CoatComesOff.ID and not _has_been(CoatComesOff.ID) and _by_coat >= int(FarmScareRules.NUMBERS[&"coat_gone_by"]) \
		and _since_hit >= FarmScareRules.NUMBERS[&"coat_after_hit"] and director.is_free() and not lurk.is_wanted() and not glass.is_on() \
		and _story.phase in [FarmsteadStory.Phase.SEARCH, FarmsteadStory.Phase.KEY] and ScareDirector.rhythm.may(ScareRhythm.Kind.MEDIUM)


func _while_he_hangs(team: Array[Player], delta: float) -> void:
	var is_wanted: bool = _hunters.farmer.is_active and _hunters.farmer.state == Zorka.State.PATROL and not lurk.is_wanted() \
		and _story.phase in [FarmsteadStory.Phase.SEARCH, FarmsteadStory.Phase.KEY]
	var victim: Player = hook.who_is_his(team, delta)
	if victim != null and not _may_come_off():
		# Too soon after something else: he hangs on, and whoever is by him now is let go by.
		hook.let_be()
	elif victim != null:
		director.start(CoatComesOff.ID, victim.get_multiplayer_authority())
	elif not is_wanted or hook.has_waited(FarmScareRules.NUMBERS[&"coat_waits"]) and hook.is_unseen(team):
		hook.stop()


## He has hung there for a while: the evening's rhythm is asked once more.
func _may_come_off() -> bool:
	return director.is_free() and ScareDirector.rhythm.may(ScareRhythm.Kind.MEDIUM)


# ---- his den -------------------------------------------------------------------------------------------------------------

## He has left the key where they will look for it. He has not gone away: he puts out the lamp and sits down.
func _on_left_in_den() -> void:
	if multiplayer.is_server() and not _has_been(DenMatch.ID):
		lurk.go_there()


func _watch_the_den(delta: float) -> void:
	if not lurk.is_wanted() or director.playing() == DenMatch.ID:
		return
	if lurk.is_counting() or lurk.step == DenLurk.Step.MATCH:
		if _story.phase not in [FarmsteadStory.Phase.KEY, FarmsteadStory.Phase.START] or not lurk.count_on():
			lurk.stop()
		return
	if _belt.at == UndergroundRules.KeyAt.TAKEN and lurk.step == DenLurk.Step.SITS and lurk.nearest_in_room() != null:
		# Something else of the evening was going on when the key was taken.
		_strike(lurk.nearest_in_room())
		return
	if _belt.at != UndergroundRules.KeyAt.DEN and not director.is_playing() or _story.phase != FarmsteadStory.Phase.KEY or not lurk.tick(delta):
		lurk.stop()
		return
	var seen_by: Player = lurk.who_sees_him(director.team(), delta)
	if seen_by != null:
		_strike(seen_by)


## The key is off its place, or a torch is on him.
func _strike(player: Player) -> void:
	if not multiplayer.is_server() or director.is_playing() or lurk.step != DenLurk.Step.SITS:
		return
	if _has_been(DenMatch.ID) or _since_hit < FarmScareRules.NUMBERS[&"match_after_hit"] or CutscenePlayer.is_any_running():
		# He sits a step away in the dark all the same, and nobody knew: a match, his face, no blow; then he counts as ever, and they have their start.
		lurk.light_up(player)
		return
	director.start(DenMatch.ID, player.get_multiplayer_authority())


# ---- the starter ---------------------------------------------------------------------------------------------------------

## The engine has coughed and is off again: that was a try. The first brings him past the gate, the second to the window.
func _on_engine(state: int) -> void:
	if not multiplayer.is_server():
		return
	if state != Vehicle.EngineState.OFF or _story.phase != FarmsteadStory.Phase.START or _pickup.vehicle.coughs_left >= FarmsteadRules.COUGHS:
		if state == Vehicle.EngineState.RUNNING:
			_tries = 0
			glass.stop()
		return
	_tries += 1
	if _tries == 1 and may_starter():
		glass.pass_by()
	elif _tries >= 2 and glass.is_on():
		_to_the_window()


## Somebody is at the wheel, he is not after anybody, and nobody sees that he comes.
func may_starter() -> bool:
	var farmer: FarmsteadFarmer = _hunters.farmer
	if _has_been(StarterPalm.ID) or not director.is_free() or _since_hit < FarmScareRules.NUMBERS[&"starter_after_hit"] or _pickup.vehicle.driver() == 0:
		return false
	if not farmer.is_active or farmer.stand.is_on() or farmer.is_hunting():
		return false
	return _is_unseen(farmer.global_position) and _is_unseen(FarmerAtGlass.PASSES_FROM)


func _is_unseen(feet: Vector3) -> bool:
	return not director.team().any(func(player: Player) -> bool:
		return InSight.sees(player, feet + Vector3.UP * 1.6, 60.0, 0.3) or player.global_position.distance_to(feet) < 5.0)


## Whoever stands beside the truck and looks that way would see him come out of nothing: then he does not come.
func _to_the_window() -> void:
	var driver: int = _pickup.vehicle.driver()
	var at: Vector3 = _pickup.vehicle.to_global(FarmerAtGlass.AT_WINDOW)
	var is_in_the_way: bool = director.team().any(func(player: Player) -> bool:
		return not _pickup.vehicle.occupants.has(player.get_multiplayer_authority()) and (player.global_position.distance_to(at) < 1.6 or InSight.sees(player, at + Vector3.UP * 1.6, 12.0, 0.4)))
	if driver == 0 or is_in_the_way or not director.is_free() or _has_been(StarterPalm.ID):
		glass.stop()
		return
	director.start(StarterPalm.ID, driver)


# ---- a saved game -------------------------------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"hidings": hidings, "hidings_at_fridge": hidings_at_fridge, "gone_by": _gone_by, "one_of_two": one_of_two, "by_coat": _by_coat}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	_looks.clear()
	_since_hit = 0.0
	lurk.stop()
	glass.stop()
	hook.stop()
	_tries = 0
	_by_coat = _whole(state.get("by_coat"), 0)
	if str(state.get("one_of_two", "")) in [CoatComesOff.ID, AselNiche.ID]:
		one_of_two = str(state["one_of_two"])
	hidings = _whole(state.get("hidings"), 0)
	hidings_at_fridge = mini(_whole(state.get("hidings_at_fridge"), -1), hidings)
	var gone_by: Variant = state.get("gone_by")
	for mark: String in AselNiche.NICHES:
		_gone_by[mark] = _whole((gone_by as Dictionary).get(mark) if gone_by is Dictionary else 0, 0)


static func _whole(stored: Variant, other: int) -> int:
	return clampi(int(stored), other, 9999) if (stored is int or stored is float) and is_finite(float(stored)) else other
