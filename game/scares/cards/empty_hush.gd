class_name EmptyHush
extends ScareCard
## The night holds its breath for a few seconds, and nothing comes. Whoever has learned that silence means a scare learns here
## that it does not have to. Every level's deck has it; it may come again and again.

const ID: String = "empty_hush"
const SECONDS: Vector2 = Vector2(2.0, 4.0)

var _keeps: float = 0.0


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.FALSE
	longest = 6.0


## For somebody on their own, or for all when they stand together: it is the same night.
func begin(run: ScareRun) -> void:
	_keeps = run.rng.randf_range(SECONDS.x, SECONDS.y)
	run.kit.hush(ScareKit.HUSH_DOWN, _keeps)


func tick(run: ScareRun, _delta: float) -> bool:
	return run.clock >= _keeps


func end(run: ScareRun) -> void:
	run.kit.breathe()
