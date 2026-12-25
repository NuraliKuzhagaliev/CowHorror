class_name PhoneMessage
extends RefCounted
## One SMS, received or sent.

## The other one's number.
var number: String = ""
## The words, or their key for the messages that were there from the beginning.
var text: String = ""
var date: String = ""
var time: String = ""
var is_read: bool = true
## `text` is a key of the translation, not somebody's own words.
var is_key: bool = false


static func make(with: String, words: String, on: String, at: String, read: bool) -> PhoneMessage:
	var message: PhoneMessage = PhoneMessage.new()
	message.number = with
	message.text = words
	message.date = on
	message.time = at
	message.is_read = read
	return message


static func old(from: String, key: String, on: String, at: String, read: bool = true) -> PhoneMessage:
	var message: PhoneMessage = make(from, key, on, at, read)
	message.is_key = true
	return message


func words() -> String:
	return String(TranslationServer.translate(text)) if is_key else text
