class_name TheFitting
extends Ambush
## His wife's room, the looking glass: it shows whoever stands before it, the room behind them, and in it, veiled, in the dress of the dummy, a woman who is not
## there when they turn round. Each time the light fails she is nearer; then she is at their shoulder; then she is on the other side of
## the glass, with both palms and her whole mouth against it. It bursts. She is only ever in the glass, and everybody sees their own.

const ID: String = "the_fitting"
## The middle of the glass (its +Z into the room), and its size.
const GLASS: Vector3 = Vector3(71.735, 4.97, -36.735)
const PANE: Vector2 = Vector2(0.72, 1.1)
const FLOOR: float = 3.6
## The webs the artist hung before it: whoever sits here has wiped them away.
const WEBS: AABB = AABB(Vector3(70.0, 4.2, -37.9), Vector3(2.0, 1.9, 2.3))
const BEFORE: Vector3 = Vector3(70.85, FLOOR, -36.735)
const NEAR: float = 1.0
const LOOKS: float = 0.55
## Seconds: it clears, she is nearer, she is at the shoulder; and then she waits until they look into the glass.
const NEARER_AT: float = 1.5
const SHOULDER_AT: float = 2.7
const HITS_FROM: float = 3.9
const TAPS_EVERY: float = 2.6
const WAITS: float = 9.0
const LEFT_IT: float = 3.0
const BLINK: float = 0.11
const HOLDS: float = 0.72
const ENDS_AFTER: float = 2.6
## Where she stands first.
const FAR_OFF: Vector3 = Vector3(67.7, FLOOR, -36.25)
## Her palms are so far before her feet (the clip `bride_slaps`), and the height of her face in it.
const PALMS: float = 0.362
const HER_FACE: float = 1.57

var bride: Struck
var mirror: VanityMirror
var _step: int = -1
var _hit_at: float = INF
var _has_burst: bool = false
var _taps_in: float = 0.0
var _looked: Dictionary[int, float] = {}


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.AHEAD
	sort = &"mirror"
	longest = 17.0
	sounds = ["nail_taps", "glass_scream", "mirror_crack"]


func lies_at() -> Vector3:
	return BEFORE


func figures() -> Array[Node3D]:
	return [bride]


func furnish(level: Node3D) -> void:
	bride = Struck.make(Struck.Who.BRIDE)
	bride.loop(&"bride_waits")
	level.add_child(bride)
	for mesh: MeshInstance3D in bride.meshes():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(mesh.name).contains("veil"):
			mesh.material_override = veil()
	VanityMirror.wipe(level, WEBS)
	mirror = VanityMirror.create(level, Transform3D(Basis(Vector3.UP, -PI / 2.0), GLASS), PANE)


static func veil() -> StandardMaterial3D:
	var thin: StandardMaterial3D = StandardMaterial3D.new()
	thin.albedo_color = Color(0.72, 0.72, 0.68, 0.5)
	thin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thin.cull_mode = BaseMaterial3D.CULL_DISABLED
	thin.roughness = 1.0
	return thin


func whom(team: Array[Player], delta: float) -> Player:
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		_looked[peer] = _looked.get(peer, 0.0) + delta if _is_before(player) and looks_in(player) else 0.0
		if _looked[peer] >= LOOKS:
			return player
	return null


func forget() -> void:
	_looked.clear()


static func _is_before(player: Player) -> bool:
	return player.global_position.distance_to(BEFORE) < NEAR and player.has_free_hands() and player.global_position.x < GLASS.x - 0.3


static func looks_in(player: Player) -> bool:
	var eyes: Transform3D = player.view_transform()
	return (-eyes.basis.z).dot((GLASS - eyes.origin).normalized()) > 0.8


func begin(run: ScareRun) -> void:
	_step = -1
	_hit_at = INF
	_has_burst = false
	_taps_in = 0.0
	run.kit.hush(0.5, longest, 5.0)
	for mesh: MeshInstance3D in bride.meshes():
		mesh.layers = VanityMirror.LAYER
	bride.face.rest()
	_show_veil(true)
	mirror.switch(true)
	mirror.shine(0.0)


func tick(run: ScareRun, delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null:
		return true
	if not is_inf(_hit_at):
		return _after(run, run.clock - _hit_at)
	var step: int = 2 if run.clock >= SHOULDER_AT else 1 if run.clock >= NEARER_AT else 0
	if step != _step:
		_step = step
		_stand(victim)
	mirror.shine(_light(run.clock))
	if run.clock < HITS_FROM:
		return false
	var is_away: bool = victim.global_position.distance_to(BEFORE) > LEFT_IT
	if not is_away and looks_in(victim) or run.clock > HITS_FROM + WAITS or is_away:
		_hit_at = run.clock
		_strike(run, victim, not is_away)
		return false
	# They do not look: a finger taps on the glass, politely.
	_taps_in -= delta
	if _taps_in <= 0.0:
		_taps_in = TAPS_EVERY
		StruckSounds.hit(run.kit, "nail_taps", GLASS, 0.0, 14.0)
	return false


## It clears in the first second, and fails for an instant whenever she comes nearer.
static func _light(clock: float) -> float:
	for blink: float in [NEARER_AT, SHOULDER_AT]:
		if clock >= blink - BLINK * 0.5 and clock < blink + BLINK:
			return 0.03
	return clampf(clock / 0.9, 0.0, 1.0)


## Each time where the glass shows her beside them; to the left of their face.
func _stand(victim: Player) -> void:
	var at: Vector3 = FAR_OFF
	if _step > 0:
		var back: float = 1.35 if _step == 1 else 0.42
		at = Vector3(victim.global_position.x - back, FLOOR, clampf(victim.global_position.z + (0.5 if _step == 1 else 0.36), -38.0, -33.0))
	bride.appear(Transform3D(Basis.looking_at(Vector3.RIGHT), at), &"bride_waits")
	mirror.lamp.global_position = bride.face_point() + Vector3(0.75, 0.25, 0.3)
	mirror.lamp.light_energy = [0.9, 0.7, 0.55][_step]


func _show_veil(on: bool) -> void:
	for mesh: MeshInstance3D in bride.meshes():
		if String(mesh.name).contains("veil"):
			mesh.visible = on


func _strike(run: ScareRun, victim: Player, is_before: bool) -> void:
	_show_veil(false)
	mirror.shine(1.25)
	var high: float = clampf(victim.view_transform().origin.y - 0.06, GLASS.y - 0.1, GLASS.y + 0.3) - HER_FACE
	bride.appear(Transform3D(Basis.looking_at(Vector3.RIGHT), Vector3(GLASS.x - PALMS, high, clampf(victim.global_position.z, GLASS.z - 0.08, GLASS.z + 0.08))), &"bride_slaps", 0.05)
	bride.face.scream(1.0)
	mirror.lamp.global_position = bride.face_point() + Vector3(0.34, -0.16, 0.3)
	mirror.lamp.light_energy = 0.8
	if is_before:
		strike(run, "glass_scream", GLASS)
	else:
		StruckSounds.hit(run.kit, "glass_scream", GLASS, 2.0, 50.0)


func _after(run: ScareRun, since: float) -> bool:
	if since >= HOLDS and not _has_burst:
		_has_burst = true
		_put_out()
		StruckSounds.hit(run.kit, "mirror_crack", GLASS, 0.0, 30.0)
		if run.is_mine():
			run.kit.aftermath(5.0)
	return since >= HOLDS + ENDS_AFTER


func _put_out() -> void:
	bride.vanish()
	mirror.switch(false)
	mirror.burst()


func end(run: ScareRun) -> void:
	settle(run)


func settle(_run: ScareRun) -> void:
	_put_out()
