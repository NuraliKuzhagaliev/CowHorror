extends GutTest
## The profile of escapes and the achievements they earn.

const PATH: String = "user://test_profile.cfg"


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func test_a_new_profile_has_won_nothing() -> void:
	var profile: Profile = Profile.new(PATH)
	assert_false(profile.has_won("barn_east"))
	assert_eq(profile.best_seconds("barn_east"), -1)
	assert_eq(profile.levels_won(), 0)


func test_an_escape_is_kept_and_a_better_time_replaces_it() -> void:
	var profile: Profile = Profile.new(PATH)
	assert_true(profile.record_win("barn_east", 600), "the first escape")
	assert_false(profile.record_win("barn_east", 900), "not the first any more")
	assert_eq(profile.best_seconds("barn_east"), 600, "a slower run does not replace it")
	profile.record_win("barn_east", 400)
	assert_eq(Profile.new(PATH).best_seconds("barn_east"), 400, "and it survives a restart")
	assert_eq(Profile.new(PATH).levels_won(), 1)


func test_achievements_follow_the_escape() -> void:
	assert_eq(Achievements.for_escape("barn_east", true), [Achievements.FIRST_ESCAPE, Achievements.ESCAPED_BARN])
	assert_eq(Achievements.for_escape("barn_east", false), [Achievements.ESCAPED_BARN])
	assert_eq(Achievements.for_escape("sandbox", false), [])


func test_without_steam_nothing_unlocks() -> void:
	assert_false(Achievements.unlock(null, Achievements.FIRST_ESCAPE))
	var offline: SteamService = SteamService.new()
	assert_false(Achievements.unlock(offline, Achievements.FIRST_ESCAPE))
	offline.free()
