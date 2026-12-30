class_name ScareCard
extends RefCounted
## One scare that is not a scene of the story (docs/SCARES.md, section 5: the odd things, the false alarms, some medium ones). A new one is a class of its own with an `id`, handed to
## ScareDirector.add() on EVERY peer when the level is built. The host asks `is_ready` and `pick_victim`; then every peer calls
## `begin`, `tick` and `end` with the same victim, place and seed. What happens is looks and sound only: a card never kills, never moves a player,
## never touches the story.

## Alone: nobody else within this (metres).
const ALONE_FROM: float = 9.0

## A word of small letters, digits and _: it is kept in the profile.
var id: String = ""
var kind: ScareRhythm.Kind = ScareRhythm.Kind.ODD
## Where it comes from, as the victim stands: never twice running from the same side.
var way: ScareRhythm.Way = ScareRhythm.Way.NONE
## What one would say it was (&"face", &"hand"): never the same twice running either.
var sort: StringName = &""
## Seconds between its conditions being met and its beginning, drawn between the two: nobody learns the moment.
var delay: Vector2 = Vector2(0.0, 20.0)
## It is over after so many seconds, whatever it does.
var longest: float = 12.0
## It begins with a hush (every third of those is let pass empty).
var has_hush: bool = false


## Host: may it come now? Place, condition, what they carry. Asked twice a second, and once more when the delay is over.
func is_ready(_run: ScareRun) -> bool:
	return true


## Host: whom it is for; null: nobody fits just now. Never the first through a door: who is alone, else who is last.
func pick_victim(run: ScareRun) -> Player:
	return loneliest(run.team())


## Host: where it happens (world), if that has to be the same for all. Asked after the victim is chosen.
func pick_place(_run: ScareRun) -> Transform3D:
	return Transform3D.IDENTITY


## Every peer: it begins. `run.is_mine()` on the victim's own machine.
func begin(_run: ScareRun) -> void:
	pass


## Every peer, every frame. True: it is over.
func tick(_run: ScareRun, _delta: float) -> bool:
	return true


## Every peer: it is over, or cut short (the victim has left, a chase has begun): put everything back.
func end(_run: ScareRun) -> void:
	pass


## True when something of it stays in the world (a hand print, a turned doll): then `settle` is called for whoever
## comes later and after a save.
func leaves_something() -> bool:
	return false


## Every peer: only what is left of it, without the scare.
func settle(_run: ScareRun) -> void:
	pass


## Who is furthest from the others; alone in the game: that one.
static func loneliest(team: Array[Player]) -> Player:
	var best: Player = null
	var most: float = -1.0
	for player: Player in team:
		var nearest: float = INF
		for friend: Player in team:
			if friend != player:
				nearest = minf(nearest, player.global_position.distance_to(friend.global_position))
		if nearest > most:
			most = nearest
			best = player
	return best


## Whether the place is before somebody's eyes: whatever is to be found later must not appear there. Walls are not asked.
static func is_in_view(team: Array[Player], at: Vector3) -> bool:
	return team.any(func(player: Player) -> bool:
		var eyes: Transform3D = player.view_transform()
		return (-eyes.basis.z).dot((at - eyes.origin).normalized()) > 0.45)


## Whether a light of theirs falls on it: the torch, the phone, the lamp of the bike they ride.
static func is_lit_by(team: Array[Player], at: Vector3) -> bool:
	return team.any(func(player: Player) -> bool:
		var eyes: Transform3D = player.view_transform()
		var to: Vector3 = at - eyes.origin
		var in_hand: float = 22.0 if player.flashlight.is_on else 7.0 if player.pocket_light.is_shining() else 0.0
		if to.length() < in_hand and (-eyes.basis.z).angle_to(to) < 0.3:
			return true
		var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), player.get_tree())
		return bike != null and bike.lamp != null and bike.lamp.is_lit and to.length() < 16.0 and (-bike.global_basis.z).angle_to(to) < 0.3)


static func is_alone(player: Player, team: Array[Player]) -> bool:
	return team.all(func(friend: Player) -> bool: return friend == player or friend.global_position.distance_to(player.global_position) >= ALONE_FROM)
