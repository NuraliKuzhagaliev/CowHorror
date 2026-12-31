class_name BenchCouple
extends StaticBody3D
## Batarkhan and Karina on a bench of the park, right of the bike path, halfway between the start and the time skip (the
## map's own bench: theirs takes its place). They sit, hold hands and look at each other. Long before the team is level
## with them the host lets them talk, line after line, each long enough on the screen to be read; it goes on while the
## team rides away, and at its end one of the players wonders about them. Built the same on every peer; only the lines
## go over the network (StoryNarrator).

const BATARKHAN: String = "SPK_BATARKHAN"
const KARINA: String = "SPK_KARINA"
const BATARKHAN_COLOUR: Color = Color(0.62, 0.74, 0.98)
const KARINA_COLOUR: Color = Color(1.0, 0.7, 0.72)
## The bench of the map they sit on: it stands with its front (+Z) to the path.
const BENCH_MODEL: String = "bench_09"
## The middle of each on the seat, from the middle of the bench; the hips lie this much lower than standing.
const SEAT_APART: float = 0.33
const SIT_DOWN: float = 0.375
const SIT_BACK: float = -0.04
const CLASP: Vector3 = Vector3(0.0, 0.66, 0.33)
const EYES: Vector3 = Vector3(0.0, 1.2, 0.04)
const SOLID: Vector3 = Vector3(1.9, 1.3, 0.75)
## What they say, in order: who, the line, and the seconds until the next one (enough to read it in either language).
const TALK: Array[Array] = [
	[BATARKHAN, "BC_AGAIN", 3.4], [KARINA, "BC_LATER", 3.6], [BATARKHAN, "BC_SOON", 4.0], [KARINA, "BC_SMILE", 4.0],
	[BATARKHAN, "BC_LAST_TIME", 3.2], [KARINA, "BC_RAIN", 4.4], [BATARKHAN, "BC_DARK", 3.8],
]
const REMARK: String = "BC_WONDER"
## The talk starts when somebody is this near (metres): at a bike's full speed about a third of it is heard before the
## bench, the rest after it.
const HEARD_FROM: float = 75.0
## Who wonders about them, when they are near enough to have heard it (PlayerRegistry.CHARACTERS).
const WONDERS: Array[int] = [0, 1, 2]
## Whoever is further away than this does not hear them any more (metres): the talk ends when nobody is nearer.
const EARSHOT: float = 170.0
## This near they are passed by (metres).
const PASSED_BY: float = 16.0
## All of it, with the player's remark.
const LINES: int = 8
const SPEAK_SECONDS: float = 2.4
## The remark stays on the screen at least this long before anybody hurries the team again.
const READ_SECONDS: float = 3.5
## A weak warm light that reaches only the two and their bench, so that their faces are seen from the path at dusk.
## Somebody was loud: they turn to them so quickly (a second), she a moment after him (seconds), and look at this height.
const TURNS: float = 7.0
const SHE_AFTER: float = 0.22
const FACE_UP: Vector3 = Vector3(0.0, 1.45, 0.0)
const LIGHT_AT: Vector3 = Vector3(0.0, 1.7, 2.1)
const LIGHT_ENERGY: float = 2.2
const LIGHT_REACH: float = 4.0

const TEXTURES: String = "res://assets/models/characters/couple/tex_%s.png"
const HANDS: Dictionary[String, String] = {
	"batarkhan": "res://assets/models/characters/p5/char_p5_tex_hand.png", "karina": "res://assets/models/characters/p4/char_p4_tex_hand.png",
}

var poses: Dictionary[String, SittingPose] = {}
## How many of the lines were said (host).
var said: int = 0

var _since: float = 0.0
## Every peer: whom they look after now, and for how long yet; and where each looks otherwise (the other one's face).
var _after: Node3D
var _after_left: float = 0.0
var _faces: Dictionary[String, Vector3] = {}
var _speak_left: Dictionary[String, float] = {BATARKHAN: 0.0, KARINA: 0.0}


## `near` is the first stretch of the riverside, which lends the bench.
static func create(level: Node3D, near: Node3D, narrator: StoryNarrator) -> BenchCouple:
	var couple: BenchCouple = BenchCouple.new()
	couple.name = "BenchCouple"
	level.add_child(couple)
	couple._take_bench(near)
	couple._seat("batarkhan", BATARKHAN, Player.BODY_MODELS[2], ArmanNpc.MODEL, -1.0)
	couple._seat("karina", KARINA, Player.BODY_MODELS[3], Player.BODY_MODELS[1], 1.0)
	couple._add_light()
	narrator.said.connect(couple._on_said)
	return couple


## The map's bench becomes theirs: the same mesh at the same place, in this body.
func _take_bench(near: Node3D) -> void:
	var model: MeshInstance3D = near.find_child(BENCH_MODEL, true, false) as MeshInstance3D
	if model == null:
		push_error("BenchCouple: no '%s' in the map" % BENCH_MODEL)
	else:
		global_transform = model.global_transform
		var bench: MeshInstance3D = MeshInstance3D.new()
		bench.name = "Bench"
		bench.mesh = model.mesh
		for surface: int in model.mesh.get_surface_count():
			bench.set_surface_override_material(surface, model.get_active_material(surface))
		add_child(bench)
		model.get_parent().remove_child(model)
		model.queue_free()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = SOLID
	var solid: CollisionShape3D = CollisionShape3D.new()
	solid.shape = box
	solid.position = Vector3(0.0, SOLID.y / 2.0, 0.12)
	add_child(solid)


## One of them: the body of one model with the head of another (all share one skeleton), in clothes of their own.
func _seat(who: String, speaker: String, body: PackedScene, head: PackedScene, side: float) -> void:
	var model: Node3D = body.instantiate() as Node3D
	model.name = who.to_pascal_case()
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_swap_head(model, skeleton, head)
	HumanRig.prepare(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D, who)
	model.position = Vector3(SEAT_APART * side, -SIT_DOWN, SIT_BACK)
	add_child(model)
	PsxMaterial.apply_to(model)
	var animation: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	HumanRig.set_loops(animation)
	animation.play(&"idle")
	animation.seek(1.7 if side > 0.0 else 0.0)
	var pose: SittingPose = SittingPose.new()
	pose.name = "SittingPose"
	skeleton.add_child(pose)
	pose.setup(skeleton, true)
	pose.beside = -side
	pose.knees_apart = 0.0 if speaker == KARINA else 1.0
	pose.phase = side
	pose.clasp = to_global(CLASP)
	pose.face = to_global(EYES + Vector3(-SEAT_APART * side, 0.0, 0.0))
	poses[speaker] = pose
	_faces[speaker] = pose.face


func _add_light() -> void:
	FigureLight.mark(self)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "FaceLight"
	light.position = LIGHT_AT
	light.omni_range = LIGHT_REACH
	light.light_energy = LIGHT_ENERGY
	light.light_color = RiversideKit.PARK
	FigureLight.limit(light)
	add_child(light)


static func _swap_head(model: Node3D, skeleton: Skeleton3D, from: PackedScene) -> void:
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
		if HumanRig.is_head_mesh(mesh.name):
			mesh.get_parent().remove_child(mesh)
			mesh.free()
	var other: Node3D = from.instantiate() as Node3D
	for mesh: Node in other.find_children("*", "MeshInstance3D", true, false):
		if HumanRig.is_head_mesh(mesh.name):
			mesh.owner = null
			mesh.get_parent().remove_child(mesh)
			skeleton.add_child(mesh)
			(mesh as MeshInstance3D).skeleton = NodePath("..")
	other.free()


static func _dress(mesh: MeshInstance3D, who: String) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var material: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
		if material == null:
			continue
		if material.resource_name == "mat_hand":
			material.albedo_texture = load(HANDS[who]) as Texture2D
		else:
			material.albedo_texture = load(TEXTURES % (who + ("_head" if HumanRig.is_head_mesh(mesh.name) else "_body"))) as Texture2D


func _process(delta: float) -> void:
	for speaker: String in poses:
		_speak_left[speaker] = maxf(_speak_left[speaker] - delta, 0.0)
		poses[speaker].speaking = move_toward(poses[speaker].speaking, 1.0 if _speak_left[speaker] > 0.0 else 0.0, delta * 4.0)
	_look_round(delta)


## Every peer: both heads turn after somebody who was loud.
func look_after(who: Node3D, seconds: float) -> void:
	_after = who
	_after_left = seconds


func _look_round(delta: float) -> void:
	_after_left = maxf(_after_left - delta, 0.0)
	for speaker: String in poses:
		var goal: Vector3 = _faces[speaker]
		if _after_left > 0.0 and is_instance_valid(_after) and (speaker == BATARKHAN or _after_left < BenchHush.LOOKS_FOR - SHE_AFTER):
			goal = _after.global_position + FACE_UP
		poses[speaker].face = poses[speaker].face.lerp(goal, 1.0 - exp(-TURNS * delta))


func _on_said(speaker: String, _text_key: String) -> void:
	if _speak_left.has(speaker):
		_speak_left[speaker] = SPEAK_SECONDS


## Host, every step of the first ride.
func overhear(team: Array[Player], narrator: StoryNarrator, delta: float) -> void:
	_since += delta
	if said == 0:
		if team.any(func(player: Player) -> bool: return player.global_position.distance_to(global_position) < HEARD_FROM):
			_say_next(team, narrator)
		return
	if said >= LINES:
		return
	if not team.any(_is_near):
		# They died or were moved away: nobody is there to hear the rest.
		said = LINES
		_since = INF
	elif _since >= float(TALK[said - 1][2]):
		_say_next(team, narrator)


func _say_next(team: Array[Player], narrator: StoryNarrator) -> void:
	if said < TALK.size():
		var speaker: String = TALK[said][0]
		narrator.aside(speaker, str(TALK[said][1]), BATARKHAN_COLOUR if speaker == BATARKHAN else KARINA_COLOUR)
	else:
		narrator.player_line(REMARK, global_position, _who_wonders(team))
	said += 1
	_since = 0.0


func _is_near(player: Player) -> bool:
	return player.global_position.distance_to(global_position) < EARSHOT


## Their talk is on the screen now (small, over the lines of the team).
func is_heard() -> bool:
	return (said > 0 and said < LINES) or (said == LINES and _since < READ_SECONDS)


## Somebody rides past the bench: the team is quiet for these few seconds, so that the two are noticed.
func is_passed_by(team: Array[Player]) -> bool:
	return visible and team.any(func(player: Player) -> bool: return player.global_position.distance_to(global_position) < PASSED_BY)


## One of Timur, Alina and Danil who was near; with none of them it is whoever is nearest.
func _who_wonders(team: Array[Player]) -> Array[int]:
	var near: Array[int] = []
	for player: Player in team:
		if player.character in WONDERS and _is_near(player):
			near.append(player.character)
	near.shuffle()
	return near


## The park is left behind with the time skip.
func set_shown(shown: bool) -> void:
	visible = shown
	process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
