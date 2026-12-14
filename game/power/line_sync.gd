class_name LineSync
extends Node
## The "all three panels in 2.0 s" rule (docs/story/NEW_MECHANICS.md M15.2). When the first panel turns ON the window opens;
## all panels ON inside it: `success` and the tower's power is restored; else the line trips (`tripped`), every panel
## goes OFF with its relay cleared, the ones that were ON arc, and the breaker is dead for RESET_SECONDS. A failed sync
## draws the cow to the loudest arc. The host decides; one node per level, group `line_syncs`.

signal success
signal tripped

const WINDOW: float = 2.0
const RESET_SECONDS: float = 10.0
const GROUP: StringName = &"line_syncs"

## Restored when the line succeeds (optional: the chapter may do it itself on `success`).
var power: TowerPower
## True once all panels were thrown together; the line stays up (saved).
var solved: bool = false
## Host: seconds since the first panel went ON, while a window is open.
var elapsed: float = 0.0
var window_open: bool = false
## Seconds the breaker stays dead after a trip.
var reset_left: float = 0.0


## The panels of the level (group `fuse_panels`), in a stable order (by node name).
func panels() -> Array[FusePanel]:
	var found: Array[FusePanel] = []
	for node: Node in get_tree().get_nodes_in_group(FusePanel.GROUP):
		found.append(node as FusePanel)
	found.sort_custom(func(a: FusePanel, b: FusePanel) -> bool: return String(a.name) < String(b.name))
	return found


## The line of a tree (the first `LineSync` in it), or null.
static func of(tree: SceneTree) -> LineSync:
	return tree.get_first_node_in_group(GROUP) as LineSync


## The relay settings (seconds, in steps of 5) that make every panel fire together when one player sets them while
## walking the line alone: `walks[i]` is how long he needs from panel i to panel i + 1. The first panel gets `total`;
## each next one gets what is left of it when he arrives. Never outside the dial's 10..240 s.
static func solo_plan(total: float, walks: Array[float]) -> Array[float]:
	var plan: Array[float] = [_snap(total)]
	var spent: float = 0.0
	for walk: float in walks:
		spent += walk
		plan.append(_snap(total - spent))
	return plan


static func _snap(seconds: float) -> float:
	var stepped: float = roundf(seconds / TimeRelay.STEP_SECONDS) * TimeRelay.STEP_SECONDS
	return clampf(stepped, TimeRelay.MIN_SECONDS, TimeRelay.MAX_SECONDS)


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(&"stateful")


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		advance(delta)


## Host: whether a switch may be thrown now (the line is not up yet and the breaker has reset).
func can_throw() -> bool:
	return not solved and reset_left <= 0.0


## Host: the time passes (`_physics_process` calls it; tests call it with exact steps).
func advance(delta: float) -> void:
	reset_left = maxf(reset_left - delta, 0.0)
	if not window_open:
		return
	elapsed += delta
	if elapsed > WINDOW:
		_trip()


## Host: a panel was just switched ON (by a hand or by its relay).
func panel_switched_on(_panel: FusePanel) -> void:
	if solved or reset_left > 0.0:
		return
	if not window_open:
		window_open = true
		elapsed = 0.0
	var all: Array[FusePanel] = panels()
	for panel: FusePanel in all:
		if not panel.is_on:
			return
	_succeed(all)


func _succeed(all: Array[FusePanel]) -> void:
	solved = true
	window_open = false
	for panel: FusePanel in all:
		panel.finish(true)
	success.emit()
	if power != null:
		power.restore()


func _trip() -> void:
	window_open = false
	reset_left = RESET_SECONDS
	var arc_at: Vector3 = Vector3.INF
	for panel: FusePanel in panels():
		if panel.is_on and arc_at == Vector3.INF:
			arc_at = panel.global_position
		panel.trip(RESET_SECONDS)
	tripped.emit()
	if arc_at != Vector3.INF:
		_draw_the_cow(arc_at)


## The loudest arc is investigated by whoever hunts here (docs/story/NEW_MECHANICS.md M15.2).
func _draw_the_cow(at: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var monster: Zorka = node as Zorka
		if monster != null and not monster.is_farmer():
			monster.investigate(at)


func get_state() -> Dictionary:
	return {"solved": solved}


## Host: a reload puts the line back as it was; a half-done sync is forgotten.
func set_state(saved: Dictionary) -> void:
	var was_solved: Variant = saved.get("solved", false)
	solved = was_solved is bool and was_solved
	window_open = false
	elapsed = 0.0
	reset_left = 0.0
