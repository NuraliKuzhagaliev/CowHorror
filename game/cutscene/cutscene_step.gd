class_name CutsceneStep
extends RefCounted
## One timed step of a cutscene: pure data. `at` is seconds from the start of the scene, `kind` says
## what the CutscenePlayer does and `args` carries the numbers. Every peer builds the same steps
## from the same scene id and arguments, so a step must never hold anything peer-specific.

const CAMERA: StringName = &"camera"
const SUBTITLE: StringName = &"subtitle"
const SOUND: StringName = &"sound"
const FADE: StringName = &"fade"
const TITLE: StringName = &"title"
const SPAWN: StringName = &"spawn"
const NPC: StringName = &"npc"
const WORLD: StringName = &"world"

var at: float = 0.0
var kind: StringName = &""
var args: Dictionary = {}
## A step that still runs when the scene is skipped (state changes; not camera, subtitles or sounds).
var keep_on_skip: bool = false


func _init(start: float = 0.0, step_kind: StringName = &"", step_args: Dictionary = {}, keep: bool = false) -> void:
	at = start
	kind = step_kind
	args = step_args
	keep_on_skip = keep


## When this step is over (its own length, if it has one).
func end_time() -> float:
	return at + maxf(float(args.get("seconds", 0.0)), 0.0)


## A text form of the step; two scenes with equal signatures play the same on every peer.
func signature() -> String:
	return "%.3f|%s|%s|%s" % [at, kind, var_to_str(args), keep_on_skip]
