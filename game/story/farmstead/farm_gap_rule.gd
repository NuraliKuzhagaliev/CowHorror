class_name FarmGapRule
extends Node
## Chapter 2, the arrival at the crawl gap under the fence (owner, 2026-12-22). The team comes out of the corn on bikes at
## the gap, leaves the bikes and crawls under the fence. The cow does not chase them here, but whoever is still outside
## the fence exactly LIMIT seconds after they came: the cow comes out of the corn and kills them (`FarmHunters.hunt_down`,
## one after another). The level says what is outside (`is_outside_fence(point)`, built with the farm's two entrances);
## a level without it has no outside and the rule never fires. Host only.

const LIMIT: float = 60.0

var level: Node3D
var hunters: FarmHunters
## Seconds since the first of the team came to the gap.
var clock: float = 0.0
## The limit is over: whoever was outside then is hers.
var fired: bool = false
## The level began with nobody outside (a later checkpoint, the team by the truck): the rule is off for good.
var is_off: bool = false
## For tests: who was outside when the limit was over.
var victims: Array[Player] = []
## Whether a point is outside the fence: the level's `is_outside_fence`, when it has one.
var outside: Callable = Callable()
## Whether a point is at the gap already (the level's `is_near_gap`); without it the clock runs at once.
var is_near: Callable = Callable()
var _on_the_way: float = 0.0


static func create(the_level: Node3D) -> FarmGapRule:
	var rule: FarmGapRule = FarmGapRule.new()
	rule.name = "GapRule"
	rule.level = the_level
	rule.hunters = the_level.get(&"hunters") as FarmHunters
	if the_level.has_method(&"is_outside_fence"):
		rule.outside = Callable(the_level, &"is_outside_fence")
	if the_level.has_method(&"is_near_gap"):
		rule.is_near = Callable(the_level, &"is_near_gap")
	the_level.add_child(rule)
	return rule


func _ready() -> void:
	set_physics_process(multiplayer.is_server())
	# A checkpoint loaded in place starts the arrival again (or, inside by the truck, switches the rule off).
	add_to_group(&"stateful")


func get_state() -> Dictionary:
	return {}


## Host: the level is put back to a checkpoint: the minute starts again from the next tick.
func set_state(_state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	clock = 0.0
	_on_the_way = 0.0
	fired = false
	is_off = false
	victims.clear()
	if hunters != null:
		hunters.call_off()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	tick(delta, Graybox.players(get_tree()))


## Host: one step. The clock runs from the moment the first of the team is at the gap (or has not come there for as long
## as the limit itself), and only when somebody was outside the fence at the start (a later checkpoint starts inside).
func tick(delta: float, team: Array[Player]) -> void:
	if is_off or team.is_empty() or hunters == null or not outside.is_valid():
		return
	if not fired and clock <= 0.0 and not team.any(func(player: Player) -> bool: return not player.is_dead and is_outside(player)):
		is_off = true
		set_physics_process(false)
		return
	if not fired:
		if clock <= 0.0 and is_near.is_valid() and _on_the_way < LIMIT \
				and not team.any(func(player: Player) -> bool: return not player.is_dead and bool(is_near.call(player.global_position))):
			_on_the_way += delta
			return
		clock += delta
		if clock < LIMIT:
			return
		fired = true
		victims = team.filter(func(player: Player) -> bool: return not player.is_dead and is_outside(player))
	# Whoever made it through after all (while she was busy with another) is let be.
	victims = victims.filter(func(player: Player) -> bool: return is_instance_valid(player) and not player.is_dead and is_outside(player))
	if hunters.is_hunting() and hunters.prey() != null and not victims.has(hunters.prey()):
		# The one she ran after got through after all.
		hunters.call_off()
	if victims.is_empty():
		set_physics_process(false)
		return
	if not hunters.is_hunting():
		hunters.hunt_down(victims[0], team)


func is_outside(player: Player) -> bool:
	return bool(outside.call(player.global_position))

