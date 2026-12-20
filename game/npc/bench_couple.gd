class_name BenchCouple
extends StaticBody3D
## Batarkhan and Karina on a bench of the park, left of the bike path, halfway between the start and the time skip. They
## sit, hold hands and look at each other. When the team rides by the host lets them say two lines, and one of the
## players answers with a third. Built the same on every peer; only the lines go over the network (StoryNarrator).

const BATARKHAN: String = "SPK_BATARKHAN"
const KARINA: String = "SPK_KARINA"
const BATARKHAN_COLOUR: Color = Color(0.62, 0.74, 0.98)
const KARINA_COLOUR: Color = Color(1.0, 0.7, 0.72)
## Where the bench stands (world) and how it is turned: its front (+Z) to the path.
const PLACE: Vector3 = Vector3(-40.9, 0.62, 236.0)
const YAW: float = 1.46
## The bench is one more of the benches that stand along the path.
const BENCH_MODEL: String = "bench_09"
## The middle of each on the seat, from the middle of the bench; the hips lie this much lower than standing.
const SEAT_APART: float = 0.33
const SIT_DOWN: float = 0.375
const SIT_BACK: float = -0.04
const CLASP: Vector3 = Vector3(0.0, 0.66, 0.33)
const EYES: Vector3 = Vector3(0.0, 1.2, 0.04)
const SOLID: Vector3 = Vector3(1.9, 1.3, 0.75)
## The first line comes when somebody is this near (metres), so that a rider has both lines before passing them; then the seconds after it of the answer and of the remark.
const HEARD_FROM: float = 28.0
const ANSWER_AFTER: float = 2.8
const REMARK_AFTER: float = 6.0
## Who wonders about them, when they are near enough to have heard it (PlayerRegistry.CHARACTERS).
const WONDERS: Array[int] = [0, 1, 2]
const REMARK_WITHIN: float = 60.0
const LINES: int = 3
const SPEAK_SECONDS: float = 2.4
## The remark stays on the screen at least this long before anybody hurries the team again.
const READ_SECONDS: float = 3.0
## A weak warm light that reaches only the two and their bench, so that their faces are seen from the path at dusk.
const LIGHT_AT: Vector3 = Vector3(0.0, 1.7, 2.1)
const LIGHT_ENERGY: float = 2.2
const LIGHT_REACH: float = 4.0

const TEXTURES: String = "res://assets/models/characters/couple/tex_%s.png"
const HANDS: Dictionary[String, String] = {
	"batarkhan": "res://assets/models/characters/p5/char_p5_tex_hand.png", "karina": "res://assets/models/characters/p4/char_p4_tex_hand.png",
}

var poses: Dictionary[String, SittingPose] = {}
## How many of the three lines were said (host).
var said: int = 0

var _since: float = 0.0
var _speak_left: Dictionary[String, float] = {BATARKHAN: 0.0, KARINA: 0.0}


## `near` is the first stretch of the riverside, which lends the bench.
static func create(level: Node3D, near: Node3D, narrator: StoryNarrator) -> BenchCouple:
	var couple: BenchCouple = BenchCouple.new()
	couple.name = "BenchCouple"
	couple.position = PLACE
	couple.rotation.y = YAW
	couple._add_bench(near)
	level.add_child(couple)
	couple._seat("batarkhan", BATARKHAN, Player.BODY_MODELS[2], ArmanNpc.MODEL, -1.0)
	couple._seat("karina", KARINA, Player.BODY_MODELS[3], Player.BODY_MODELS[1], 1.0)
	couple._add_light()
	narrator.said.connect(couple._on_said)
	return couple


func _add_bench(near: Node3D) -> void:
	var model: MeshInstance3D = near.find_child(BENCH_MODEL, true, false) as MeshInstance3D
	if model == null:
		push_error("BenchCouple: no '%s' in the map" % BENCH_MODEL)
	else:
		var bench: MeshInstance3D = MeshInstance3D.new()
		bench.name = "Bench"
		bench.mesh = model.mesh
		for surface: int in model.mesh.get_surface_count():
			bench.set_surface_override_material(surface, model.get_active_material(surface))
		add_child(bench)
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


func _on_said(speaker: String, _text_key: String) -> void:
	if _speak_left.has(speaker):
		_speak_left[speaker] = SPEAK_SECONDS


## Host, every step of the first ride.
func overhear(team: Array[Player], narrator: StoryNarrator, delta: float) -> void:
	_since += delta
	if said in [1, 2] and not team.any(_is_near):
		# They died or were moved away: nobody is there to hear the rest.
		said = LINES
		_since = INF
		return
	match said:
		0:
			if team.any(func(player: Player) -> bool: return player.global_position.distance_to(global_position) < HEARD_FROM):
				_next()
				narrator.say(BATARKHAN, "BC_AGAIN", BATARKHAN_COLOUR)
		1:
			if _since >= ANSWER_AFTER:
				said += 1
				narrator.say(KARINA, "BC_LATER", KARINA_COLOUR)
		2:
			if _since >= REMARK_AFTER:
				said += 1
				narrator.player_line("BC_WONDER", global_position, _who_wonders(team))


func _next() -> void:
	said += 1
	_since = 0.0


func _is_near(player: Player) -> bool:
	return player.global_position.distance_to(global_position) < REMARK_WITHIN


## Their lines are on the screen now: one subtitle wipes out the other, so the friend holds his tongue.
func is_heard() -> bool:
	return said in [1, 2] or (said == LINES and _since < REMARK_AFTER + READ_SECONDS)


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
