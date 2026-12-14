class_name Filmable
extends Node3D
## Marks something worth filming (docs/story/NEW_MECHANICS.md M2.2). Put one on every monster, body and wreck the
## camera should be able to score; it only carries data, the scoring is `ClipScorer` (WP-B). Group `filmables`.

enum Category { ARMAN_TAPE, ZORKA, ZORKA_ATTACK, FARMER, REMAINS, WRECK }

const GROUP: StringName = &"filmables"
## Weight of each category in the team's evidence score, indexed by `Category`.
const WEIGHTS: Array[float] = [1.0, 2.0, 2.5, 1.5, 0.75, 0.5]

@export var category: Category = Category.ZORKA
## Height of the subject in metres (the Zorka is 2.2, the farmer 2.5).
@export var height: float = 1.8
## Inactive filmables are ignored (a body not yet found, a monster not in the world).
@export var active: bool = true

## Host clock (`Time.get_ticks_msec() / 1000.0`) until which the subject is "in action": scripts set it during an
## attack or a kill, and a clip that overlaps it scores x1.3. 0 = never.
var action_until: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)


## True while a script says something dramatic happens to this subject.
func in_action(now: float = Time.get_ticks_msec() / 1000.0) -> bool:
	return now < action_until


## Weight of a category in the evidence score (0 for an unknown one).
static func weight(category: int) -> float:
	return WEIGHTS[category] if category >= 0 and category < WEIGHTS.size() else 0.0


## The name of a category ("ZORKA"), the key used inside saved clips.
static func category_name(category: int) -> String:
	var keys: Array = Category.keys()
	return String(keys[category]) if category >= 0 and category < keys.size() else ""


## The category of a saved name, or -1.
static func category_from_name(category_name: String) -> int:
	return Category.keys().find(category_name)
