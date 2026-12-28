class_name FarmerWords
extends Node
## Host: what the team whispers about the farmer when it has just learned something of him, each thing once a night. The
## moments are his (`FarmsteadFarmer`'s signals); who speaks is whoever was in it.

const GOES_AFTER: float = 2.6
const LOOKED_AFTER: float = 2.2
const DUET_AFTER: float = 1.4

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


## Said by the player nearest to `at`, if he has not come back meanwhile.
func _say(key: String, at: Vector3, after: float = 0.0) -> void:
	if _said.has(key) or not multiplayer.is_server():
		return
	_said[key] = true
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
	var narrator: StoryNarrator = _farmer.get_parent().get(&"narrator") as StoryNarrator
	if narrator == null or _farmer.is_hunting():
		_said.erase(key)
		return
	narrator.player_line(key, at)
