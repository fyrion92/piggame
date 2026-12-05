class_name CreditsData
extends RefCounted
## Zentrale Liste aller Credits. Wird im Hauptmenü unter "Credits" angezeigt.
## Neue Assets hier eintragen (bei CC-BY Pflicht).

const ENTRIES: Array[Dictionary] = [
	{
		"name": "Godot Engine",
		"author": "Juan Linietsky, Ariel Manzur und Mitwirkende",
		"license": "MIT",
		"url": "https://godotengine.org",
	},
	{
		"name": "Farm Animals Pack (Schwein)",
		"author": "Quaternius",
		"license": "CC0 1.0",
		"url": "https://quaternius.com/packs/farmanimal.html",
	},
	# Beispiel für ein Asset:
	# {"name": "Nature Kit", "author": "Kenney", "license": "CC0 1.0", "url": "https://kenney.nl"},
]


static func as_text() -> String:
	var lines: PackedStringArray = []
	for e in ENTRIES:
		lines.append("%s\n  von %s  ·  Lizenz: %s\n  %s\n" % [e.name, e.author, e.license, e.url])
	return "\n".join(lines)
