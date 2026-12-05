class_name SaveGame
extends RefCounted
## Drei Speicherstände als JSON in user://save_1.json ... save_3.json.

const SLOTS := 3


static func path(n: int) -> String:
	return "user://save_%d.json" % n


static func exists(n: int) -> bool:
	return FileAccess.file_exists(path(n))


static func read(n: int) -> Dictionary:
	if not exists(n):
		return {}
	var f := FileAccess.open(path(n), FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


static func write(n: int, data: Dictionary) -> bool:
	var f := FileAccess.open(path(n), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	return true


static func delete(n: int) -> void:
	if exists(n):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(n)))


static func fmt_time(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


static func fmt_date(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%02d.%02d.%d  %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]
