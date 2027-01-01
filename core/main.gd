extends Node
## The one scene the game always runs (docs/TECH_ARCHITECTURE.md section 3).
## The 3D world is drawn at low resolution; the UI stays sharp.
## Solo starts at once; hosting or joining goes through the lobby first.

## Pictures of a new level drawn before the loading screen opens.
const FRAMES_UNDER_COVER: int = 6
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const LEVELS: Array[String] = [
	"res://levels/sandbox/sandbox.tscn", "res://levels/sandbox/sandbox_b.tscn", "res://levels/arena/arena.tscn",
	"res://levels/barn_east/barn_east.tscn",
	# The retired five-chapter story (indices 4-7); the new story is appended below.
	"res://levels/ch1_steppe/ch1_steppe.tscn", "res://levels/ch2_police/ch2_police.tscn",
	"res://levels/ch3_hunt/ch3_hunt.tscn", "res://levels/farm/farm.tscn",
	# The four chapters of the first act (indices 8-11; Chapters.TABLE).
	"res://levels/n1_station/n1_station.tscn", "res://levels/n2_farm/n2_farm.tscn",
	"res://levels/n3_village/n3_village.tscn", "res://levels/n4_forest/n4_forest.tscn",
	# The artist's two riverside locations: chapter 1 is played here (index 12; Chapters.TABLE).
	"res://levels/riverside_road/riverside_road.tscn",
	# Chapter 1 after the time skip: the embankment road, the lone tree, the herd and the corn (index 13).
	"res://levels/steppe_road/steppe_road.tscn",
	# The artist's farm: chapter 2 is played here (index 14; Chapters.TABLE).
	"res://levels/farmstead/farmstead.tscn",
]
const BARN_LEVEL: int = 3
const SPAWN_POINT: Vector3 = Vector3(0.0, 0.0, 9.0)
## Side by side, so nobody appears inside another player.
const SPAWN_SPACING: float = 1.0
## A little longer than Steam itself tries (SteamService.CONNECT_MSEC), so that its reason is known.
const STEAM_CONNECT_SECONDS: float = 35.0
## No checkpoint is written this long after a reload begins (loading + restoring takes about 1 s).
const LOAD_QUIET_SECONDS: float = 6.0

@onready var _players: Node = %Players
@onready var _spawner: MultiplayerSpawner = %PlayerSpawner
@onready var _hud: Hud = %Hud
@onready var _menu: PanelContainer = %DevMenu
@onready var _lobby: Lobby = %Lobby
@onready var _loader: LevelLoader = %LevelLoader
@onready var _loading: Control = %Loading

var _level_index: int = 0
## Host only: a save to put back as soon as the next level is in place.
var _restore_pending: Dictionary = {}
var _checkpoints: CheckpointService
var _deaths: DeathDirector
var _hints: HintDirector
var _monsters: MonsterDirector
var _chapters: ChapterDirector
var _cut: SeamlessCut
var _arrivals: Arrivals
## This peer is coming into a game that already runs: the loading screen stays until its body is there.
var _is_coming_in: bool = false
## The host has left while the last card was up: the run that ends when it is closed was theirs.
var _is_guests_end: bool = false
## A level asked for while another was still loading (-1 = none).
var _pending_level: int = -1
## Counts the levels loaded alone: only the latest one opens the screen.
var _solo_load: int = 0
## False lets a test run the story on its own clock, without the cutscenes (docs/CUTSCENES.md).
var play_scenes: bool = true


## Every button in the game clicks, whichever menu made it.
func _click_when_pressed(node: Node) -> void:
	var button: BaseButton = node as BaseButton
	if button == null or button.has_meta(&"clicks") or MenuSounds.has(button):
		return
	button.set_meta(&"clicks", true)
	button.pressed.connect(_click)


## The click of the menu is heard in a stopped game too.
func _click() -> void:
	var heard: AudioStreamPlayer = Sfx.play_flat(self, "click", -6.0)
	if heard != null:
		heard.process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	# The real game plays its scripted scenes (a level built on its own, as in a test, does not).
	CutscenePlayer.enabled = play_scenes
	# Only the real game: a tool or a test that builds this scene keeps the window it asked for.
	if get_tree().current_scene == self:
		Settings.screen_mode.apply(Settings.screen)
		var pace: FramePace = FramePace.new()
		pace.world = $Screen
		add_child(pace)
	var noises: NoiseSystem = NoiseSystem.new()
	noises.name = "NoiseSystem"
	$Screen/SubViewport.add_child(noises)
	if DevMode.is_enabled():
		_add_developer_tools()
	var post: ShaderMaterial = ShaderMaterial.new()
	post.shader = preload("res://assets/shaders/psx_post.gdshader")
	($Screen as CanvasItem).material = post
	Settings.applied.connect(_follow_quality)
	($Screen as Control).resized.connect(_follow_quality)
	_follow_quality()
	get_tree().node_added.connect(_click_when_pressed)
	_show_main_menu()
	_add_system(Notebook.new(), "Notebook")
	add_child(TapeLog.new())
	ItemTools.register_defaults()
	_add_system(DialogueDirector.new(), "DialogueDirector")
	_checkpoints = CheckpointService.new()
	_add_system(_checkpoints, "CheckpointService")
	_monsters = MonsterDirector.new()
	_add_system(_monsters, "MonsterDirector")
	_add_system(MusicDirector.new(), "MusicDirector")
	_add_system(QuietDirector.new(), "QuietDirector")
	_hints = HintDirector.new()
	_add_system(_hints, "HintDirector")
	_deaths = DeathDirector.new()
	_add_system(_deaths, "DeathDirector")
	_add_system(StressDirector.new(), "StressDirector")
	_add_system(ShopService.new(), "ShopService")
	add_child(KillDirector.new())
	_chapters = ChapterDirector.new()
	_add_system(_chapters, "ChapterDirector")
	_cut = SeamlessCut.create($Screen as SubViewportContainer)
	_add_system(_cut, "SeamlessCut")
	_arrivals = Arrivals.new()
	_add_system(_arrivals, "Arrivals")
	_arrivals.body_missing.connect(_spawn_missing)
	Net.handshake.describe_game = _describe_game
	Net.handshake.game_offered.connect(_build_running_game)
	Net.joined_late.connect(_on_joined_late)
	Net.player_joined.connect(_on_player_joined)
	_chapters.level_requested.connect(_go_to_level)
	_chapters.level_expected.connect(func(index: int) -> void: _loader.preload_level(LEVELS[index]))
	_chapters.game_finished.connect(_back_to_main_menu)
	_deaths.restart_requested.connect(_restart_team)
	_checkpoints.reached.connect(_on_checkpoint_reached)
	_menu.connect(&"kill_requested", _kill_me)
	_menu.connect(&"barn_requested", _go_to_level.bind(BARN_LEVEL))
	_menu.connect(&"continue_requested", _continue)
	_menu.connect(&"reload_requested", _reload_checkpoint)
	_lobby.leave_requested.connect(_leave_to_main_menu)
	# The meeting under the bridge covers everything too.
	_lobby.visibility_changed.connect(_show_world)
	_spawner.spawn_function = _create_player
	_players.child_entered_tree.connect(_on_player_added)
	_menu.connect(&"host_requested", _host)
	_menu.connect(&"join_requested", _join)
	_menu.connect(&"steam_host_requested", _host_steam)
	if _menu.has_signal(&"lobby_code_requested"):
		_menu.connect(&"lobby_code_requested", _join_steam)
	Net.steam.lobby_created.connect(_on_lobby_created)
	Net.steam.lobby_joined.connect(_on_lobby_joined)
	Net.steam.invite_accepted.connect(_on_invite_accepted)
	Net.steam.failed.connect(_drop_to_solo)
	_menu.connect(&"leave_requested", _return_to_solo.bind("DEV_SOLO"))
	Net.started.connect(_on_game_started)
	Net.player_left.connect(_on_player_left)
	# Deferred: the connection must not be closed while its own packet is being read.
	Net.rejected.connect(_drop_to_solo, CONNECT_DEFERRED)
	_loader.is_player = func(peer_id: int) -> bool: return Net.registry.entries.has(peer_id)
	_loader.peer_timed_out.connect(Net.reject.bind("MSG_LOAD_TIMEOUT"))
	_loader.level_ready.connect(_spawn_everyone)
	_loader.loading_changed.connect(_on_loading_changed)
	_loader.swapping.connect(_on_swapping)
	_loader.closing.connect(_cut.close)
	_loader.read_ahead.connect(_on_read_ahead)
	_menu.connect(&"next_level_requested", _next_level)
	(%PauseMenu as PauseMenu).main_menu_requested.connect(_leave_to_main_menu)
	(%PauseMenu as PauseMenu).checkpoint_requested.connect(_return_to_checkpoint)
	(%PauseMenu as PauseMenu).beginning_requested.connect(_return_to_the_beginning)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_menu.call.bind(&"show_status", "NET_CONNECTED"))
	multiplayer.connection_failed.connect(_drop_to_solo.bind("MSG_CONNECT_FAILED"))
	multiplayer.server_disconnected.connect(_on_host_left)
	_spawn(1)
	_apply_command_line()


## A node that talks to the other peers needs the same path on every peer. Without a name Godot makes one up from a counter
## (@Node@382), which depends on how many buttons the main menu had, and then nothing the host sends arrives.
func _add_system(system: Node, system_name: String) -> void:
	system.name = system_name
	add_child(system)


## The free camera (F4) and the panel (F6), see docs/DEV_MODE.md.
func _add_developer_tools() -> void:
	add_child(DevFlyCam.create($Screen/SubViewport))
	var panel: DevPanel = DevPanel.new()
	panel.name = "DevPanel"
	panel.chapter_requested.connect(_start_chapter)
	panel.level_requested.connect(_dev_level)
	panel.save_requested.connect(_dev_checkpoint)
	add_child(panel)


func _exit_tree() -> void:
	# The engine does not let go of the project's own pointer by itself, and then complains of it at the end.
	Input.set_custom_mouse_cursor(null)
	CutscenePlayer.enabled = false
	Net.handshake.describe_game = Callable()


func _process(_delta: float) -> void:
	_hud.show_connection(_describe_connection())


## Two windows look alike, so each one always says what it is.
func _describe_connection() -> String:
	var peer: MultiplayerPeer = multiplayer.multiplayer_peer
	if peer is OfflineMultiplayerPeer:
		# Playing alone there is nothing to say; the words are for the development menu.
		return tr("NET_OFFLINE") if PauseMenu.dev_open else ""
	if peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return tr("NET_CONNECTING")
	var count: int = Net.registry.entries.size()
	var text: String = tr("NET_HOST_LINE") % count
	if not multiplayer.is_server():
		text = tr("NET_JOINED_LINE") % count
		# Steam does not report a ping.
		var ping: int = Net.ping_ms(1)
		if ping >= 0:
			text += tr("NET_PING") % ping
	# Voices come from the characters, so there is none before the game starts.
	if Net.steam.is_available and Net.is_started:
		match Settings.voice_mode:
			Settings.VoiceMode.PUSH_TO_TALK:
				text += "  |  " + (tr("NET_MIC_ON") if Input.is_action_pressed(VoiceChat.ACTION) else tr("NET_MIC_HOLD") % ControlBindings.label_of(VoiceChat.ACTION))
			Settings.VoiceMode.OPEN_MIC:
				text += "  |  " + tr("NET_MIC_OPEN")
			Settings.VoiceMode.OFF:
				text += "  |  " + tr("NET_MIC_OFF")
	return text


## Development shortcuts: --host, --join or --join=<address>. Steam adds +connect_lobby.
func _apply_command_line() -> void:
	var invited_to: int = SteamService.lobby_from_arguments(OS.get_cmdline_args())
	if invited_to != 0:
		_join_steam(invited_to)
		return
	for argument: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if argument == "--host":
			_host()
		elif argument == "--join":
			_join("127.0.0.1")
		elif argument.begins_with("--join="):
			_join(argument.trim_prefix("--join="))


func _host() -> void:
	if _is_in_session():
		return
	_return_to_solo("DEV_SOLO")
	var error: Error = Net.host()
	if error != OK:
		_menu.call(&"show_status", "MSG_HOST_FAILED")
		_hud.show_message("MSG_HOST_FAILED")
		_back_to_menu_because.call_deferred("MSG_HOST_FAILED")
		return
	_enter_lobby()
	_menu.call(&"show_status", "NET_HOSTING")


func _join(address: String) -> void:
	if _is_in_session():
		return
	_return_to_solo("DEV_SOLO")
	var error: Error = Net.join(address)
	if error != OK:
		_menu.call(&"show_status", "MSG_CONNECT_FAILED")
		_hud.show_message("MSG_CONNECT_FAILED")
		_back_to_menu_because.call_deferred("MSG_CONNECT_FAILED")
		return
	# The host spawns everyone, including us, after the lobby.
	_enter_lobby()
	_menu.call(&"show_status", "NET_CONNECTING")


## A Steam game starts in two steps: first Steam makes the lobby, then we host on it.
func _host_steam() -> void:
	if _is_in_session():
		return
	_return_to_solo("DEV_SOLO")
	_menu.call(&"show_status", "NET_STEAM_LOBBY")
	_enter_lobby("NET_STEAM_LOBBY")
	Net.steam.create_lobby()


func _on_lobby_created(_lobby_id: int) -> void:
	var error: Error = Net.host_steam()
	if error != OK:
		_drop_to_solo("MSG_HOST_FAILED")
		return
	_enter_lobby()
	_menu.call(&"show_status", "NET_HOSTING_STEAM")


## Leaving a game ends it for everyone when we host, so ask first.
func _on_invite_accepted(lobby_id: int) -> void:
	if lobby_id == Net.steam.lobby_id:
		return
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_join_steam(lobby_id)
		return
	var question: ConfirmationDialog = ConfirmationDialog.new()
	question.dialog_text = "UI_LEAVE_FOR_INVITE"
	question.process_mode = Node.PROCESS_MODE_ALWAYS
	question.confirmed.connect(_join_steam.bind(lobby_id))
	question.visibility_changed.connect(
		func() -> void:
			if not question.visible:
				question.queue_free()
	)
	$UI.add_child(question)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	question.popup_centered()


## An accepted invitation takes us out of whatever we were doing.
func _join_steam(lobby_id: int) -> void:
	_return_to_solo("DEV_SOLO")
	_menu.call(&"show_status", "NET_STEAM_JOINING")
	_enter_lobby("NET_STEAM_JOINING")
	Net.steam.join_lobby(lobby_id)


func _on_lobby_joined(lobby_id: int) -> void:
	if Net.join_steam(lobby_id) != OK:
		_drop_to_solo("MSG_CONNECT_FAILED")
		return
	_enter_lobby()
	_menu.call(&"show_status", "NET_CONNECTING")
	# Steam does not give up by itself.
	var attempt: MultiplayerPeer = multiplayer.multiplayer_peer
	await get_tree().create_timer(STEAM_CONNECT_SECONDS).timeout
	if (
		multiplayer.multiplayer_peer == attempt
		and attempt.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED
	):
		_drop_to_solo("MSG_CONNECT_FAILED")


## True while hosting or joined; the player has to press Leave first.
func _is_in_session() -> bool:
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return false
	_menu.call(&"show_status", "NET_LEAVE_FIRST")
	return true


func _return_to_solo(status: String) -> void:
	_solo_load += 1
	_is_coming_in = false
	_restore_pending = {}
	_arrivals.forget()
	Net.leave()
	_deaths.abandon()
	Notebook.current.clear()
	PhoneMemory.clear()
	_lobby.visible = false
	_remove_players()
	_loader.cancel()
	_cut.abandon()
	_pending_level = -1
	# A level loaded alone has its own loading screen, which nobody else would close.
	_on_loading_changed(false)
	# A fresh room, so nothing from the session stays behind.
	_level_index = 0
	_loader.show_level(load(LEVELS[0]) as PackedScene)
	_spawn(1)
	_menu.call(&"show_status", status)


## `waiting`: what the player reads until the host has let them in.
func _enter_lobby(waiting: String = "NET_CONNECTING") -> void:
	_remove_players()
	# An invitation is accepted outside the game: then the menu is still up, over the lobby.
	for child: Node in $UI.get_children():
		if child is MainMenu and (child as MainMenu).visible:
			(child as MainMenu).dismiss()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_lobby.open(waiting)


func _on_game_started() -> void:
	# (The lobby rings once more and goes when the loading screen is there.)
	if not multiplayer.is_server():
		return
	if _restore_pending.is_empty():
		_start_story()
	else:
		# Continue from the lobby: the saved level and story, not a new run.
		_enter_saved_game(_restore_pending)


## Host only. The bodies stay, so no synchronizer is torn down while packets are in flight.
## The first screen of a real launch. Scripted runs (tests, probes) start straight in the game.
func _show_main_menu() -> void:
	if _is_scripted_run():
		return
	_build_main_menu()
	# Only the real game asks for it: a tool or a test that builds this scene never meets it.
	if get_tree().current_scene == self and not Settings.brightness_seen and not _is_called_into_a_game():
		BrightnessScreen.open(self)


## Started by an invitation (or --host, --join): the friends are waiting, the brightness can be asked for next time.
func _is_called_into_a_game() -> bool:
	if SteamService.lobby_from_arguments(OS.get_cmdline_args()) != 0:
		return true
	return Array(OS.get_cmdline_args() + OS.get_cmdline_user_args()).any(
		func(argument: String) -> bool: return argument.begins_with("--host") or argument.begins_with("--join"))


## Tests and probes run without a main menu.
func _is_scripted_run() -> bool:
	var arguments: PackedStringArray = OS.get_cmdline_args()
	return arguments.has("-s") or arguments.has("--script") or DisplayServer.get_name() == "headless"


## The menu again, unless it is already up (or this is a scripted run).
func _ensure_main_menu() -> void:
	if _is_scripted_run():
		return
	for child: Node in $UI.get_children():
		if child is MainMenu:
			if (child as MainMenu).visible:
				return
			child.queue_free()
	_build_main_menu()


## The player is back at the first screen, with the reason on it. Deferred: the old menu may be closing right now.
func _back_to_menu_because(key: String) -> void:
	_ensure_main_menu()
	for child: Node in $UI.get_children():
		if child is MainMenu and (child as MainMenu).visible:
			var reason: int = Net.steam.end_reason if key == "MSG_CONNECT_FAILED" else 0
			(child as MainMenu).show_status("%s (Steam %d)" % [tr(key), reason] if reason != 0 else key)


## The pause menu's way out: the session is over, the save stays.
func _leave_to_main_menu() -> void:
	_chapters.close_screens()
	_return_to_solo("DEV_SOLO")
	_ensure_main_menu()


func _build_main_menu() -> void:
	var menu: MainMenu = MainMenu.new()
	menu.level_count = LEVELS.size()
	$UI.add_child(menu)
	$UI.move_child(menu, $UI.get_child_count() - 1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# The menu covers everything: the world behind it is not drawn for nothing.
	menu.visibility_changed.connect(_show_world)
	menu.tree_exited.connect(_show_world, CONNECT_DEFERRED)
	_show_world()
	menu.solo_requested.connect(_start_story)
	menu.chapter_requested.connect(_start_chapter)
	menu.continue_requested.connect(_continue)
	menu.checkpoint_requested.connect(_continue_from)
	menu.beginning_requested.connect(_continue_from.bind(-1))
	menu.steam_host_requested.connect(_host_steam)
	menu.join_requested.connect(_join)
	menu.lobby_code_requested.connect(_join_steam)


## The low preset draws the picture at fewer pixels; the smooth picture is laid out for the size of the window.
func _follow_quality() -> void:
	WorldPicture.show_on($Screen as SubViewportContainer, $Screen/SubViewport as SubViewport, Settings.render_shrink(), Settings.is_smooth())
	($Screen/SubViewport as SubViewport).positional_shadow_atlas_size = Settings.shadow_atlas()
	RenderingServer.directional_shadow_atlas_set_size(Settings.sun_atlas(), true)


func _show_world() -> void:
	if not is_inside_tree():
		return
	($Screen as Control).visible = not _lobby.visible and not $UI.get_children().any(
			func(child: Node) -> bool: return child is MainMenu and (child as MainMenu).visible and not child.is_queued_for_deletion())
	_hud.visible = ($Screen as Control).visible
	# Nor does anybody breathe in it: every move there would have the still picture drawn again.
	_players.process_mode = Node.PROCESS_MODE_INHERIT if ($Screen as Control).visible and not _loading.visible else Node.PROCESS_MODE_DISABLED


## Host or solo: a new run from chapter 1 (the main menu's Play and the lobby's Start).
func _start_story() -> void:
	if not multiplayer.is_server():
		return
	_forget_the_old_run(1)
	_chapters.new_game()
	_go_to_level(Chapters.level_index(1))


## A new run starts clean: no save in memory, no old hints, notes, dead players or play time.
func _forget_the_old_run(first_chapter: int = 0) -> void:
	ShopService.current.start_afresh()
	ScareDirector.forget_the_evening()
	ArmanKnock.forget()
	_checkpoints.history.clear(first_chapter)
	_start_clean()


func _start_clean() -> void:
	_checkpoints.last = {}
	_checkpoints.play_seconds = 0.0
	_hints.reset()
	_deaths.reset()
	if Notebook.current != null:
		Notebook.current.restore({"objective": "", "entries": []})


## Host or solo: a chapter picked from the list, with the starting items and no earlier evidence.
func _start_chapter(chapter: int) -> void:
	if not multiplayer.is_server():
		return
	_forget_the_old_run(chapter)
	_chapters.start_chapter(chapter)


## The ending screen was closed.
func _back_to_main_menu() -> void:
	# The run is over: its save, hints and dead players must not leak into the next one.
	# A guest whose host has gone is their own host by now, but it was not their run.
	if multiplayer.is_server() and not _is_guests_end:
		_forget_the_old_run()
	_is_guests_end = false
	_return_to_solo("DEV_SOLO")
	_build_main_menu()


## Where a level wants its players to start: its own spawn_point, else the old fixed point.
## The direction the next players line up in (a level may set `spawn_step`, e.g. against a wall).
func _level_step() -> Vector3:
	var level: Node = $Screen/SubViewport.get_node_or_null(^"Level")
	if level != null and level.get(&"spawn_step") is Vector3:
		return level.get(&"spawn_step") as Vector3
	return Vector3.RIGHT


func _level_spawn() -> Vector3:
	var level: Node = $Screen/SubViewport.get_node_or_null(^"Level")
	if level != null and level.get(&"spawn_point") is Vector3:
		return level.get(&"spawn_point") as Vector3
	return SPAWN_POINT


func _change_level(index: int, seamless: bool = false) -> void:
	if _loader.is_loading:
		# Not lost: it runs as soon as the current load is over.
		_pending_level = index
		return
	_level_index = index
	_loader.change_level(LEVELS[index], seamless)


## Solo or host: go straight to a level (the development menu).
func _go_to_level(index: int) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_level_index = index
		if await _show_alone(index, _chapters.is_seamless):
			_settle_offline_level()
	elif Net.is_started:
		_change_level(index, _chapters.is_seamless)


## Solo: the level is read in the background and built under the loading screen, and the first pictures of it (the slow
## ones) are drawn before the screen opens. False when another level was asked for meanwhile.
## A seamless change is played on; there is no loading screen (SeamlessCut).
func _show_alone(index: int, seamless: bool = false) -> bool:
	if _is_scripted_run():
		_put_level(load(LEVELS[index]) as PackedScene, seamless)
		if seamless:
			_open_after_first_frames(_solo_load)
		return true
	_solo_load += 1
	var mine: int = _solo_load
	if not seamless:
		_on_loading_changed(true)
	ResourceLoader.load_threaded_request(LEVELS[index])
	await get_tree().process_frame
	var asked: int = Time.get_ticks_msec()
	var is_late: bool = false
	while ResourceLoader.load_threaded_get_status(LEVELS[index]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if seamless and not is_late and Time.get_ticks_msec() - asked > LevelLoader.LATE_SECONDS * 1000.0:
			is_late = true
			_cut.close()
		await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get(LEVELS[index]) as PackedScene
	if mine != _solo_load:
		return false
	if scene == null:
		push_error("Could not load " + LEVELS[index])
		_drop_to_solo("MSG_LEVEL_FAILED")
		return false
	_put_level(scene, seamless)
	_open_after_first_frames(mine)
	return true


## Every peer: the farm is read; its model is made ready a little in every frame, while they still ride through the corn.
func _on_read_ahead(path: String) -> void:
	if path == LEVELS[FarmsteadStory.LEVEL_INDEX]:
		FarmsteadKit.prepare()
	elif path == "":
		FarmsteadKit.forget()


func _put_level(scene: PackedScene, seamless: bool) -> void:
	if seamless:
		_on_swapping(false)
	_loader.show_level(scene)
	if seamless:
		_on_swapping(true)


## Every peer: a seamless change of level, just before the old one goes and as soon as the new one stands.
func _on_swapping(is_in_place: bool) -> void:
	var level: Node = $Screen/SubViewport.get_node_or_null(^"Level")
	if is_in_place:
		_cut.arrive(level)
	else:
		_cut.leave(level)
		_players.process_mode = Node.PROCESS_MODE_DISABLED


func _open_after_first_frames(mine: int) -> void:
	for frame: int in FRAMES_UNDER_COVER:
		await get_tree().process_frame
	if mine == _solo_load:
		_on_loading_changed(false)


## Solo: the level is in place, so put the player at its start and let the story begin there.
func _settle_offline_level() -> void:
	await get_tree().physics_frame
	if not _cut.place_team($Screen/SubViewport.get_node_or_null(^"Level") as Node3D, _level_spawn()):
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			Arrivals.send(node as Player, _level_spawn())
	_chapters.on_level_ready(_level_index)


func _next_level() -> void:
	if multiplayer.is_server() and Net.is_started:
		_change_level((_level_index + 1) % LEVELS.size())


func _spawn_everyone() -> void:
	_chapters.on_level_ready(_level_index)
	var is_placed: bool = _cut.place_team($Screen/SubViewport.get_node_or_null(^"Level") as Node3D, _level_spawn())
	var peers: Array = Net.registry.entries.keys()
	peers.sort()
	for slot: int in peers.size():
		var peer_id: int = peers[slot]
		var player: Player = _players.get_node_or_null(str(peer_id)) as Player
		if player == null:
			_spawn(peer_id, Net.registry.entries[peer_id]["character"])
		elif not is_placed:
			Arrivals.send(player, _spawn_position(slot))
	# Another level is waiting (the team failed while this one was loading): the save belongs to that one.
	if not _restore_pending.is_empty() and _pending_level < 0:
		var save: Dictionary = _restore_pending
		_restore_pending = {}
		_restore_when_bodies_are_there(save)


func _kill_me() -> void:
	_deaths.request_kill.rpc_id(1, multiplayer.get_unique_id())


func _on_checkpoint_reached(_id: String) -> void:
	_deaths.on_checkpoint(CheckpointService.spawn_of(_checkpoints.last))


## Where a failed team gets up: the last checkpoint's spawn; the level on screen may be the old one
## (the saved level is built after this), so its own spawn is used only when there is no checkpoint (MA-45).
func _restart_spawn() -> Vector3:
	if not _checkpoints.last.is_empty():
		return CheckpointService.spawn_of(_checkpoints.last)
	return _level_spawn()


## Host only: the team failed. Everyone gets up and goes back to the last checkpoint.
func _restart_team() -> void:
	_chapters.record_team_death()
	_deaths.revive_all(_restart_spawn())
	if not _checkpoints.last.is_empty():
		_enter_saved_game(_checkpoints.last)
	elif multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_loader.show_level(load(LEVELS[_level_index]) as PackedScene)
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			Arrivals.send(node as Player, _level_spawn())
	else:
		_change_level(_level_index)


## Host only: Continue, from the file written at the last checkpoint.
func _continue() -> void:
	var result: Dictionary = SaveData.load_save(SaveData.PATH, LEVELS.size())
	if not result["ok"]:
		var key: String = result["error"]
		_menu.call(&"show_status", key)
		_hud.show_message(key)
		if multiplayer.multiplayer_peer is OfflineMultiplayerPeer and _level_index == 0:
			_back_to_menu_because.call_deferred(key)
		return
	_checkpoints.history.read_for(result["save"] as Dictionary, LEVELS.size())
	_enter_saved_game(result["save"] as Dictionary)


## The main menu: the saved run, but from an earlier checkpoint of it (-1: from its beginning).
func _continue_from(index: int) -> void:
	var loaded: Dictionary = SaveData.load_save(SaveData.PATH, LEVELS.size())
	var history: CheckpointHistory = _checkpoints.history
	if loaded["ok"]:
		history.read_for(loaded["save"] as Dictionary, LEVELS.size())
	elif loaded["error"] == SaveData.DAMAGED:
		# The save is broken, but the checkpoints before it are a file of their own.
		history.read_alone(LEVELS.size())
	if not loaded["ok"] and (loaded["error"] != SaveData.DAMAGED or history.saves.is_empty()):
		_continue()
		return
	SeedService.seed_value = CheckpointService.saved_seed(loaded["save"] as Dictionary if loaded["ok"] else history.saves[-1])
	if index < 0:
		_return_to_the_beginning()
	else:
		_return_to_checkpoint(index)


## Host only: everyone goes back to the last checkpoint.
func _reload_checkpoint() -> void:
	if _checkpoints.last.is_empty():
		_hud.show_message("MSG_NO_SAVE")
		return
	_enter_saved_game(_checkpoints.last)


## Host only: the team goes to a checkpoint of this run (the list in the pause menu). It is the last one from now on.
func _return_to_checkpoint(index: int) -> void:
	if not _may_go_back() or index < 0 or index >= _checkpoints.history.saves.size():
		return
	var save: Dictionary = _checkpoints.history.saves[index].duplicate(true)
	SaveData.write(save)
	_checkpoints.last = save
	_enter_saved_game(save)


## Host only: the first chapter of this run again, from its start. The list of checkpoints stays.
func _return_to_the_beginning() -> void:
	if not _may_go_back() or _checkpoints.history.began < 1:
		return
	_start_clean()
	_chapters.start_chapter(_checkpoints.history.began, SeedService.seed_value)


## Host only, a game is running and the team is not already on its way somewhere.
func _may_go_back() -> bool:
	if not multiplayer.is_server() or _loader.is_loading or _loading.visible or _deaths.is_going_back():
		return false
	return Net.is_started or multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func _enter_saved_game(save: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	# The level starts with players standing in its first checkpoint: that must not overwrite this save.
	_checkpoints.quiet_for(LOAD_QUIET_SECONDS)
	ShopService.current.start_afresh()
	_hints.reset()
	_deaths.reset()
	# MA-43: the saved seed goes out with the story state, before any level that reads it is built.
	var saved_seed: int = CheckpointService.saved_seed(save)
	_chapters.restore(save["flags"] as Dictionary, saved_seed)
	var index: int = int(save["level_index"])
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_level_index = index
		_deaths.restoring()
		if await _show_alone(index):
			_restore_when_bodies_are_there(save)
		else:
			_deaths.restored()
	elif Net.is_started:
		_restore_pending = save
		_deaths.restoring()
		_change_level(index)
	else:
		# In the lobby: the game starts with this save (and its seed) when the host presses Start.
		Net.next_seed = saved_seed
		_restore_pending = save
		_menu.call(&"show_status", "NET_SAVE_LOADED")


func _restore_when_bodies_are_there(save: Dictionary) -> void:
	await get_tree().create_timer(0.6, false).timeout
	var level: Node = $Screen/SubViewport.get_node_or_null(^"Level")
	if level != null:
		_checkpoints.restore(level, save, false)
	_deaths.restored()


## Bodies wait, without physics or input, while the floor under them is replaced.
func _on_loading_changed(is_loading: bool) -> void:
	if not is_loading and _pending_level >= 0:
		var next: int = _pending_level
		_pending_level = -1
		_change_level.call_deferred(next)
	_loading.visible = is_loading
	if is_loading:
		_lobby.visible = false
		_arrivals.forget()
		_cut.abandon()
	elif not await _cut.open():
		return
	_players.process_mode = Node.PROCESS_MODE_DISABLED if is_loading else Node.PROCESS_MODE_INHERIT


## The host closed the game. Under the last card nobody is thrown out of it: the story is over, they read to its end and go
## to the menu by themselves, without a word about the host.
func _on_host_left() -> void:
	if not _chapters.is_last_card_up():
		_drop_to_solo("MSG_HOST_LEFT")
		return
	SteamService.note("the host left under the last card")
	_is_guests_end = true
	_return_to_solo("DEV_SOLO")
	# The body of the empty room has taken the mouse, and the card has a button.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _drop_to_solo(message_key: String) -> void:
	SteamService.note("back to the menu: %s" % message_key)
	_return_to_solo("DEV_SOLO")
	# Everybody goes back to the menu, even from under an ending screen (GDD section 16).
	_chapters.close_screens()
	_back_to_menu_because.call_deferred(message_key)
	_hud.show_message(message_key)


func _on_player_left(character: int) -> void:
	_hud.show_message("MSG_PLAYER_LEFT", [PlayerRegistry.CHARACTERS[character]])


# ---- coming into a running game (JoinHandshake) ---------------------------------------------------------------------

## Host: what a newcomer has to build before it is let in; {} while the host itself is between two levels.
func _describe_game() -> Dictionary:
	if not Net.is_started or _loader.is_loading or _pending_level >= 0:
		return {}
	return {"serial": _loader.serial, "level": _level_index, "story": _chapters.share()}


## The newcomer: the host's level is built here, then the host lets us in and everything in it reports its state.
func _build_running_game(game: Dictionary) -> void:
	var index: int = int(game.get("level", -1))
	if index < 0 or index >= LEVELS.size() or not game.get("story") is Array:
		_drop_to_solo("MSG_CONNECT_FAILED")
		return
	_is_coming_in = true
	_solo_load += 1
	var mine: int = _solo_load
	_lobby.visible = false
	_on_loading_changed(true)
	_chapters.take_over(game["story"] as Array)
	_level_index = index
	ResourceLoader.load_threaded_request(LEVELS[index])
	while ResourceLoader.load_threaded_get_status(LEVELS[index]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get(LEVELS[index]) as PackedScene
	if mine != _solo_load:
		return
	if scene == null:
		_drop_to_solo("MSG_LEVEL_FAILED")
		return
	_loader.show_level(scene)
	for frame: int in FRAMES_UNDER_COVER:
		await get_tree().process_frame
	if mine == _solo_load:
		Net.handshake.report_loaded(int(game["serial"]))


## Host: the newcomer gets a body, and looks on until the next checkpoint raises it (like everybody who died).
func _on_joined_late(peer_id: int) -> void:
	if not Net.registry.entries.has(peer_id):
		return
	_chapters.send_to(peer_id)
	_deaths.send_to(peer_id)
	_spawn(peer_id, Net.registry.entries[peer_id]["character"])
	_deaths.look_on(peer_id)


func _on_player_joined(character: int) -> void:
	_hud.show_message("MSG_PLAYER_JOINED", [PlayerRegistry.CHARACTERS[character]])


## Host: somebody in the team has no body, which should not happen: they get one.
func _spawn_missing(peer_id: int) -> void:
	if Net.registry.entries.has(peer_id) and not _players.has_node(str(peer_id)):
		push_warning("Player %d had no body" % peer_id)
		_spawn(peer_id, Net.registry.entries[peer_id]["character"])


## Host only: creates a player here and on every client.
func _spawn(peer_id: int, character: int = 0) -> void:
	var slot: int = _players.get_child_count()
	_spawner.spawn([peer_id, _spawn_position(slot), character])
	_arrivals.expect(peer_id, _spawn_position(slot))


func _spawn_position(slot: int) -> Vector3:
	return _level_spawn() + _level_step() * SPAWN_SPACING * slot


## Runs on every peer. The data carries the position, because the host does not own the body.
func _create_player(data: Array) -> Node:
	var player: Player = PLAYER_SCENE.instantiate()
	var peer_id: int = data[0]
	player.name = str(peer_id)
	player.position = data[1]
	player.character = data[2]
	return player


func _remove_players() -> void:
	_arrivals.forget()
	_hud.unbind()
	for player: Node in _players.get_children():
		# Freed at once so that the name is free for the next spawn.
		_players.remove_child(player)
		player.queue_free()


func _on_peer_disconnected(peer_id: int) -> void:
	var player: Node = _players.get_node_or_null(str(peer_id))
	if multiplayer.is_server() and player != null:
		# What they carried stays behind.
		(player as Player).inventory.drop_all(true)
		player.queue_free()


func _on_player_added(node: Node) -> void:
	var player: Player = node as Player
	if player == null:
		push_error("Not a player, and yet among the players: %s" % node.name)
		return
	if not player.is_node_ready():
		await player.ready
	if player.is_multiplayer_authority():
		_hud.bind(player)
		if _is_coming_in:
			_is_coming_in = false
			_on_loading_changed(false)
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---- developer mode -------------------------------------------------------------------------------------------------

func _dev_level(index: int) -> void:
	if DevMode.is_enabled() and _may_go_back() and index >= 0 and index < LEVELS.size():
		_start_clean()
		_go_to_level(index)


func _dev_checkpoint(save: Dictionary) -> void:
	if DevMode.is_enabled() and _may_go_back():
		_checkpoints.history.add(save)
		_enter_saved_game(save)
