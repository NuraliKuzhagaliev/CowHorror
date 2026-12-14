class_name ZorkaClips
extends RefCounted
## The rules of the five bodies of Zorka (assets/models/zorka/ASSETS.md): which model and which parts a stage uses,
## which animation clip an intent plays at which speed, how long a clip loops, and how big the collision is.
## Pure data and functions: `ZorkaForm` is the node that builds the model and plays this.

## S0 normal, S1 wounded, S2 skull, S3 spider, S4 biped.
enum Stage { S0, S1, S2, S3, S4 }
## Three models carry the five stages: S0 to S2 share one, S3 and S4 have their own.
enum Kind { QUADRUPED, SPIDER, BIPED }
## What the body does, whatever the stage: `ZorkaForm` and `Zorka` talk in these.
enum Intent { IDLE, STARE, MOVE, ALERT, SNIFF, SCREAM, ATTACK, LOSE_TARGET, GRAZE, BASH_DOOR, TRANSFORM }

const MODEL_DIR: String = "res://assets/models/zorka/models/"
const TEXTURE_DIR: String = "res://assets/models/zorka/textures/"
const MODEL_FILES: Dictionary[int, String] = {
	Kind.QUADRUPED: "char_zorka_quadruped.glb",
	Kind.SPIDER: "char_zorka_s3_spider.glb",
	Kind.BIPED: "char_zorka_s4_biped.glb",
}
## The atlas of the body and the eyes, by stage (S3 wears the one of S2). The small parts have one atlas for all.
const BODY_TEXTURE: Dictionary[int, String] = {
	Stage.S0: "tex_zorka_body_s0.png",
	Stage.S1: "tex_zorka_body_s1.png",
	Stage.S2: "tex_zorka_body_s2.png",
	Stage.S3: "tex_zorka_body_s2.png",
	Stage.S4: "tex_zorka_body_s4.png",
}
const PARTS_TEXTURE: String = "tex_zorka_parts.png"

## The chapter of the story and the body she has in it (the stage is also set directly by the story).
const CHAPTER_STAGE: Dictionary[int, int] = {1: Stage.S0, 2: Stage.S1, 3: Stage.S2, 4: Stage.S3}

## Meshes of the quadruped model that are in or out of each stage. A mesh not listed is always shown.
## `_s1` and `_s2` meshes are the wounds, the ribs, the skull; `zorka_hide_*` are the skin that the wounds replace.
const HIDE_SHOWN_IN: Dictionary[String, Array] = {
	"zorka_hide_left": [Stage.S0],
	"zorka_hide_right": [Stage.S0, Stage.S1],
	"zorka_hide_face": [Stage.S0, Stage.S1],
	"zorka_hide_glint": [Stage.S0, Stage.S1],
}
const SUFFIX_SHOWN_IN: Dictionary[String, Array] = {
	"_s1": [Stage.S1, Stage.S2],
	"_s2": [Stage.S2],
}

## Seconds a transformation S2 to S3 takes (the clip `transform`), and the pop-in of S4.
const TRANSFORM_SECONDS: float = 3.6
const BIPED_ARRIVE_SECONDS: float = 0.5
## Under this speed (m/s) the body stands.
const STILL_SPEED: float = 0.15
## How much a clip may be sped up or slowed down to match the real speed (no sliding feet, no slow motion).
const MIN_PACE: float = 0.5
const MAX_PACE: float = 2.6

## The clips: seconds (the loop length without the duplicate last key), whether it loops, and the ground speed in m/s
## that one pass of the cycle covers (0 = not a locomotion clip).
const CLIPS: Dictionary[String, Dictionary] = {
	"alert": {"seconds": 0.800, "loop": false, "speed": 0.0},
	"attack": {"seconds": 0.900, "loop": false, "speed": 0.0},
	"bash_door": {"seconds": 1.367, "loop": true, "speed": 0.0},
	"graze": {"seconds": 3.000, "loop": true, "speed": 0.0},
	"idle": {"seconds": 3.200, "loop": true, "speed": 0.0},
	"idle_stare": {"seconds": 4.000, "loop": true, "speed": 0.0},
	"lose_target": {"seconds": 2.000, "loop": false, "speed": 0.0},
	"run": {"seconds": 0.467, "loop": true, "speed": 6.0},
	"run_s2": {"seconds": 0.467, "loop": true, "speed": 6.0},
	"scream": {"seconds": 2.000, "loop": false, "speed": 0.0},
	"sniff": {"seconds": 2.167, "loop": false, "speed": 0.0},
	"trot": {"seconds": 0.600, "loop": true, "speed": 3.5},
	"trot_s2": {"seconds": 0.600, "loop": true, "speed": 3.5},
	"walk": {"seconds": 0.933, "loop": true, "speed": 1.2},
	"walk_s2": {"seconds": 1.000, "loop": true, "speed": 1.2},
	"attack_spider": {"seconds": 1.000, "loop": false, "speed": 0.0},
	"idle_spider": {"seconds": 2.000, "loop": true, "speed": 0.0},
	"run_spider": {"seconds": 0.400, "loop": true, "speed": 8.0},
	"run_spider_folded": {"seconds": 0.533, "loop": true, "speed": 5.0},
	"scream_spider": {"seconds": 2.100, "loop": false, "speed": 0.0},
	"transform": {"seconds": 3.600, "loop": false, "speed": 0.0},
	"turn_spider_l": {"seconds": 0.700, "loop": false, "speed": 0.0},
	"turn_spider_r": {"seconds": 0.700, "loop": false, "speed": 0.0},
}
## The biped has its own clips with the plain names; they are looked up with this prefix so they never mix with the cow's.
const BIPED_PREFIX: String = "biped:"
const BIPED_CLIPS: Dictionary[String, Dictionary] = {
	"attack": {"seconds": 1.133, "loop": false, "speed": 0.0},
	"idle": {"seconds": 3.000, "loop": true, "speed": 0.0},
	"run": {"seconds": 0.533, "loop": true, "speed": 5.0},
	"scream": {"seconds": 2.100, "loop": false, "speed": 0.0},
	"walk": {"seconds": 1.000, "loop": true, "speed": 1.2},
}

## Seconds from the start of a cycle at which a foot of the spider touches the ground (index = which pair).
const STRIDE_TIMES: Dictionary[String, Array] = {
	"run_spider": [0.0, 0.200],
	"run_spider_folded": [0.0, 0.267],
}

## The collision box (x wide, y tall, z long) of a body; she is as wide as the door she must not pass (1.0 m).
const BOX_SIZE: Dictionary[int, Vector3] = {
	Stage.S0: Vector3(1.1, 1.7, 2.8),
	Stage.S1: Vector3(1.1, 1.7, 2.8),
	Stage.S2: Vector3(1.1, 1.85, 2.95),
	Stage.S3: Vector3(2.45, 2.2, 3.15),
	Stage.S4: Vector3(1.3, 3.1, 1.3),
}
## The spider with her legs folded goes through a 1.4 by 1.9 m opening.
const FOLDED_BOX: Vector3 = Vector3(1.35, 1.9, 3.25)


static func kind_of(stage: int) -> Kind:
	match stage:
		Stage.S3:
			return Kind.SPIDER
		Stage.S4:
			return Kind.BIPED
	return Kind.QUADRUPED


static func is_valid_stage(stage: int) -> bool:
	return stage >= Stage.S0 and stage <= Stage.S4


## The stage of a chapter of the story (the first for a number without a row).
static func stage_for_chapter(chapter: int) -> int:
	if chapter <= 0:
		return Stage.S0
	return int(CHAPTER_STAGE.get(chapter, CHAPTER_STAGE[CHAPTER_STAGE.keys().max() as int]))


## Whether a mesh of the quadruped model shows in a stage.
static func part_shown(mesh_name: String, stage: int) -> bool:
	if HIDE_SHOWN_IN.has(mesh_name):
		return stage in (HIDE_SHOWN_IN[mesh_name] as Array)
	for suffix: String in SUFFIX_SHOWN_IN:
		if mesh_name.ends_with(suffix):
			return stage in (SUFFIX_SHOWN_IN[suffix] as Array)
	return true


static func box_size(stage: int, folded: bool = false) -> Vector3:
	if stage == Stage.S3 and folded:
		return FOLDED_BOX
	return BOX_SIZE[clampi(stage, Stage.S0, Stage.S4)]


## The clip name an intent plays in a stage at a speed (m/s). The biped's names carry `BIPED_PREFIX`.
static func clip_for(stage: int, intent: Intent, speed: float = 0.0, folded: bool = false) -> String:
	match kind_of(stage):
		Kind.SPIDER:
			return _spider_clip(intent, speed, folded)
		Kind.BIPED:
			return _biped_clip(intent, speed)
	return _cow_clip(stage, intent, speed)


static func _cow_clip(stage: int, intent: Intent, speed: float) -> String:
	var limp: String = "_s2" if stage == Stage.S2 else ""
	match intent:
		Intent.MOVE:
			if speed < STILL_SPEED:
				return "idle"
			if speed < 2.3:
				return "walk" + limp
			if speed < 4.7:
				return "trot" + limp
			return "run" + limp
		Intent.STARE:
			return "idle_stare"
		Intent.ALERT:
			return "alert"
		Intent.SNIFF:
			return "sniff"
		Intent.SCREAM:
			return "scream"
		Intent.ATTACK:
			return "attack"
		Intent.LOSE_TARGET:
			return "lose_target"
		Intent.GRAZE:
			return "graze"
		Intent.BASH_DOOR:
			return "bash_door"
	return "idle"


static func _spider_clip(intent: Intent, speed: float, folded: bool) -> String:
	match intent:
		Intent.MOVE:
			if speed < STILL_SPEED:
				return "idle_spider"
			return "run_spider_folded" if folded else "run_spider"
		Intent.SCREAM:
			return "scream_spider"
		Intent.ATTACK:
			return "attack_spider"
		Intent.TRANSFORM:
			return "transform"
	return "idle_spider"


static func _biped_clip(intent: Intent, speed: float) -> String:
	match intent:
		Intent.MOVE:
			if speed < STILL_SPEED:
				return BIPED_PREFIX + "idle"
			return BIPED_PREFIX + ("walk" if speed < 2.8 else "run")
		Intent.SCREAM:
			return BIPED_PREFIX + "scream"
		Intent.ATTACK:
			return BIPED_PREFIX + "attack"
	return BIPED_PREFIX + "idle"


## The data row of a clip name, empty for a name that is not in the tables.
static func clip_info(clip: String) -> Dictionary:
	if clip.begins_with(BIPED_PREFIX):
		return BIPED_CLIPS.get(clip.trim_prefix(BIPED_PREFIX), {})
	return CLIPS.get(clip, {})


## How fast to play a clip so the feet match a real speed (1.0 for a clip with no ground speed).
static func pace_for(clip: String, speed: float) -> float:
	var info: Dictionary = clip_info(clip)
	var nominal: float = float(info.get("speed", 0.0))
	if nominal <= 0.0 or speed < STILL_SPEED:
		return 1.0
	return clampf(speed / nominal, MIN_PACE, MAX_PACE)


## A one-shot clip is over when it stops by itself; a loop is never over.
static func is_loop(clip: String) -> bool:
	return bool(clip_info(clip).get("loop", false))


static func seconds_of(clip: String) -> float:
	return float(clip_info(clip).get("seconds", 0.0))
