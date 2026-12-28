class_name MapRng
extends RandomNumberGenerator
## The one source of randomness for maps. Array.shuffle and pick_random use the
## global generator, which would make peers disagree. So would leaving out any
## "self." below: the bare names mean the global functions, even in here.


func pick(options: Array) -> Variant:
	return options[self.randi_range(0, options.size() - 1)]


func chance(odds: float) -> bool:
	return self.randf() < odds


func shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := self.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap
