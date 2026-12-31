class_name CornFriend
extends ScareCard
## An oddity of the corn, when she has gone: ahead beside the track one of them stands among the stalks, in the clothes everybody knows.
## Only no name is over the head, and all of them are here. Alone it is Arman's yellow jacket. When a light falls on it, or
## somebody comes near, it steps back into the stalks and is gone.

const ID: String = "corn_friend"
const AHEAD: float = 12.0
## Beside the track (metres): where it comes from and goes to, and where it stands.
const DEEP: float = 4.6
const STANDS: float = 1.3
const COMES_FOR: float = 1.4
const GOES_FOR: float = 0.7
const NEAR: float = 6.5
const STAYS: float = 6.5
## A breath of the night's light on it alone, else it is a hole in the dark.
const GLIMMER: float = 2.6
const GLIMMER_COLOUR: Color = Color(0.55, 0.66, 0.9)

var _body: Node3D
var _deep: Vector3
var _stand: Vector3
var _leaves_at: float = INF


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.ODD
	sort = &"in_the_corn"
	delay = Vector2(0.0, 0.6)
	longest = 11.0


func is_ready(run: ScareRun) -> bool:
	return CornLane.is_the_lull(run) and CornLane.last_in_the_corn(run) != null


func pick_victim(run: ScareRun) -> Player:
	return CornLane.last_in_the_corn(run)


## On the ground deep in the stalks, looking at where it will stand.
func pick_place(run: ScareRun) -> Transform3D:
	# To the left: there the track bends away and it stands free; on the right the next stalks hide it.
	var deep: Vector3 = CornLane.beside(run, AHEAD, -DEEP)
	var stand: Vector3 = CornLane.beside(run, AHEAD, -STANDS)
	return Transform3D(Basis.looking_at((stand - deep) * Vector3(1.0, 0.0, 1.0), Vector3.UP), deep)


## Whose clothes: those of a friend of the victim; alone, Arman's.
static func clothes_of(run: ScareRun) -> PackedScene:
	var friends: Array[Player] = run.team().filter(func(player: Player) -> bool: return player.get_multiplayer_authority() != run.victim_id)
	friends.sort_custom(func(a: Player, b: Player) -> bool: return a.get_multiplayer_authority() < b.get_multiplayer_authority())
	return ArmanNpc.MODEL if friends.is_empty() else Player.BODY_MODELS[friends[run.rng.randi() % friends.size()].character]


func begin(run: ScareRun) -> void:
	_leaves_at = INF
	_deep = run.place.origin
	_stand = _deep - run.place.basis.z.normalized() * (DEEP - STANDS)
	_body = Node3D.new()
	_body.name = "InTheStalks"
	var model: Node3D = clothes_of(run).instantiate() as Node3D
	_body.add_child(model)
	run.level.add_child(_body)
	var bones: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not bones.is_empty() and HumanRig.is_human(bones[0] as Skeleton3D):
		HumanRig.prepare(model)
	else:
		model.rotation.y = PI
	PsxMaterial.apply_to(model)
	HeroLook.dress(model)
	for node: Node in model.find_children("*", "AnimationPlayer", true, false):
		if (node as AnimationPlayer).has_animation(&"idle"):
			(node as AnimationPlayer).play(&"idle")
	FigureLight.mark(_body)
	var glimmer: OmniLight3D = OmniLight3D.new()
	glimmer.light_color = GLIMMER_COLOUR
	glimmer.light_energy = GLIMMER
	glimmer.omni_range = 3.0
	glimmer.position = Vector3(0.6, 2.0, 1.4)
	FigureLight.limit(glimmer)
	_body.add_child(glimmer)
	_body.global_position = _deep


func tick(run: ScareRun, _delta: float) -> bool:
	if not is_instance_valid(_body):
		return true
	var out: float = smoothstep(0.0, COMES_FOR, run.clock)
	if _leaves_at == INF and (run.clock >= STAYS or run.clock > 0.3 and _is_found(run)):
		_leaves_at = run.clock
	if _leaves_at < INF:
		out = minf(out, 1.0 - smoothstep(0.0, GOES_FOR, run.clock - _leaves_at))
	_body.global_position = _deep.lerp(_stand, out)
	var victim: Player = run.victim()
	if victim != null:
		var to: Vector3 = victim.global_position - _body.global_position
		_body.rotation.y = atan2(to.x, to.z)
	return _leaves_at < INF and run.clock - _leaves_at >= GOES_FOR


func _is_found(run: ScareRun) -> bool:
	var chest: Vector3 = _body.global_position + Vector3.UP * 1.2
	return run.team().any(func(player: Player) -> bool: return player.global_position.distance_to(_body.global_position) < NEAR) \
		or is_lit_by(run.team(), chest)


func end(_run: ScareRun) -> void:
	if is_instance_valid(_body):
		_body.queue_free()
	_body = null
