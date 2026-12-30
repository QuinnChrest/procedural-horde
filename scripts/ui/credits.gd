class_name Credits
extends RefCounted
## Who made what is in the game, and the licence notices that have to go with a built copy.
## ASSETS.md has the whole record; a test keeps the two in step.

## Each: what it is, and who made it.
const SOUNDS: Array[Array] = [
	["The Free Firearm Sound Library", "Ben Jaszczak, Brian Nelson, Kevin Heras, Matthew Nanney"],
	["Zombies Sound Pack", "artisticdude"],
	["Zombie moans", "Darsycho"],
	["100 CC0 metal and wood SFX", "rubberduck"],
	["100 CC0 SFX", "rubberduck"],
	["80 CC0 creature SFX", "rubberduck"],
	["Handgun Reload Sound Effect", "zer0_sol"],
	["37 hits/punches", "Independent.nu"],
	["Swishes Sound Pack", "artisticdude"],
	["Different steps on wood, stone, leaves, gravel and mud", "TinyWorlds"],
	["Fantozzi's Footsteps", "Fantozzi"],
	["42 Snow and Gravel Footsteps", "Corsica_S"],
]


static func text() -> String:
	var lines := ["SOUND RECORDINGS", "Shared on OpenGameArt, free for any use (CC0). Thank you!", ""]
	for sound in SOUNDS:
		lines.append("%s\n        %s" % sound)
	lines.append_array(["", "ENGINE", "Godot Engine\n        Juan Linietsky, Ariel Manzur and the Godot Engine contributors",
			"Open Sans, the lettering\n        The Open Sans Project Authors", "", "Everything else was made for this game with Claude."])
	return "\n".join(lines)


## The engine's own licence, and those of everything inside it.
static func licences() -> String:
	var lines := ["This game uses Godot Engine, available under the following licence:", "", Engine.get_license_text(), "", "GODOT ALSO CONTAINS", ""]
	for part in Engine.get_copyright_info():
		lines.append(part.name)
		for piece: Dictionary in part.parts:
			for holder: String in piece.copyright:
				lines.append("        (c) " + holder)
			lines.append("        Licence: " + piece.license)
		lines.append("")
	var texts := Engine.get_license_info()
	for title: String in texts:
		lines.append_array(["", title.to_upper(), "", texts[title]])
	return "\n".join(lines)
