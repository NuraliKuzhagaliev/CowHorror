class_name FarmerWords
extends Node
## Host: what the team whispers about the farmer when it has just learned something of him, each thing once a night. The
## moments are his (`FarmsteadFarmer`'s signals); who speaks is whoever was in it.

const GOES_AFTER: float = 2.6

var _farmer: FarmsteadFarmer
var _said: Dictionary[String, bool] = {}


static func create(farmer: FarmsteadFarmer) -> FarmerWords:
	var words: FarmerWords = FarmerWords.new()
	words.name = "Words"
	words._farmer = farmer
	farmer.add_child(words)
	return words


func _ready() -> void:
	_farmer.visit_survived.connect(func(spot: HideSpot) -> void: _say("HIM_GOES", spot.global_position, GOES_AFTER))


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
