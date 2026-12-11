extends GutTest
## Character picks and the start rule.

var _registry: PlayerRegistry


func before_each() -> void:
	_registry = PlayerRegistry.new()
	_registry.add(1)


func test_each_newcomer_gets_a_free_character() -> void:
	_registry.add(7)
	assert_ne(_registry.entries[1]["character"], _registry.entries[7]["character"])


func test_a_taken_character_cannot_be_chosen() -> void:
	_registry.add(7)
	assert_false(_registry.choose(7, 0))
	assert_true(_registry.choose(7, 2))


func test_a_fifth_player_does_not_fit() -> void:
	for peer_id: int in [2, 3, 4]:
		assert_true(_registry.add(peer_id))
	assert_false(_registry.add(5))


func test_start_waits_for_everyone_but_the_host() -> void:
	assert_true(_registry.can_start())
	_registry.add(7)
	assert_false(_registry.can_start())
	_registry.set_ready(7, true)
	assert_true(_registry.can_start())


func test_leaving_frees_the_character() -> void:
	_registry.add(7)
	var character: int = _registry.entries[7]["character"]
	_registry.remove(7)
	assert_eq(_registry.owner_of(character), 0)
