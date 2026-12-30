class_name FarmScares
extends Node
## The scripted events of chapter 4 (docs/chapters/ch4_mechanics.md section 4): the herd turning its
## heads, the CRT TV, the farmer climbing out of the cellar, the farm waking up, and the end of the chapter
## in the yard. Events play only live; a restored checkpoint shows their results through the facts.

const HERD_TURN_SECONDS: float = 4.0
const TV_DELAY: float = 2.0
const TV_AD_SECONDS: float = 8.0
const REVEAL_CHAIN_AT: float = 3.0
const REVEAL_FARMER_AT: float = 4.0
const UNFOLD_SECONDS: float = 2.5
const SIREN_SECONDS: float = 5.0
const SIREN_RADIUS: float = 60.0
const GRINDER_RADIUS: float = 30.0
const STAIR_MID: Vector3 = Vector3(28.0, -1.95, -39.0)
const EXIT_AT: Vector3 = Vector3(34.0, 1.0, -22.0)
const EXIT_SIZE: Vector3 = Vector3(16.0, 3.0, 10.0)

signal chapter_finished

var exit_zone: Area3D
var finished: bool = false
var seen_farmer: bool = false

var _progress: Ch4Progress
var _barn: FarmBarn
var _house: FarmHouse
var _cellar: FarmCellar
var _monsters: FarmMonsters
var _generation: int = 0
var _herd_left: float = 0.0
var _tv_started: bool = false


func build(builder: GrayBuilder, progress: Ch4Progress, barn: FarmBarn, house: FarmHouse, cellar: FarmCellar, monsters: FarmMonsters) -> void:
	_progress = progress
	_barn = barn
	_house = house
	_cellar = cellar
	_monsters = monsters
	progress.flag_changed.connect(_on_flag)
	progress.restored.connect(_on_restored)
	house.living_zone.body_entered.connect(_on_living_entered)
	cellar.hoist.lowered.connect(_on_hoisted)
	exit_zone = Area3D.new()
	exit_zone.name = "YardExit"
	exit_zone.collision_layer = 0
	exit_zone.collision_mask = 2
	exit_zone.position = EXIT_AT
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = EXIT_SIZE
	shape.shape = box
	exit_zone.add_child(shape)
	builder.root.add_child(exit_zone)


func _process(delta: float) -> void:
	if _herd_left > 0.0:
		_herd_left -= delta
		_turn_the_herd(delta)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	_watch_farmer()
	_check_exit()


## The chapter ends when keys and badge are taken and every living player stands in the yard.
func _check_exit() -> void:
	if finished or not (_progress.has(&"keys") and _progress.has(&"badge")):
		return
	var living: Array[Node] = get_tree().get_nodes_in_group(&"players").filter(func(p: Node) -> bool: return not (p as Player).is_dead)
	if living.is_empty():
		return
	var inside: Array[Node3D] = exit_zone.get_overlapping_bodies()
	for player: Node in living:
		if not inside.has(player as Node3D):
			return
	# After a reload inside chapter 5 the saved flags look like "chapter 4 done"; do not end the game.
	if ChapterDirector.current != null and ChapterDirector.current.chapter != 4:
		return
	finished = true
	_progress.set_flag(&"done")
	if ChapterDirector.current != null:
		ChapterDirector.current.complete_chapter(4)
	chapter_finished.emit()


## The first time the farmer is seen: the special line.
func _watch_farmer() -> void:
	var farmer: FarmFarmer = _monsters.farmer
	if seen_farmer or not farmer.is_active or farmer.sight_meter <= 0.0:
		return
	seen_farmer = true
	_bark("C4_BARK_SEE_FARMER")


func _on_flag(flag: StringName, value: bool) -> void:
	if not multiplayer.is_server() or _progress.is_restoring or not value:
		return
	match flag:
		&"fuse_a":
			_apply_herd_turn.rpc()
		&"reveal":
			_play_reveal()
		&"escaped":
			_bark("C4_BARK_ESCAPED")
		&"power":
			_play_power_on()


func _on_restored() -> void:
	_generation += 1
	finished = false
	seen_farmer = _progress.has(&"reveal")
	_herd_left = 0.0


func _on_hoisted() -> void:
	if multiplayer.is_server() and not _progress.is_restoring:
		_monsters.alert_farmer(_cellar.body.global_position)


# ---- the herd -----------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_herd_turn() -> void:
	_herd_left = HERD_TURN_SECONDS


## Every cow looks at the nearest player, whatever the distance (the cow's own rule only follows within 8 m).
func _turn_the_herd(delta: float) -> void:
	for cow: HerdCow in _barn.cows:
		var head: Node3D = cow.get(&"_head") as Node3D
		var nearest: Player = null
		var gap: float = INF
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var player: Player = node as Player
			var apart: float = player.global_position.distance_to(cow.global_position)
			if not player.is_dead and apart < gap:
				gap = apart
				nearest = player
		if head == null or nearest == null:
			continue
		var to: Vector3 = nearest.global_position - head.global_position
		var wanted: float = clampf(angle_difference(cow.global_rotation.y, atan2(-to.x, -to.z)), -1.2, 1.2)
		head.rotation.y = rotate_toward(head.rotation.y, wanted, 4.0 * delta)


# ---- the TV -------------------------------------------------------------------------------

func _on_living_entered(body: Node3D) -> void:
	if not multiplayer.is_server() or _tv_started or not body is Player or _progress.is_restoring:
		return
	_tv_started = true
	var gen: int = _generation
	await get_tree().create_timer(TV_DELAY, false).timeout
	if gen != _generation:
		return
	_apply_tv.rpc(true)
	_say_all("C4_TV_AD")
	await get_tree().create_timer(TV_AD_SECONDS, false).timeout
	if gen != _generation:
		return
	_say_all("C4_TV_STATIC")
	_apply_tv.rpc(false)


@rpc("authority", "call_local", "reliable")
func _apply_tv(advert: bool) -> void:
	var screen: StandardMaterial3D = _house.tv.material_override as StandardMaterial3D
	screen.albedo_color = Color(0.6, 0.85, 1.0) if advert else Color(0.5, 0.5, 0.5)
	screen.emission_enabled = true
	screen.emission = screen.albedo_color
	_house.tv_light.visible = true
	# STUB: the 2006 advert is text only; a real jingle and picture come with the art pass.
	Sfx.play_at(self, "switch", _house.tv.global_position, 0.0, 0.6, 20.0)


# ---- the farmer climbs out ----------------------------------------------------------------

func _play_reveal() -> void:
	var gen: int = _generation
	var door: Door = _house.cellar_door
	NoiseSystem.report(door.global_position, 15.0, NoiseSystem.Kind.DOOR)
	_cue.rpc("hit_wood", door.global_position, 0.6)
	await get_tree().create_timer(REVEAL_CHAIN_AT, false).timeout
	if gen != _generation:
		return
	door.monster_open(STAIR_MID, true)
	_cue.rpc("slam_metal", door.global_position, 0.8)
	await get_tree().create_timer(REVEAL_FARMER_AT - REVEAL_CHAIN_AT, false).timeout
	if gen != _generation:
		return
	_monsters.farmer.activate(STAIR_MID)
	_unfold.rpc()
	_bark("C4_BARK_SEE_FARMER")
	var target: Player = _nearest_player(STAIR_MID)
	if target != null:
		_monsters.alert_farmer(target.global_position)


@rpc("authority", "call_local", "reliable")
func _unfold() -> void:
	_monsters.farmer.unfold(UNFOLD_SECONDS)


@rpc("authority", "call_local", "reliable")
func _cue(sound: String, at: Vector3, volume: float) -> void:
	Sfx.play_at(self, sound, at, linear_to_db(volume), 1.0, 40.0)


# ---- the farm wakes up --------------------------------------------------------------------

func _play_power_on() -> void:
	var gen: int = _generation
	NoiseSystem.report(FarmLayout.FUSE_BOX, SIREN_RADIUS, NoiseSystem.Kind.ENGINE)
	NoiseSystem.report(_barn.grinder.global_position, GRINDER_RADIUS, NoiseSystem.Kind.ENGINE)
	_siren.rpc()
	_bark("C4_BARK_POWER")
	await get_tree().create_timer(SIREN_SECONDS, false).timeout
	if gen == _generation:
		_monsters.update_zones()


@rpc("authority", "call_local", "reliable")
func _siren() -> void:
	# STUB: no siren sample yet; a car engine at low pitch stands in for 5 s.
	var voice: AudioStreamPlayer3D = Sfx.play_at(self, "engine_car", FarmLayout.FUSE_BOX, 3.0, 0.45, 90.0)
	if voice != null:
		get_tree().create_timer(SIREN_SECONDS, false).timeout.connect(voice.queue_free)


# ---- helpers ------------------------------------------------------------------------------

func _say_all(key: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		(node as Player).show_message(key)


func _bark(base_id: String) -> void:
	var director: Node = get_tree().get_first_node_in_group(&"dialogue")
	var near: Player = _nearest_player(_monsters.farmer.global_position)
	if director != null and near != null:
		director.call(&"bark", base_id, near)


func _nearest_player(to: Vector3) -> Player:
	var best: Player = null
	var best_gap: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and player.global_position.distance_to(to) < best_gap:
			best_gap = player.global_position.distance_to(to)
			best = player
	return best
