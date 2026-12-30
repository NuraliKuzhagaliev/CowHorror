class_name ScareRun
extends RefCounted
## One scare as it is being played: what a card is given to work with.

var level: Node3D
var kit: ScareKit
var director: ScareDirector
var victim_id: int = 0
var place: Transform3D = Transform3D.IDENTITY
## The same numbers on every peer.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seconds since it began.
var clock: float = 0.0


## The victim's body on this machine; null when they have left.
func victim() -> Player:
	for player: Player in team():
		if player.get_multiplayer_authority() == victim_id:
			return player
	return null


## Whether the victim sits at this machine.
func is_mine() -> bool:
	return level.multiplayer.get_unique_id() == victim_id


## Everybody alive.
func team() -> Array[Player]:
	return Graybox.players(level.get_tree())
