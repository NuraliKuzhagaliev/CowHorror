class_name FarmerWords
extends Node
## Host: what the team whispers about the farmer when it has just learned something of him, each thing once a night. The
## moments are his (`FarmsteadFarmer`'s signals); who speaks is whoever was in it.

const GOES_AFTER: float = 2.6
const LOOKED_AFTER: float = 2.2
const DUET_AFTER: float = 1.4
const SLIPPED_AFTER: float = 1.2
const DEAFENED_AFTER: float = 0.7
## Somebody near enough to see what he does (metres), and how long they look first.
const SEES_WORK: float = 32.0
const SEES_HIM_DARK: float = 26.0
const LOOKS_FOR: float = 5.0

var _farmer: FarmsteadFarmer
var _said: Dictionary[String, bool] = {}


static func create(farmer: FarmsteadFarmer) -> FarmerWords:
	var words: FarmerWords = FarmerWords.new()
	words.name = "Words"
	words._farmer = farmer
	farmer.add_child(words)
	return words


func _ready() -> void:
	_farmer.near_miss.connect(_on_near_miss)
	_farmer.wary.changed.connect(_on_wary)
	_farmer.deafened.connect(func(at: Vector3) -> void:
		if _farmer.work.job == FarmerDay.Job.CHOP:
			_say("HIM_AXE", at, DEAFENED_AFTER))
	_farmer.work_begun.connect(_on_work)
	# He gets his hands (`FarmCarry`) after his words.
	_listen_to_his_hands.call_deferred()
	_farmer.visit_survived.connect(func(spot: HideSpot) -> void: _say("HIM_GOES", spot.global_position, GOES_AFTER))


func _on_near_miss(peer: int) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer:
			_say("HIM_NEAR", player.global_position, LOOKED_AFTER)


## He whistles for her: when he breaks off, the bell in the corn stops with him. Told when they know him a little.
func _on_wary(level: int, peer: int) -> void:
	var hunters: FarmHunters = _farmer.get_parent().get(&"hunters") as FarmHunters
	if level == FarmerWary.CALM or not _said.has("HIM_NEAR") or hunters == null or not hunters.cow.voice.ghost.is_finite():
		return
	if _farmer.state == Zorka.State.PATROL and _farmer.throat.is_whistling():
		for player: Player in Graybox.players(get_tree()):
			if player.get_multiplayer_authority() == peer:
				_say("HIM_DUET", player.global_position, DUET_AFTER)


func _listen_to_his_hands() -> void:
	if _farmer.carry != null:
		_farmer.carry.slipped.connect(_on_slipped)


## Said by whoever is free again, once he is after somebody else: even while he hunts.
func _on_slipped(peer: int, at: Vector3) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer:
			_say("HIM_BOTTLE", at, SLIPPED_AFTER, true)


## What they make of his day: what he counts, that he is only an old man, that it is always the same round, and that his
## light has gone out.
func _on_work(job: FarmerDay.Job) -> void:
	var is_dark: bool = FarmerDay.lurks(job, _farmer.day.parts)
	var witness: Player = _nearest_within(SEES_HIM_DARK if is_dark else SEES_WORK)
	if witness == null:
		return
	if is_dark:
		_say("HIM_DARK", witness.global_position, DEAFENED_AFTER)
	elif job == FarmerDay.Job.TALLY:
		_say("HIM_COUNTS", witness.global_position, LOOKS_FOR)
	elif job == FarmerDay.Job.WINDED:
		_say("HIM_WINDED", witness.global_position, LOOKED_AFTER)
	elif _farmer.day.rounds > 0 and _farmer.day.parts < FarmerDay.LATE_FROM:
		_say("HIM_ROUND", witness.global_position, LOOKS_FOR)


func _nearest_within(metres: float) -> Player:
	var found: Player = null
	for player: Player in Graybox.players(get_tree()):
		var gap: float = player.global_position.distance_to(_farmer.global_position)
		if not player.is_dead and gap <= metres and (found == null or gap < found.global_position.distance_to(_farmer.global_position)):
			found = player
	return found


## Said by the player nearest to `at`, if he has not come back meanwhile.
func _say(key: String, at: Vector3, after: float = 0.0, is_hunt_no_matter: bool = false) -> void:
	if _said.has(key) or not multiplayer.is_server():
		return
	_said[key] = true
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
	var narrator: StoryNarrator = _farmer.get_parent().get(&"narrator") as StoryNarrator
	if narrator == null or (_farmer.is_hunting() and not is_hunt_no_matter):
		_said.erase(key)
		return
	narrator.player_line(key, at)
