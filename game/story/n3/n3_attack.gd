class_name N3Attack
extends Node
## The attack at the post (SPEC 3.2 ATTACK, M8.6): a host timeline of 27 s in which the cow wrecks both cars and kills
## the two officers while the players keep control and are ignored. She is driven with `Zorka.scripted_charge`
## (work package D); the host also snaps her to a victim that she did not reach, so the beats happen whatever the
## navigation does. Lines of the scene go through the `n3_attack` cutscene, or through the narrator when scenes are off.

signal finished
signal officer_killed(officer: N3Officer)

const FEED_OFFSET: float = 2.5
const SNAP_DISTANCE: float = 4.5
const DRAMA_SECONDS: float = 6.0

var elapsed: float = 0.0
var is_active: bool = false
var is_done: bool = false
## True when the UAZ stood within 60 m and was the first target.
var uaz_targeted: bool = false

var zorka: Zorka
var uaz: Vehicle
var niva: Vehicle
var bekov: N3Officer
var sadykov: N3Officer
var narrator: StoryNarrator

var _timeline: StoryTimeline = StoryTimeline.new()
var _scene: CutscenePlayer
var _level: Node3D


func setup(level: Node3D, cow: Zorka, ride: Vehicle, patrol_car: Vehicle, first: N3Officer, second: N3Officer, story_narrator: StoryNarrator) -> void:
	_level = level
	zorka = cow
	uaz = ride
	niva = patrol_car
	bekov = first
	sadykov = second
	narrator = story_narrator
	_build_timeline()


func _build_timeline() -> void:
	_timeline = StoryTimeline.new()
	for entry: Dictionary in N3Rules.ATTACK_TIMELINE:
		_timeline.add(float(entry["t"]), entry["id"] as StringName)


## Host: the attack starts now. The cow is shown at the edge of the floodlight and the Director leaves her alone.
func begin() -> void:
	if not multiplayer.is_server() or is_active or is_done:
		return
	is_active = true
	elapsed = 0.0
	_build_timeline()
	uaz_targeted = not uaz.is_wrecked and N3Rules.uaz_is_target(uaz.global_position)
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = true
	_unveil_cow(N3Rules.ATTACK_COW_FROM)
	_set_filmables(true)
	_scene = CutscenePlayer.play_story_scene(_level, N3Rules.SCENE_ATTACK)


func tick(delta: float) -> void:
	if not is_active:
		return
	elapsed += delta
	for id: StringName in _timeline.advance(delta):
		_fire(id)


func _fire(id: StringName) -> void:
	match id:
		&"bell":
			narrator.cue(StoryNarrator.BELL, N3Rules.ATTACK_COW_FROM + Vector3.UP, -2.0, 1.0, 150.0)
		&"sad_what":
			_line_if_no_scene(0)
			narrator.cue(StoryNarrator.MOO, N3Rules.ATTACK_COW_FROM + Vector3.UP, -4.0, 0.8, 150.0)
		&"charge_uaz":
			_charge(uaz.global_position if uaz_targeted else niva.global_position, N3Rules.ATTACK_CHARGE_SPEED)
		&"hit_uaz":
			if uaz_targeted:
				_wreck(uaz)
		&"shot_sad_1", &"shot_sad_2", &"shot_sad_3":
			_shot(sadykov)
		&"charge_niva":
			_charge(niva.global_position, N3Rules.ATTACK_CHARGE_SPEED)
		&"hit_niva":
			_wreck(niva)
		&"charge_sadykov":
			_charge(sadykov.global_position, N3Rules.ATTACK_CHARGE_SPEED)
		&"gore_sadykov":
			_gore(sadykov)
		&"bek_run":
			_line_if_no_scene(1)
		&"shot_bek_1", &"shot_bek_2":
			_shot(bekov)
		&"charge_bekov":
			_charge(bekov.global_position, N3Rules.ATTACK_CHARGE_SPEED)
		&"gore_bekov":
			_gore(bekov)
		&"feeding":
			_charge(_feeding_point(), Zorka.WALK_SPEED)
		&"release":
			_release()


## She charges `point` (players are ignored: `scripted_charge` shoves them aside and never kills before t27).
func _charge(point: Vector3, speed: float) -> void:
	zorka.scripted_charge(point, speed, true)


## Subtitles of the attack when no cutscene player carries them.
func _line_if_no_scene(index: int) -> void:
	if _scene != null:
		return
	var line: Dictionary = N3Scenes.ATTACK_LINES[index]
	narrator.say(str(line["speaker"]), str(line["key"]), line["colour"] as Color)


## A pistol shot of an officer: a bang (heard 40 m) at his position.
func _shot(officer: N3Officer) -> void:
	if not officer.is_alive:
		return
	narrator.cue("bang", officer.global_position + Vector3.UP, 2.0, 1.0, 120.0)
	NoiseSystem.report(officer.global_position, N3Rules.PISTOL_NOISE, NoiseSystem.Kind.ENGINE)


func _wreck(car: Vehicle) -> void:
	_snap_cow_near(car.global_position)
	car.hurt(car.max_health * 2.0)
	narrator.cue("slam_metal", car.global_position + Vector3.UP, 4.0, 0.7, 120.0)
	var filmable: Filmable = car.get_node_or_null(^"WreckFilmable") as Filmable
	if filmable != null:
		filmable.active = true
		filmable.action_until = _now() + DRAMA_SECONDS


func _gore(officer: N3Officer) -> void:
	_snap_cow_near(officer.global_position)
	narrator.cue("hit_metal", officer.global_position + Vector3.UP, 3.0, 0.5, 80.0)
	officer.kill()
	officer_killed.emit(officer)


## The cow must stand by her victim when the blow lands, whatever the path did.
func _snap_cow_near(point: Vector3) -> void:
	var flat: Vector2 = Vector2(zorka.global_position.x - point.x, zorka.global_position.z - point.z)
	if flat.length() <= SNAP_DISTANCE:
		return
	var away: Vector3 = Vector3(flat.x, 0.0, flat.y).normalized()
	zorka.global_position = Vector3(point.x, 0.0, point.z) + away * (SNAP_DISTANCE - 1.0)
	zorka.velocity = Vector3.ZERO


## Where she stands over the bodies: between the two officers, off to the side of the Niva.
func _feeding_point() -> Vector3:
	var middle: Vector3 = (bekov.global_position + sadykov.global_position) / 2.0
	return middle + Vector3(FEED_OFFSET, 0.0, 0.0)


func _release() -> void:
	is_active = false
	is_done = true
	zorka.release_script()
	_set_filmables(false)
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = false
	var near: Player = _nearest_player()
	if near != null:
		zorka.investigate(near.global_position)
	finished.emit()


## Host: she is at the edge of the light, in the open, where the camera can see her.
func _unveil_cow(at: Vector3) -> void:
	zorka.global_position = at
	zorka.velocity = Vector3.ZERO
	zorka.visible = true
	zorka.collision_layer = 1 << 3
	zorka.reset_physics_interpolation()
	zorka._enter(Zorka.State.PATROL, 0.0)


func _set_filmables(attack: bool) -> void:
	for child: Node in zorka.get_children():
		var filmable: Filmable = child as Filmable
		if filmable == null:
			continue
		if filmable.category == Filmable.Category.ZORKA_ATTACK:
			filmable.active = attack
			filmable.action_until = _now() + N3Rules.ATTACK_SAFE_UNTIL if attack else 0.0
		elif filmable.category == Filmable.Category.ZORKA:
			filmable.active = not attack


func _nearest_player() -> Player:
	var best: Player = null
	for player: Player in Graybox.players(get_tree()):
		if best == null or player.global_position.distance_to(zorka.global_position) < best.global_position.distance_to(zorka.global_position):
			best = player
	return best


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

