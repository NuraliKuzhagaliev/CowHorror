extends "res://tools/qa/qa_bot.gd"
## The QA bot with the scenarios of the shop and the stress (tools/shop/shop_scenarios.gd), not shipped:
##   godot --path . res://tools/shop/shop_bot.tscn -- out=<folder> run=<scenario> [host|join port=<n>]


func _run() -> void:
	var script: GDScript = load("res://tools/shop/shop_scenarios.gd") as GDScript
	var scenarios: RefCounted = script.new() as RefCounted
	scenarios.set(&"bot", self)
	if not scenarios.has_method(scenario):
		log_("no scenario " + scenario)
		return
	await scenarios.call(scenario)
