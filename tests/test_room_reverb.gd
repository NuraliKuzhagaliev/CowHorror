extends GutTest
## The barn's reverb comes with the level and leaves with it.


func test_reverb_is_added_and_removed_with_the_node() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	var before: int = AudioServer.get_bus_effect_count(bus)
	var room: RoomReverb = RoomReverb.new()
	add_child(room)
	assert_eq(AudioServer.get_bus_effect_count(bus), before + 1)
	room.queue_free()
	await wait_process_frames(2)
	assert_eq(AudioServer.get_bus_effect_count(bus), before)
