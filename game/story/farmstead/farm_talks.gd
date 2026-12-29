class_name FarmTalks
extends RefCounted
## Who says what on the farm (chapter 2): the empty yard, the man with the sack, what is left of it, Arman, the tag, the board,
## the lamps, the end. The words are in localization/farm_life.csv. How to read a beat: see `Conversation`.

# The empty yard.
const YARD: Array = [["KIR>TIM", "FST_LAMPS"], ["DAN?", "FST_HELLO", 0.5]]
# The man with the sack crosses it.
const DOWN: Array = [["2:ALI>TIM", "FST_DOWN"]]
const CLINK: Array = [["DAN>KIR", "FST_CLINK"]]
# The empty sackcloth and the mugs. Whoever has not seen Arman yet takes the wet mug for a good sign.
const SACK: Array = [["*", "FST_SACK_1"], ["DAN>*", "FST_SACK_2", 0.3], ["KIR>TIM", "FST_SACK_3"], ["ALI>TIM", "FST_SACK_4", 1.2]]
const SACK_HOPE: Array = [["TIM>*", "FST_SACK_HOPE", 0.8]]
const SACK_LATE: Array = [["TIM>*", "FST_SACK_5", 0.8]]
# Arman.
const ARMAN_SEEN: Array = [["*", "FST_ARMAN_SEE", 0.6], ["2:DAN>ALI>TIM", "FST_ARMAN_NO", 1.2], ["KIR>TIM", "FST_ARMAN_WOUNDS", 1.6]]
const ARMAN_CARRIED: Array = [["TIM>*", "FST_ARMAN_CARRIED", 1.4]]

# The tag on the wrist, by the one who wakes; the board in the barn, by whoever reads it, then on a second look.
const TAG_FIRST: Array = [["*", "FST_TAG_1", 2.9]]
const TAG_RED: Array = [["*", "FST_TAG_2", 2.9]]
const BOARD: Array = [["*", "FST_BOARD_1"], ["KIR>DAN>TIM", "FST_BOARD_2", 0.4], ["ALI>TIM", "FST_BOARD_3", 0.7]]
const BOARD_AGAIN: Array = [["TIM>*", "FST_BOARD_0417"]]
const BOARD_TAGGED: Array = [["*", "FST_BOARD_US"]]

# The lamps go out: by the fence, and in the yard (`FarmDusk`, steps 1 and 3).
const LAMPS: Dictionary[int, Array] = {1: [["ALI>TIM", "FST_LAMP_1", 1.4]], 3: [["DAN>TIM", "FST_LAMP_3", 1.2]]}
# The key: seen once in the basement (`KeyShown`), and when he has left it in his den.
const KEY_BELT: Array = [["*", "FST_KEY_BELT"]]
const DEN: Array = [["KIR>TIM", "FST_DEN"]]
# The end: from the stalled truck, and with the light behind them.
const COUNTS: Array = [["ALI>TIM", "FST_COUNTS"]]
const LANTERN: Array = [["KIR>DAN>TIM", "FST_LANTERN"]]
const NOT_HIM: Array = [["TIM>*", "FST_NOT_HIM"]]

const WHISPER: Array[String] = [
	"FST_DOWN", "FST_CLINK", "FST_SACK_1", "FST_SACK_5", "FST_ARMAN_SEE", "FST_ARMAN_NO", "FST_ARMAN_WOUNDS", "FST_ARMAN_CARRIED", "FST_TAG_1", "FST_TAG_2", "FST_KEY_BELT", "FST_BOARD_US",
	"FST_COUNTS", "FST_NOT_HIM",
]
const PANIC: Array[String] = ["FST_SACK_HOPE"]


## How the lines of the farm are said (SpeechVoice): called when the level is built, on every peer.
static func set_moods() -> void:
	for mood: SpeechVoice.Mood in [SpeechVoice.Mood.WHISPER, SpeechVoice.Mood.PANIC]:
		for base: String in WHISPER if mood == SpeechVoice.Mood.WHISPER else PANIC:
			for variant: String in ["", "_S", "_G"]:
				SpeechVoice.moods[base + variant] = mood
				for suffix: String in DialogueDirector.SUFFIXES:
					SpeechVoice.moods[base + variant + suffix] = mood
