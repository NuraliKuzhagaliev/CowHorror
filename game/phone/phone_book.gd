class_name PhoneBook
extends RefCounted
## What is in the phones before the game begins: whose case is whose, the numbers people know, who answers, the messages
## of the last days, the stations of the radio. The words are keys (localization/phone.csv). The idea and the numbers are
## the artist's (items pack v22).

enum Reply { WRONG, ANSWER, BUSY, NO_ANSWER }

const ARMAN: String = "261806"
const MOM: String = "261133"
const TAXI: String = "255255"
const OPERATOR: String = "111"
## The number of each hero, by PlayerRegistry.CHARACTERS.
const HERO_NUMBERS: Array[String] = ["262740", "264471", "267305", "269912"]
## The case of each hero: silver with a crack, clear pink, worn black, clear aqua.
const CASES: Array[StringName] = [&"m1", &"f1", &"m2", &"f2"]
const SNAKE_BEST: Array[int] = [44, 31, 66, 18]
const DATE: String = "18.08.2006"
const NEXT_DATE: String = "19.08.2006"

const PEOPLE: Dictionary[String, String] = {ARMAN: "N1_SPK_ARMAN", MOM: "PHONE_MOM", TAXI: "PHONE_TAXI"}
## Who else has a name when they are called.
const SERVICES: Dictionary[String, String] = {"112": "PHONE_EMERGENCY", OPERATOR: "PHONE_OPERATOR", "100": "PHONE_TIME"}
## number -> [what happens, seconds until it does, the lines said]. A number that is not here does not exist.
const CALLS: Dictionary[String, Array] = {
	"112": [Reply.ANSWER, 2.5, ["PHONE_SAY_112_1", "PHONE_SAY_112_2", "PHONE_SAY_112_2"]],
	OPERATOR: [Reply.ANSWER, 1.5, ["PHONE_SAY_111_1", "PHONE_SAY_111_2"]],
	"100": [Reply.ANSWER, 1.0, ["PHONE_SAY_100", "PHONE_SAY_100"]],
	MOM: [Reply.ANSWER, 5.0, ["PHONE_SAY_MOM_1", "PHONE_SAY_MOM_2"]],
	ARMAN: [Reply.NO_ANSWER, 0.0, []],
	TAXI: [Reply.BUSY, 0.0, []],
}
const FROM_HOME: String = "AF_"
const HOME_PARTS: Array[String] = ["START", "STATION", "FENCE", "A1", "A2"]
## Tenths of MHz -> the name of the station.
const STATIONS: Dictionary[int, String] = {889: "Retro 88.9", 976: "Steppe FM", 1024: "Radio 102.4", 1066: "? ? ?"}
const FROM_FM: int = 875
const TO_FM: int = 1080


static func number_of(character: int) -> String:
	return HERO_NUMBERS[character] if character >= 0 and character < HERO_NUMBERS.size() else ""


## The hero with this number, or -1.
static func hero_of(number: String) -> int:
	return HERO_NUMBERS.find(number)


## The name of a number that somebody knows (a translation key), or "".
static func name_key(number: String) -> String:
	var hero: int = hero_of(number)
	if hero >= 0:
		return PlayerRegistry.CHARACTERS[hero]
	return PEOPLE.get(number, SERVICES.get(number, ""))


## The numbers in the phone of a hero: everybody but themselves.
static func contacts_of(character: int) -> Array[String]:
	var numbers: Array[String] = [ARMAN, MOM]
	for hero: int in HERO_NUMBERS.size():
		if hero != character:
			numbers.append(HERO_NUMBERS[hero])
	numbers.append(TAXI)
	return numbers


## What happens when it is dialled: [Reply, seconds, lines].
static func reply_to(number: String) -> Array:
	if hero_of(number) >= 0:
		return [Reply.NO_ANSWER, 0.0, []]
	return CALLS.get(number, [Reply.WRONG, 0.0, []])


## The key of what a hero at home writes: "START", "STATION" or "FENCE" (AbsentFriends.Moment), then "A1" and "A2", their answers.
static func friend_sms(hero: int, part: String) -> String:
	return "%s%s_%s" % [FROM_HOME, Conversation.TAGS[hero], part] if hero >= 0 and hero < Conversation.TAGS.size() else ""


static func is_friend_sms(key: String) -> bool:
	for hero: int in HERO_NUMBERS.size():
		for part: String in HOME_PARTS:
			if key == friend_sms(hero, part):
				return true
	return false


## The messages that are in the phone of a hero when the game begins, the newest first.
static func inbox_of(character: int) -> Array[PhoneMessage]:
	var mine: Array[PhoneMessage] = [
		PhoneMessage.old(ARMAN, "PHONE_SMS_BRIDGE", DATE, "18:05", false),
		PhoneMessage.old(MOM, "PHONE_SMS_DINNER", DATE, "17:40"),
		PhoneMessage.old(OPERATOR, "PHONE_SMS_BALANCE", DATE, "09:00"),
		PhoneMessage.old(ARMAN, "PHONE_SMS_LIGHTS", "17.08.2006", "23:31"),
	]
	match character:
		0: mine.append(PhoneMessage.old(HERO_NUMBERS[2], "PHONE_SMS_BRAKES", "17.08.2006", "20:02"))
		1: mine.append(PhoneMessage.old(HERO_NUMBERS[3], "PHONE_SMS_IF_YOU_GO", "17.08.2006", "21:12"))
		2: mine.append(PhoneMessage.old(HERO_NUMBERS[0], "PHONE_SMS_SNAKE", "17.08.2006", "20:15"))
		3: mine.append(PhoneMessage.old(HERO_NUMBERS[1], "PHONE_SMS_BORING", "17.08.2006", "21:20"))
	return mine
