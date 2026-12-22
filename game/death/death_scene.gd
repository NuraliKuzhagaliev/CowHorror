class_name DeathScene
extends RefCounted
## The few seconds everybody sees when somebody of a team dies, before the whole team goes back to the last checkpoint
## (the script of 2026-12-22): the view leaves the eyes and sinks towards the body on the ground, then black. A scene of
## the CutscenePlayer, so it locks the living, hides the HUD and cleans up by itself; the host works out the shot.

const ID: StringName = &"team_death"
const FALLEN: StringName = &"fallen_player"
## The shot, then the black: DeathDirector starts the reload when it is black.
const SHOT_SECONDS: float = 3.2
const BLACK_SECONDS: float = 0.6
const TAIL_SECONDS: float = 1.2
## The eye of the scene: this high above the body, this far to its side, and never nearer to a wall than this.
const EYE_HEIGHT: float = 2.1
const EYE_BACK: float = 1.9
const WALL_GAP: float = 0.25
const FOV: float = 60.0
const LIGHT_ENERGY: float = 1.4
## The body lies on its side a hand's height above the ground.
const LIE_HEIGHT: float = 0.18


static func register() -> void:
	CutsceneLibrary.register(ID, Callable(DeathScene, "build"))
	CutsceneProps.register_kind(FALLEN, Callable(DeathScene, "fallen"))


## Host: plays it on every peer. False when there is no level to play it in, or another scene is running.
static func play(victim: Player) -> bool:
	var level: Node = _level_of(victim)
	return level != null and CutscenePlayer.play_story_scene(level, ID, shot(victim)) != null


static func build(args: Dictionary) -> CutsceneScript:
	var script: CutsceneScript = CutsceneScript.new(ID)
	script.skippable = false
	var at: Vector3 = args.get("at", Vector3.ZERO) as Vector3
	var eye: Vector3 = args.get("eye", at + Vector3.UP * EYE_HEIGHT) as Vector3
	var face: Vector3 = at + Vector3.UP * 0.2
	script.spawn(&"fallen", FALLEN, at, float(args.get("yaw", 0.0)), {"character": int(args.get("character", 0))})
	script.camera(eye, face, 0.0, FOV)
	script.camera(eye.lerp(face, 0.35), face, SHOT_SECONDS + BLACK_SECONDS, FOV)
	script.at(SHOT_SECONDS).fade(1.0, BLACK_SECONDS)
	script.at(SHOT_SECONDS + BLACK_SECONDS + TAIL_SECONDS)
	return script


## Where the body lies and where it is looked at from: the first of eight sides with a clear view.
static func shot(victim: Player) -> Dictionary:
	var feet: Vector3 = victim.global_position
	var space: PhysicsDirectSpaceState3D = victim.get_world_3d().direct_space_state
	var ground: Dictionary = _ray(space, feet + Vector3.UP * 0.5, feet + Vector3.DOWN * 3.0)
	var at: Vector3 = ground["position"] as Vector3 if not ground.is_empty() else feet
	var chest: Vector3 = at + Vector3.UP * 0.5
	var best: Vector3 = chest + Vector3.UP * 0.6
	for side: int in 8:
		var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, victim.global_rotation.y + side * PI / 4.0)
		var eye: Vector3 = at + way * EYE_BACK + Vector3.UP * EYE_HEIGHT
		var wall: Dictionary = _ray(space, chest, eye)
		if wall.is_empty():
			best = eye
			break
		var near: Vector3 = (wall["position"] as Vector3).move_toward(chest, WALL_GAP)
		if near.distance_squared_to(chest) > best.distance_squared_to(chest):
			best = near
	return {"at": at, "eye": best, "yaw": victim.global_rotation.y, "character": victim.character}


## The body: the character's own model, lying.
static func fallen(extra: Dictionary) -> Node3D:
	var root: Node3D = Node3D.new()
	var model: Node3D = Player.BODY_MODELS[clampi(int(extra.get("character", 0)), 0, Player.BODY_MODELS.size() - 1)].instantiate() as Node3D
	HumanRig.prepare(model)
	model.basis = Basis(Vector3.FORWARD, PI / 2.0)
	model.position = Vector3(-0.85, LIE_HEIGHT, 0.0)
	root.add_child(model)
	PsxMaterial.apply_to(model)
	var clips: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	clips.play(&"crouch_idle")
	clips.seek(0.0, true)
	clips.pause()
	# Cold and weak, from above: enough to see who it is in any dark.
	var moon: OmniLight3D = OmniLight3D.new()
	moon.light_color = Color(0.62, 0.72, 0.95)
	moon.light_energy = LIGHT_ENERGY
	moon.omni_range = 4.5
	moon.position = Vector3(0.4, 1.9, 0.5)
	root.add_child(moon)
	return root


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


static func _level_of(victim: Player) -> Node:
	var viewport: Viewport = victim.get_viewport()
	return viewport.get_node_or_null(^"Level") if viewport != null else null
