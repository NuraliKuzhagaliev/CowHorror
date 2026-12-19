extends GutTest
## Every player sees the same goal, pages and Tab card. Two peers over ENet in one process, each with its own branch,
## and the names of the nodes that carry the messages (docs/PROJECT_CONTEXT.md: the playtest of 2026-12).

const MAIN: PackedScene = preload("res://core/main.tscn")
const CONNECT_SECONDS: float = 5.0

var _sides: Array[Node] = []
var _apis: Array[SceneMultiplayer] = []


func after_each() -> void:
	for side: Node in _sides:
		var path: NodePath = side.get_path()
		side.free()
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	_sides.clear()
	_apis.clear()


func _side(side_name: String, peer: MultiplayerPeer) -> Notebook:
	var side: Node = Node.new()
	side.name = side_name
	add_child(side)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	_sides.append(side)
	_apis.append(api)
	var book: Notebook = Notebook.new()
	book.name = "Notebook"
	side.add_child(book)
	return book


## The host's notebook and, once connected, the client's.
func _pair(prepare: Callable = Callable()) -> Array[Notebook]:
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var host: Notebook = _side("Host", server)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var client: Notebook = _side("Client", joiner)
	if prepare.is_valid():
		prepare.call(host, client)
	await wait_until(func() -> bool: return _apis[1].get_peers().has(1) and not _apis[0].get_peers().is_empty(), CONNECT_SECONDS)
	return [host, client]


func test_the_systems_of_main_that_send_messages_have_the_same_name_on_every_peer() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(2)
	var unnamed: PackedStringArray = []
	for node: Node in main.find_children("*", "", true, false):
		var script: Script = node.get_script() as Script
		if script != null and not (script.get_rpc_config() as Dictionary).is_empty() and str(main.get_path_to(node)).contains("@"):
			unnamed.append("%s (%s)" % [main.get_path_to(node), script.resource_path.get_file()])
	assert_eq(unnamed, PackedStringArray(), "a made-up name differs between two copies of the game: nothing sent arrives")


func test_the_client_gets_the_goal_and_the_checklist() -> void:
	var books: Array[Notebook] = await _pair()
	books[0].set_objective("N2_OBJ_HELP")
	books[0].set_page("truck", "F2_NOTE_TITLE", "F2_NOTE_TEXT", {"belt": "[ ]"})
	books[0].set_page("truck", "F2_NOTE_TITLE", "F2_NOTE_TEXT", {"belt": "[x]"})
	await wait_until(func() -> bool: return books[1].page("truck").get("codes", {}).get("belt", "") == "[x]", 2.0)
	assert_eq(books[1].objective_key, "N2_OBJ_HELP")
	assert_eq(books[1].entries, books[0].entries)
	assert_eq(books[1].entries.size(), 1, "the page is updated in place")


func test_a_joiner_gets_the_hosts_pages_instead_of_their_own() -> void:
	var books: Array[Notebook] = await _pair(func(host: Notebook, client: Notebook) -> void:
		host.objective_key = "N1_OBJ_RIDE"
		host.entries = [{"title": "DOC_SANDBOX_NOTE_TITLE", "text": "DOC_SANDBOX_NOTE", "codes": {"code": "1"}}]
		client.objective_key = "N2_OBJ_HELP"
		client.entries = [{"title": "F2_NOTE_TITLE", "text": "F2_NOTE_TEXT", "codes": {}}])
	await wait_until(func() -> bool: return books[1].objective_key == "N1_OBJ_RIDE", 2.0)
	assert_eq(books[1].objective_key, "N1_OBJ_RIDE")
	assert_eq(books[1].entries, books[0].entries)


func test_a_checkpoint_puts_the_goal_back_for_the_client_too() -> void:
	var books: Array[Notebook] = await _pair()
	books[0].set_objective("N1_OBJ_RIDE")
	var saved: Dictionary = books[0].snapshot()
	books[0].set_objective("N2_OBJ_HELP")
	books[0].restore(saved)
	await wait_until(func() -> bool: return books[1].objective_key == "N1_OBJ_RIDE", 2.0)
	assert_eq(books[1].objective_key, "N1_OBJ_RIDE")


func test_the_tab_card_of_the_client_runs_on_the_clients_own_clock() -> void:
	var books: Array[Notebook] = await _pair()
	books[0].set_objective("N1_OBJ_RIDE")
	await wait_until(func() -> bool: return books[1].objective_key != "", 2.0)
	var card: GoalHint = add_child_autofree(GoalHint.new())
	card.advance(0.1, books[1].objective_key, true, false)
	card.advance(GoalHint.WAIT + 0.1, books[1].objective_key, true, false)
	assert_true(card.is_called())


func test_leaving_a_session_empties_the_notebook() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	book.set_objective("N1_OBJ_RIDE")
	book.add_hint("DOC_SANDBOX_NOTE_TITLE", "DOC_SANDBOX_NOTE")
	book.clear()
	assert_eq(book.objective_key, "")
	assert_eq(book.entries.size(), 0)
