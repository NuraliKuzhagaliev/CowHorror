class_name ChapterOneTalks
extends RefCounted
## Who says what in chapter 1, word for word the owner's script of 2026-12-25 (docs/story/SCRIPT_CH1_2026-12-25.md; the
## words are in localization/ch1_script.csv). How to read a beat: see `Conversation`.

# Scene 1: under the bridge.
const DARK: Array = [["TIM", "S1_RECORDING"], ["ARM", "S1_YES"]]
## One part for each player who is there: the friend's camera turns to them (`MEET_ORDER`).
const MEET_ALONE: Array = [["ARM", "S1_MEET"], ["*", "S1_EMPTY"]]
const MEET_CREW: Array = [["ARM", "S1_CREW"]]
const MEET_ORDER: Array[String] = ["TIM", "DAN", "KIR", "ALI"]
const MEET: Dictionary[String, Array] = {
	"TIM": [["ARM", "S1_TIM"], ["TIM", "S1_EMPTY"]],
	"DAN": [["ARM", "S1_DAN"], ["DAN", "S1_LENS"]],
	"KIR": [["ARM", "S1_KIR"], ["KIR", "S1_PUMP"]],
	"ALI": [["ARM", "S1_ALI"], ["ALI", "S1_LOST"]],
}
## Nobody has waved into his lens.
const WAVE_AT_ME: Array = [["ARM", "C1_WAVE_ME"]]
## In three short pieces, while everybody is on the move already.
const PLAN: Array = [["ARM", "S1_PLAN_1"], ["ARM", "S1_PLAN_2", 0.4], ["ARM", "S1_PLAN_3", 0.4]]
## By the bikes: half of his bar, and what two rings mean.
const HALF_A_BAR: Array = [["ARM", "S1_HALF"]]
const TWO_RINGS: Array = [["ARM", "S1_BELL"]]
const THEY_RANG: Array = [["ARM", "S1_RANG"]]
const HOP_ON: Array = [["ARM", "S1_HOP"]]
# Arman's mug (MugGame): the rule, his trick, giving in, the night, the old road.
const MUG_RULE: Array = [["ARM", "MUG_RULE"]]
const MUG_GIVE: Array = [["ARM", "MUG_GIVE"]]
const MUG_TRICK: Array = [["ARM", "MUG_TRICK"]]
const MUG_GOTCHA: Array = [["ARM", "MUG_GOTCHA"]]
const MUG_GIVES_IN: Array = [["ARM", "MUG_GIVES_IN"]]
const MUG_CARRY: Array = [["ARM", "MUG_CARRY"]]
const MUG_QUIET: Array = [["ARM", "MUG_QUIET"]]
const MUG_HEARD: Array = [["ARM", "MUG_HEARD"]]
const MUG_HERE: Array = [["ARM", "MUG_HERE"]]
const MUG_ALWAYS: Array = [["ARM", "MUG_ALWAYS"]]
# Scene 2: the ride along the river.
## With the tag they talk of the sky when he takes a breath, and ask what `CUT_OFF` answers when it is over; RIDE_1 is said at
## night. Not said then: S2_SURVIVE and S2_HOW_FAR, which answer a line that is long over by that time.
## The eclipse of 29 March 2006 (total in Astana): what they remember in the sun comes back in the silence after the locusts (LIKE_IN_MARCH).
const BREATHER: Array = [
	["2:ALI>TIM", "S2_SKY"], ["1:*", "S2_SKY"], ["1:ARM", "S2_WORTH"], ["ARM", "MARCH_SUN"], ["2:TIM>KIR", "MARCH_BIRDS"], ["1:*", "MARCH_BIRDS"], ["DAN?", "S2_MIDNIGHT"], ["DAN&KIR?", "S2_EAT"],
]
const AFTER_THE_TAG: Array = [["DAN>TIM", "S2_FAR_ASK"]]
const RIDE_1: Array = [
	["TIM", "S2_WHERE"], ["ARM", "S2_COUSIN"], ["DAN?", "S2_GAME"], ["KIR?", "S2_EYES"], ["2:~KIR/TIM", "S2_EYES_ALONE"],
	["1:*", "S2_EYES_ALONE"], ["ARM", "S2_TIED"],
]
const RIDE_2: Array = [
	["2:ALI>TIM", "S2_SKY"], ["DAN?", "S2_MIDNIGHT"], ["DAN&KIR?", "S2_EAT"], ["2:DAN&TIM?", "S2_SURVIVE"], ["2:~DAN/TIM", "S2_FAR_ASK"],
	["1:*", "S2_SKY"], ["1:ARM", "S2_WORTH"], ["1:*", "S2_HOW_FAR"],
]
## Cut off in the middle of its last word.
const CUT_OFF: Array = [["ARM", "S2_CUT"]]
## Past the two on the bench; the lamps that come on before whoever is ahead of him; somebody lies in the grass.
const BENCH_HUSH: Array = [["ARM", "C1_BENCH_HUSH"]]
const TRAITORS: Array = [["ARM", "C1_TRAITORS"]]
const IN_THE_GRASS: Array = [["ARM", "C1_IN_THE_GRASS"]]
# Scene 3: the suburb and the station.
const BRIDGE_SEEN: Array = [["TIM", "S3_BRIDGE"], ["ARM", "S3_CARRY"]]
const TO_THE_STATION: Array = [["2:KIR>ARM", "S3_TIRE"], ["1:ARM", "S3_TIRE"]]
const MONEY: Array = [["2:ALI>TIM", "S3_MONEY"], ["1:*", "S3_MONEY"], ["DAN?", "S3_RELAX"], ["1:ARM", "S3_RELAX_ARM"]]
const DOG: Array = [["ALI>TIM", "S3_DOG"]]
const NO_TAPE: Array = [["KIR>ARM", "S3_NOT_WITHOUT_TAPE"]]
# Scene 4: the shop.
const NOBODY: Array = [["2:DAN>ARM", "S4_NOBODY"], ["1:ARM", "S4_NOBODY"], ["TIM", "S4_NOTE"]]
const SMART: Array = [["KIR>TIM", "S4_SMART"]]
const HEY: Array = [["CSH", "S4_HEY"]]
const SORRY: Array = [["ARM", "S4_SORRY"], ["CSH", "S4_COUNTER", 0.6]]
const PAID: Array = [["ARM", "S4_ROAD", 0.6], ["CSH", "S4_HOME", 2.0]]
# Scene 5: the cashier again, the toilet, the dog.
const ASK: Array[Array] = [
	[["*", "S5_ASK_VILLAGE"], ["CSH", "S5_NOTHING_LEFT"]], [["*", "S5_ASK_FLYER"], ["CSH", "S5_OLD_PAPER"]], [["CSH", "S5_GET_OUT"]],
]
const TO_THE_TOILET: Array = [["ARM", "S5_PISS"]]
## Somebody has gone in with him and stays; then both of them have seen it.
const STAY_THEN: Array = [["ARM", "WC_STAY"]]
const BOTH_SAW_IT: Array = [["ARM", "WC_SAW_ASK"], ["*", "WC_SAW"], ["ARM", "WC_SAW_GO", 0.8]]
const COME_BACK: Array = [["ARM", "S5_COME_BACK"]]
const GO_LOOK: Array = [["ARM", "S5_THING"]]
const EMPTY: Array = [["*", "S5_EMPTY"], ["ARM", "S5_SERIOUS"], ["TIM>ALI", "S5_IMAGINED"], ["ARM", "S5_WHATEVER", 1.0]]
const WHATEVER: Array = [["ARM", "S5_WHATEVER"]]
const DOG_FOOD: Array = [["ALI?", "S5_DOG_FOOD"], ["1:ARM", "S5_DOG_FOOD_ARM"]]
# Scene 6: the bridge.
const DROP: Array = [["KIR>TIM", "S6_DROP"]]
const FALLS: Array = [["ARM", "S6_MOVE"], ["DAN?", "S6_GO"]]
## He hangs over the edge (BridgeHand); then he is out, by somebody's hand or by himself.
const YOUR_HAND: Array = [["ARM", "BH_YOUR_HAND"]]
const OWES_A_LIFE: Array = [["ARM", "BH_OWES_A_LIFE"]]
const NO_HURRY: Array = [["ARM", "BH_NO_HURRY"]]
const NO_WAY_BACK: Array = [["TIM", "S6_OKAY"], ["ALI>TIM", "S6_GONE"], ["ARM", "S6_FILM"]]
const FILMED: Array = [["ARM", "S6_GOT_IT"]]
## The far light (LightTalk): it has blinked back, and later it has counted them.
const IT_ANSWERED: Array = [["*", "FL_ANSWERED"]]
const ONE_FOR_EACH: Array = [["*", "FL_ONE_EACH"], ["ARM", "FL_HM", 0.6]]
# Scene 7: the fork.
const SIGN: Array = [["ARM", "S7_SIGN"], ["KIR>TIM", "S7_FORWARD"]]
# Scene 8: the embankment, the thorns, the repair.
const MOO: Array = [["TIM", "S8_COW"], ["ARM", "S8_HERD"]]
## He tells one of them what he has told nobody (TuesdayTalk): what he begins with, by who they are, and how far he gets, by which
## evening it is. The crickets drown the rest (SpeechVoice.Mood.DROWNED).
const YOU_ALWAYS_ANSWER: Array = [["ARM", "TUE_ANSWERS"]]
const YOU_ARE_QUIET: Array = [["ARM", "TUE_QUIET"]]
const ON_TUESDAY: Array[String] = ["TUE_1", "TUE_2", "TUE_3"]
## The locusts: before, in the middle of it (nobody waits until the other has been heard), and when the last board has fallen.
const LOCUSTS_COME: Array = [["2:DAN>TIM", "SW_LOUD"], ["1:ARM", "SW_LOUD"]]
const LOCUSTS_BURST: Array = [["2:KIR>ALI", "SW_STOP"], ["1:ARM", "SW_STOP"]]
const LOCUSTS_FILMED: Array = [["ARM", "SW_FILMING"]]
const LOCUSTS_GONE: Array = [
	["2:TIM>KIR", "SW_LOCUSTS"], ["1:*", "SW_LOCUSTS"], ["DAN?", "SW_MOUTH"], ["2:ALI>TIM", "SW_NOT_AT_US"], ["1:ARM", "SW_NOT_AT_US_ARM"],
	["ARM", "SW_COME_ON", 0.9],
]
## Nothing at all is heard afterwards. (Not said any more: S8_FOG and S8_NOT_FAR, which explained it away.)
const QUIET: Array = [
	["ALI>TIM", "S8_QUIET"], ["2:DAN>TIM", "SW_SLEEP"], ["1:ARM", "SW_SLEEP"], ["2:KIR>ALI", "SW_WOKE"], ["1:*", "SW_WOKE"],
]
## The last word of it, when they have spoken of that day this evening (MarchMemory).
const LIKE_IN_MARCH: Array = [["ARM", "MARCH_AGAIN", 1.2]]
# The bus stop, the dark, and the lamps that go out (RoadEvents).
const KILL_LIGHTS: Array = [["ARM", "C1_KILL"]]
const CHICKEN: Array = [["ARM", "C1_CHICKEN"]]
const IN_THE_DARK: Array = [["ARM", "C1_DARK"]]
const LAMPS_DIE: Array = [["KIR>TIM", "C1_LAMPS"]]
const LIGHTS_ON: Array = [["ARM", "C1_LIGHTS_ON"]]
const WIRING: Array = [["ALI>TIM", "C1_ONE_BY_ONE"], ["ARM", "C1_WIRING"]]
const IN_FRONT: Array = [["2:KIR>TIM", "C1_IN_FRONT"], ["1:ARM", "C1_IN_FRONT"]]
const THORNS: Array = [
	["KIR>TIM", "S8_THORNS"], ["DAN?", "S8_TAPE"], ["ARM", "S8_TREE"], ["KIR>TIM", "S8_PUMP"],
]
## At the edge of the fog he turns round (ArmanGoodbye).
const LAST_SHOT: Array = [["ARM", "C1_LAST_SHOT"]]
const WAVED_BACK: Array = [["ARM", "C1_THERE"]]
const TOUGH_CROWD: Array = [["ARM", "C1_TOUGH"]]
## They have called him, and he hums no more.
const MISSED: Array = [["KIR>TIM", "C1_MISSED"]]
const GIVE_ME: Array = [["ARM", "S8_GIVE_ME"]]
const READY: Array = [["TIM", "S8_READY"]]
# Scene 9: behind the tree.
const SCREAM: Array = [["TIM", "S9_WHAT"]]
const REMAINS: Array = [["ALI>TIM", "S9_THINGS"]]
const CAMERA: Array = [["*", "S9_CAMERA"]]
const WHISTLE: Array = [["DAN>TIM", "S9_WHISTLE"], ["KIR>DAN>TIM", "S9_PHONES"]]
## On the way back to the bikes one of those who waved remembers it.
const HE_ASKED: Array = [["*", "C1_ASKED"]]
const BUSHES: Array = [["*", "S9_NO_WAY"]]
const NO_SIGNAL: Array = [["*", "S9_NO_SIGNAL"], ["KIR>TIM>*", "S9_THE_LIGHT"]]
# Scenes 10 and 11: the cow, the chase, the farm.
const LAMP_IS_BACK: Array = [["KIR>DAN>TIM", "C1_LAMP_BACK"]]
const A_COW: Array = [["DAN>TIM", "S10_JUST_COW"]]
const TO_THE_BIKES: Array = [["TIM", "S10_BIKES"]]
const BEHIND: Array = [["ALI?", "S10_BEHIND"], ["1:*", "S10_BEHIND"]]
const JUMPED: Array = [["KIR>TIM", "S10_JUMPED"]]
const TURN_RIGHT: Array = [["ALI>TIM", "S11_RIGHT"]]
const GET_UP: Array = [["TIM", "S11_UP"]]
# Through the field (localization/field.csv): what somebody says there, by the line the hunt asks for.
const FIELD: Dictionary[FieldHunt.Line, Array] = {
	FieldHunt.Line.SLOW: [["KIR>TIM", "FIELD_SLOW"]], FieldHunt.Line.HEARD: [["*", "FIELD_HEARD"]],
	FieldHunt.Line.LIGHTS: [["ALI>TIM", "FIELD_LIGHTS"]], FieldHunt.Line.WHISTLE: [["TIM>KIR", "FIELD_WHISTLE"]],
	FieldHunt.Line.RELIEF: [["DAN>TIM", "FIELD_RELIEF"]], FieldHunt.Line.GO: [["TIM", "FIELD_GO"]],
	FieldHunt.Line.WAIT: [["*", "FIELD_WAIT"]], FieldHunt.Line.RIDE_ON: [["ALI>TIM", "FIELD_RIDE_ON"]],
}

## Text keys (without the variant for one or for many) that are said in panic, and those that are whispered.
const PANIC: Array[String] = [
	"S4_HEY", "S4_SORRY", "S5_THING", "WC_SAW_ASK", "S6_MOVE", "S6_GO", "BH_YOUR_HAND", "S9_WHAT", "S9_THINGS", "S9_WHISTLE", "S9_NO_SIGNAL", "S10_BIKES", "S10_BEHIND",
	"S10_JUMPED", "S11_RIGHT", "FIELD_GO", "C1_LIGHTS_ON", "C1_IN_FRONT", "KNOCK_1", "KNOCK_SCREAM",
]
const WHISPER: Array[String] = [
	"C1_BENCH_HUSH", "S4_HOME", "S5_NOTHING_LEFT", "S10_JUST_COW", "FIELD_SLOW", "FIELD_HEARD", "FIELD_LIGHTS", "FIELD_WHISTLE", "FIELD_RELIEF",
	"FIELD_WAIT", "FIELD_RIDE_ON",
	"C1_MISSED", "C1_DARK", "C1_LAMPS", "C1_ONE_BY_ONE", "C1_ASKED", "C1_LAMP_BACK",
	"KNOCK_7", "KNOCK_8", "KNOCK_9", "KNOCK_WARNED",
]


## The light has blinked: `tag` says it in the place of "*" (whoever blinked, or anybody).
static func about_the_light(beats: Array, tag: String) -> Array:
	return beats.map(func(beat: Array) -> Array: return [tag if beat[0] == "*" else beat[0]] + beat.slice(1))


## When he is out: somebody asks, he answers, and they see what is left.
static func after_the_bridge(was_helped: bool) -> Array:
	return NO_WAY_BACK.slice(0, 1) + (OWES_A_LIFE if was_helped else NO_HURRY) + NO_WAY_BACK.slice(1)


## The silence after the locusts.
static func in_the_quiet(spoke_of_march: bool) -> Array:
	return QUIET + (LIKE_IN_MARCH if spoke_of_march else [])


static func is_one_of(text_key: String, bases: Array[String]) -> bool:
	return bases.any(func(base: String) -> bool:
		return text_key == base or text_key.begins_with(base + "_S") or text_key.begins_with(base + "_G"))
