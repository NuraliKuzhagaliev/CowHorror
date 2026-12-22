class_name N4Bot
extends RefCounted
## Plays chapter 4 through the real level the way a team would, with teleports where the walk is long: to the SIGNAL ending
## (the radio, the power cut, the transmission, three throws inside 2.0 s, the military call, a convincing upload) and
## to the STATIC ending (the whole team dead under permanent death). Used by `test_n4_playthrough.gd`; the later story bot may chain it.


## To SIGNAL: returns when the chapter has ended.
static func play_to_signal(h: N4Harness) -> void:
	await h.play_to(N4Story.Phase.MILITARY)
	await h.seconds(N4Rules.CCTV_WHIRR + 5.0)
	var refusal: String = await h.upload([[Filmable.Category.ZORKA, 80]] as Array[Array])
	assert(refusal == "", refusal)
	await h.finish_upload()
	await h.until(func() -> bool: return h.chapters.ending != &"", 15.0)


## To STATIC: the cow gets everybody after the lights are gone. Needs `DeathDirector.permanent`.
static func play_to_static(h: N4Harness) -> void:
	await h.play_to(N4Story.Phase.PANELS)
	for player: Player in h.players:
		h.deaths.kill(player.get_multiplayer_authority())
	await h.until(func() -> bool: return h.chapters.ending != &"", 15.0)
