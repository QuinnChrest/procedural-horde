class_name Seeds
extends RefCounted
## The numbers that name maps. Any map can be played again by entering its seed,
## as long as the generator has not changed since: see MapGenerator.VERSION.

## Small enough to read out to a friend.
const MASK := 0xffffffff
const MAX_LENGTH := 24


static func random() -> int:
	return randi() & MASK


## Seed numbers are used as they are, and any other text is turned into one, so
## friends can agree on a word. Nothing at all means a random map.
static func parse(text: String) -> int:
	text = text.strip_edges().to_lower()
	if text == "":
		return random()
	var is_number := text.length() <= 10
	for letter in text:
		is_number = is_number and letter >= "0" and letter <= "9"
	if is_number and text.to_int() <= MASK:
		return text.to_int()
	return from_text(text)


## Written out here because the engine's own hash() may change between releases.
static func from_text(text: String) -> int:
	return _fnv1a(text) & MASK


static func _fnv1a(text: String) -> int:
	var value := -3750763034362895579
	for byte in text.to_utf8_buffer():
		value = (value ^ byte) * 1099511628211
	return value
