class_name RoomReverb
extends Node
## A big wooden barn rings: while this node is in the tree, the effects bus has a reverb on it.

const ROOM_SIZE: float = 0.7
const DAMPING: float = 0.6
const WET: float = 0.22

var _effect: AudioEffectReverb


func _enter_tree() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	if bus < 0:
		return
	_effect = AudioEffectReverb.new()
	_effect.room_size = ROOM_SIZE
	_effect.damping = DAMPING
	_effect.wet = WET
	_effect.dry = 1.0
	AudioServer.add_bus_effect(bus, _effect)


func _exit_tree() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	if bus < 0 or _effect == null:
		return
	for index: int in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, index) == _effect:
			AudioServer.remove_bus_effect(bus, index)
			break
	_effect = null
