class_name ScareLabPlace
extends RefCounted
## Where and how the bench starts one scare. A new scare: a class with a `run`, and its id in ALL.

const ALL: Dictionary[String, String] = {
	"s1": "res://tools/scare_lab/lab_s1.gd",
	"s1_after": "res://tools/scare_lab/lab_s1_after.gd",
	"monitor": "res://tools/scare_lab/lab_monitor.gd",
	"hang": "res://tools/scare_lab/lab_hang.gd",
	"stop": "res://tools/scare_lab/lab_stop.gd",
	"photo": "res://tools/scare_lab/lab_photo.gd",
	"cards": "res://tools/scare_lab/lab_cards.gd",
	"corn": "res://tools/scare_lab/lab_corn.gd",
	"bell": "res://tools/scare_lab/lab_bell.gd",
	"shop": "res://tools/scare_lab/lab_shop.gd",
	"fridge": "res://tools/scare_lab/lab_fridge.gd",
	"knock": "res://tools/scare_lab/lab_knock.gd",
	"sms": "res://tools/scare_lab/lab_sms.gd",
	"tape": "res://tools/scare_lab/lab_tape.gd",
	"carcass": "res://tools/scare_lab/lab_ambush.gd",
	"letter": "res://tools/scare_lab/lab_ambush.gd",
	"fitting": "res://tools/scare_lab/lab_ambush.gd",
	"bed": "res://tools/scare_lab/lab_ambush.gd",
	"runs": "res://tools/scare_lab/lab_ambush.gd",
	"guess": "res://tools/scare_lab/lab_ride.gd",
	"beside": "res://tools/scare_lab/lab_ride.gd",
}

var lab: Node


static func names() -> Array:
	return ALL.keys()


static func of(id: String, bench: Node) -> ScareLabPlace:
	if not ALL.has(id):
		return null
	var made: ScareLabPlace = (load(ALL[id]) as GDScript).new() as ScareLabPlace
	made.lab = bench
	return made


func run() -> void:
	pass
