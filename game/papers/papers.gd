class_name Papers
extends Node3D
## The papers of a map (after the artist's `papers.gd`): a newspaper, the farmer's diary or a torn-off half of one of its
## pages at every mark `paper_*` (+Y out of what it lies on, -Z the top of the page). Any level calls it once:
##   Papers.create(self, model)        # last in _ready(), on every peer
## A newspaper is only read, by whoever wants to. The diary and its halves are the whole team's: the host decides who
## found what (`Diary`), and what was found is gone from the map.

const NODE_NAME: String = "Papers"
const PREFIX: String = "paper_"
const LAYER: int = 1 << 2
const TOUCH: Vector3 = Vector3(0.26, 0.1, 0.32)
## The host gives a half only to somebody this near.
const REACH: float = 3.5

## Whether the halves of the second part of the diary lie there: the ways under the ground are open.
var is_below_open: bool = true:
	set(value):
		is_below_open = value
		refresh()
## Id ("news_05", "diary_book", "diary_07") -> its body in the world.
var sheets: Dictionary[String, StaticBody3D] = {}

var _notebook: Notebook


static func create(level: Node3D, model: Node3D) -> Papers:
	var papers: Papers = Papers.new()
	papers.name = NODE_NAME
	level.add_child(papers)
	for node: Node in model.find_children(PREFIX + "*", "Node3D", true, false):
		if not node is MeshInstance3D:
			papers._lay(String(node.name).trim_prefix(PREFIX), (node as Node3D).global_transform)
	papers._follow_notebook()
	papers.refresh()
	return papers


## The number of a half of the diary, 0 for anything else.
static func sheet_number(id: String) -> int:
	return id.trim_prefix("diary_").to_int() if id.begins_with("diary_") else 0


func _lay(id: String, at: Transform3D) -> void:
	var look: Node3D = PaperMesh.of(id)
	if look == null:
		push_warning("Papers: nothing to lay at '%s'" % id)
		return
	var body: StaticBody3D = StaticBody3D.new()
	body.name = id.to_pascal_case()
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = TOUCH
	shape.shape = box
	shape.position.y = TOUCH.y / 2.0
	body.add_child(shape)
	body.add_child(look)
	ItemAura.attach(look)
	var use: Interactable = Graybox.add_interactable(body, "PROMPT_READ")
	use.hand = &"take"
	if id.begins_with("news_"):
		# Put back where it lay: the host has nothing to decide.
		use.is_local = true
		use.interacted.connect(func(player: Player) -> void: PaperReader.open(player, id))
	else:
		use.prompt_key = "PROMPT_PICK_UP"
		use.interacted.connect(_on_taken.bind(id))
	add_child(body)
	body.global_transform = at.orthonormalized()
	sheets[id] = body


func _process(_delta: float) -> void:
	_follow_notebook()


## The notebook of a session may come after the level.
func _follow_notebook() -> void:
	if Notebook.current != _notebook:
		_notebook = Notebook.current
		if _notebook != null:
			_notebook.changed.connect(refresh)
		refresh()


## What the team has found is gone from the map (and there again after a checkpoint from before).
func refresh() -> void:
	var found: Array[int] = Diary.found()
	for id: String in sheets:
		var number: int = sheet_number(id)
		var there: bool = true
		if id == "diary_book":
			there = not Diary.has_book()
		elif number > 0:
			there = not found.has(number) and (is_below_open or number < Diary.FIRST_BELOW)
		sheets[id].visible = there
		sheets[id].collision_layer = LAYER if there else 0


## Host only.
func _on_taken(player: Player, id: String) -> void:
	if not multiplayer.is_server() or not sheets[id].visible or player.global_position.distance_to(sheets[id].global_position) > REACH:
		return
	var is_new: bool = Diary.find_book() if id == "diary_book" else Diary.find_sheet(sheet_number(id))
	if not is_new:
		return
	var peer: int = player.get_multiplayer_authority()
	if peer == multiplayer.get_unique_id():
		_show(id)
	elif multiplayer.get_peers().has(peer):
		_show.rpc_id(peer, id)


## The finder reads it at once.
@rpc("authority", "call_remote", "reliable")
func _show(id: String) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and player.multiplayer == multiplayer and sheets.has(id):
			PaperReader.open(player, id)
