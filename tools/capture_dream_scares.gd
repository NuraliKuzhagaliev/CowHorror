extends Node
## What frightens in a dream, one strip of pictures for each kind, on the screen of the game.
## godot --path . --resolution 1280x720 res://tools/capture_dream_scares.tscn -- THEME(0-3) pixels|smooth OUT_PREFIX [KIND ...]
## KIND: a small one of DreamScares by its dice (peek behind dark friend runner flash), "leap", "doom",
## or "faces": what everybody looks like without a face.

const DICE: Dictionary[String, float] = {"peek": 0.1, "behind": 0.3, "dark": 0.45, "friend": 0.57, "runner": 0.7, "flash": 0.8}
## Where one stands for it: in the open of each world, in the first corridor of the house.
const PLACES: Array[Vector3] = [Vector3(0.0, 0.0, -17.0), Vector3(-20.0, 0.0, -16.0), Vector3(0.0, 0.0, -13.0), Vector3(0.0, 0.0, -12.0)]

var _stage: DreamStage
var _dream: Dream
var _prefix: String
var _theme: int


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_theme = int(args[0])
	_prefix = args[2]
	_stage = DreamStage.create(self, _theme, 11, args[1])
	_dream = _stage.dream
	await _stage.wait(1.5)
	_dream.friends.finish()
	_dream.scares.is_quiet = true
	for kind: String in args.slice(3):
		await _show(kind)
	get_tree().quit()


func _show(kind: String) -> void:
	_stage.stand(PLACES[_theme], Vector3.LEFT if _theme == 1 else Vector3.FORWARD)
	_dream.walker.frozen = true
	await _stage.wait(1.0)
	if kind == "faces":
		await _show_faces()
		return
	match kind:
		"leap":
			_dream.scares.leap(Vector3.INF)
		"doom":
			_dream.walker.frozen = false
			_dream.scale_of_it.value = DreamScale.DEAD
			for tick: int in 900:
				if _dream.follower._end >= 0.0:
					break
				await get_tree().physics_frame
		_:
			_dream.scares.scare(DICE[kind])
	for picture: int in 16:
		await _stage.take()
		for tick: int in (4 if kind in ["leap", "flash"] else 7 if kind in ["doom", "behind"] else 12):
			_behave(kind, picture)
			await get_tree().physics_frame
	_dream.walker.frozen = true
	if kind == "doom":
		await _stage.save("%s%s_face.png" % [_prefix, kind])
	_stage.save_strip("%s%s.png" % [_prefix, kind])


## Who hears somebody behind them turns round; who sees a friend goes to him.
func _behave(kind: String, picture: int) -> void:
	if kind == "behind" and picture >= 2:
		_dream.walker.rotation.y = minf(_dream.walker.rotation.y + 0.05, PI)
	elif kind == "friend" and _dream.scares.ghost_count() > 0:
		var to: Vector3 = _dream.scares._ghosts[0].figure.position - _dream.walker.position
		_dream.walker.rotation.y = atan2(-to.x, -to.z)
		if to.length() > 3.0:
			_dream.walker.position += DreamWay.flat(to).normalized() * 0.055


func _show_faces() -> void:
	for who: int in range(-1, 5):
		var figure: DreamFigure = DreamFigure.hollow(who) if who < 4 else DreamFigure.hollow(-1, "cr_sack")
		_dream.world.add_child(figure)
		var lunge: DreamLunge = DreamLunge.create(_dream.world, figure, DreamLunge.PERSON)
		_dream.world.add_child(lunge)
		lunge.strike(Vector3.INF, 1.0, 0.5)
		await _stage.wait(0.5)
		await _stage.take()
		lunge.free()
		figure.free()
	_stage.save_strip("%sfaces.png" % _prefix, 3)
