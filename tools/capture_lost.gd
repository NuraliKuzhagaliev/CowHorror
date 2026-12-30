extends Node
## Lost things of the farm as a player sees them, in the real game (Main): the glint of the keys in the torch from three, six
## and nine metres in the yard, the hay barn and the house; the board with things under it; the notebook in both languages.
## godot --path . --resolution 1280x720 res://tools/capture_lost.tscn -- OUT_FOLDER [pixels|smooth] [level 0..3] [glint|board|book ...]

const MAIN: PackedScene = preload("res://core/main.tscn")
const PLACES: Dictionary[String, Vector3] = {
	"yard": Vector3(60.0, 0.05, -20.0), "hay": Vector3(17.3, 0.05, -31.3), "house": Vector3(55.0, 0.65, -46.1),
}
const FROM: Array[float] = [3.0, 6.0, 9.0]
const TIMUR_LOST: Array[String] = ["pickup_battery", "pickup_wheel", "pickup_keys"]
const ALINA_LOST: Array[String] = ["pickup_jack", "pickup_belt", "wrench"]

var _out: String
var _main: Node
var _level: Node3D
var _player: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.picture = Settings.Picture.SMOOTH if args.size() > 1 and args[1] == "smooth" else Settings.Picture.PIXELS
	if args.size() > 2:
		Settings.quality = int(args[2])
	_main = MAIN.instantiate()
	add_child(_main)
	await _frames(20)
	Settings.apply()
	for menu: Node in _main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	CutscenePlayer.enabled = false
	_main.call(&"_start_chapter", 2)
	await _until(func() -> bool: return _find_level())
	# Whoever has just come is brought back to the start for a while (Arrivals).
	await get_tree().create_timer(6.0).timeout
	_player = Graybox.players(get_tree())[0]
	_level.story.set_physics_process(false)
	_level.pickup._apply_uncovered()
	_level.story._write_checklist()
	(_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items["TorchBarnTable"].take(_player)
	await _frames(30)
	print("PICTURE smooth=", Settings.is_smooth(), " shrink=", Settings.render_shrink())
	var what: PackedStringArray = args.slice(3) if args.size() > 3 else PackedStringArray(["glint", "board", "book"])
	if what.has("glint"):
		await _glints("%s_%s" % [args[1], args[2]])
	if what.has("board"):
		await _board()
	if what.has("book"):
		await _book()
	get_tree().quit()


func _find_level() -> bool:
	for node: Node in _main.find_children("*", "FarmsteadStory", true, false):
		_level = node.get_parent() as Node3D
	return _level != null and not Graybox.players(get_tree()).is_empty()


func _until(done: Callable) -> void:
	for _i: int in 1800:
		if done.call():
			return
		await get_tree().process_frame
	push_error("waited in vain")


func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _glints(called: String) -> void:
	var keys: WorldItem = _level.parts["pickup_keys"] as WorldItem
	_player.flashlight.toggle()
	for place: String in PLACES:
		keys.release(PLACES[place] + Vector3.UP * 0.3, Vector3.ZERO)
		await get_tree().create_timer(1.0).timeout
		for metres: float in FROM:
			var stand: Vector3 = _stand_off(keys.global_position, metres)
			if not stand.is_finite():
				print("NO PLACE ", place, " ", metres)
				continue
			# Not straight at it: it has to catch the eye from beside the middle.
			var aside: Vector3 = (keys.global_position - stand).cross(Vector3.UP).normalized() * metres * 0.13
			_look_from(stand, keys.global_position + aside)
			await _frames(70)
			_look_from(stand, keys.global_position + aside)
			await _frames(30)
			var glint: ItemGlint = keys.get_node(^"Glint") as ItemGlint
			await _until(func() -> bool: return not glint.visible)
			await _save("%s_%s_%dm_dark" % [called, place, int(metres)])
			await _until(func() -> bool: return glint.visible and float(glint.get(&"_paint").get_shader_parameter(&"flare")) > 0.8 * float(glint.get(&"_lit")))
			await _save("%s_%s_%dm_flare" % [called, place, int(metres)])
			print("GLINT ", place, " ", metres, " lit ", glint.get(&"_lit"), " from ", stand, " torch ", _player.flashlight.visible)


## So far from a thing on the same floor, with nothing between.
func _stand_off(at: Vector3, metres: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	for step: int in 24:
		var over: Vector3 = at + Vector3.RIGHT.rotated(Vector3.UP, 0.4 + TAU * step / 24.0) * metres + Vector3.UP * 1.6
		var down: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 2.2, 1))
		if down.is_empty() or absf((down["position"] as Vector3).y - at.y) > 0.3:
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(over, at + Vector3.UP * 0.06, 1)).is_empty() and _player.fits_at(down["position"] as Vector3 + Vector3.UP * 0.05):
			return down["position"] as Vector3 + Vector3.UP * 0.05
	return Vector3.INF


func _look_from(stand: Vector3, at: Vector3) -> void:
	_player.global_position = stand
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	var to: Vector3 = at - stand - Vector3.UP * 1.62
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


func _board() -> void:
	var lost: LostThings = _level.lost as LostThings
	var board: HerdBoard = _level.board as HerdBoard
	_level.cages._apply_tag(1, EarTag.Colour.YELLOW, 1, false)
	for called: String in TIMUR_LOST:
		lost.lost_by[called] = _player.character
		lost._tidy(called)
	for called: String in ALINA_LOST:
		lost.lost_by[called] = 1 if _player.character != 1 else 2
		lost._tidy(called)
	# Until the hint is gone from before the board.
	await get_tree().create_timer(10.0).timeout
	for lit: bool in [false, true]:
		if lit != _player.flashlight.is_on:
			_player.flashlight.toggle()
		await _frames(30)
		for view: String in ["cage", "near", "low"]:
			var stand: Vector3 = {"cage": _level.cages.bed(0), "near": board.global_position + board.global_basis.z * 2.6, "low": board.global_position + board.global_basis.z * 2.2}[view]
			_look_from(Vector3(stand.x, 0.1, stand.z), board.global_position + Vector3.DOWN * {"cage": 0.4, "near": 0.4, "low": 1.0}[view])
			await _frames(50)
			await _until_it_flares("pickup_keys")
			await _save("board_%s_%s" % [view, "torch" if lit else "dark"])


## The next flare of a thing at its brightest (or four seconds without one).
func _until_it_flares(called: String) -> void:
	var glint: ItemGlint = (_level.parts[called] as WorldItem).get_node(^"Glint") as ItemGlint
	var until: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < until and not (glint.visible and absf(glint._clock / ItemGlint.FLARE_SECONDS - 0.5) < 0.15):
		await get_tree().process_frame


func _book() -> void:
	(_level.parts["pickup_keys"] as WorldItem).release(Vector3(46.0, 0.5, -20.0), Vector3.ZERO)
	(_level.parts["pickup_jack"] as WorldItem).release(Vector3(94.4, 0.5, -71.8), Vector3.ZERO)
	(_level.parts["pickup_belt"] as WorldItem).release(Vector3(64.8, 4.0, -41.0), Vector3.ZERO)
	(_level.parts["wrench"] as WorldItem).release(Vector3(96.0, 0.5, -76.0), Vector3.ZERO)
	(_level.lost as LostThings)._tidy("pickup_battery")
	await get_tree().create_timer(2.0).timeout
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		await get_tree().create_timer(8.5).timeout
		await _save("hint_" + locale)
		Input.action_press(&"notebook")
		await _frames(20)
		await _save("book_" + locale)
		Input.action_release(&"notebook")
		Notebook.current.give_hint(LostThings.LINE, {"thing": "ITEM_CAR_KEYS", "place": "FST_BY_COWSHED"})
		await _frames(60)
		await _save("late_hint_" + locale)


func _save(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])
