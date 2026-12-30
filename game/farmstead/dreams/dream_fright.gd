@abstract
class_name DreamFright
extends Node3D
## One great fright of a dream: it comes once, out of the place and out of what the sleeper does, after a silence, and costs
## nothing on the scale. DreamFrights says when it may; subclasses say where, and what happens.

## A blow: the sky tears and the picture shakes (Dream).
signal struck

enum Hit { VOICE, IRON, BEAST }

## Seen by one other camera only, not by the sleeper's: a second sleeper (DreamFrightDoor, DreamFrightFilm).
const DOUBLES: int = 1 << 18

var world: DreamWorld
var ears: DreamEars
var way: DreamWay
## The picture of the dream (dream_screen.gdshader).
var screen: ShaderMaterial
## The characters who have walked ahead (below zero Arman), and the sleeper's own.
var characters: Array[int] = [-1]
var own: int = 0
## Where the sleeper has walked, a step of half a metre apart, the last one last.
var trail: PackedVector3Array = PackedVector3Array()
## Seconds since it began.
var clock: float = 0.0
## The blow has come: from now on it is only leaving.
var has_struck: bool = false


## Makes what it needs beforehand, while the friends still walk: nothing may stand still when it comes.
func prepare() -> void:
	pass


## Whether it could begin now, here.
@abstract func may_begin() -> bool


@abstract func begin() -> void


## One tick. True when it is over.
@abstract func advance(delta: float) -> bool


## Everything is as it was before. Also when it is broken off.
func leave() -> void:
	pass


## A mark was reached, or a door gone through.
func on_reached(_is_right: bool) -> void:
	pass


## It will not come again in this dream.
func is_done() -> bool:
	return true


## It does not wait for its turn.
func is_urgent() -> bool:
	return false


# ---- what they are made of ---------------------------------------------------------------------------------------

func feet() -> Vector3:
	return DreamWay.flat(world.walker.position)


func eyes() -> Vector3:
	return world.walker.position + Vector3.UP * DreamWalker.EYE


func gap(at: Vector3) -> float:
	return DreamWay.flat(at - world.walker.position).length()


## 1 when they look straight at it, -1 with their back to it.
func facing(at: Vector3) -> float:
	return world.walker.forward().dot(DreamWay.flat(at - world.walker.position).normalized())


func sees(at: Vector3, within: float = 0.75) -> bool:
	return facing(at) > within and world.is_clear(eyes(), at + Vector3.UP * 1.5)


## Somebody made beforehand: there, but asleep and not seen.
func hide_away(one: Node3D) -> Node3D:
	add_child(one)
	one.visible = false
	one.process_mode = Node.PROCESS_MODE_DISABLED
	return one


func show_at(one: Node3D, at: Vector3, looks: Vector3) -> void:
	one.position = DreamWay.flat(at)
	if Vector2(looks.x, looks.z).length() > 0.01:
		one.rotation = Vector3(0.0, atan2(-looks.x, -looks.z), 0.0)
	one.visible = true
	one.process_mode = Node.PROCESS_MODE_INHERIT
	if one is DreamFigure:
		(one as DreamFigure).pace(0.0)


func put_away(one: Node3D) -> void:
	one.visible = false
	one.process_mode = Node.PROCESS_MODE_DISABLED


func a_friend() -> int:
	return characters[randi() % characters.size()]


## The blow itself.
func strike(lunge: DreamLunge, from: Vector3, holds: float, light: float, hit: Hit) -> void:
	lunge.strike(from, holds, light)
	sound_the_blow(hit, world.to_local(world.walker.camera.global_position) + world.walker.forward())


func sound_the_blow(hit: Hit, at: Vector3) -> void:
	has_struck = true
	ears.end_silence()
	ears.play([&"hit_1", &"hit_2", &"hit_3"][hit], at)
	struck.emit()
