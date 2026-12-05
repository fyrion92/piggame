extends Node
## Autoload "Settings": speichert Optionen in user://settings.cfg und wendet sie an.

const PATH := "user://settings.cfg"

var mouse_sens := 1.0 # Multiplikator auf Player.MOUSE_SENS
var volume := 0.8 # 0..1
var fullscreen := false
var fov := 75.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mouse_sens = cfg.get_value("input", "mouse_sens", mouse_sens)
	volume = cfg.get_value("audio", "volume", volume)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	fov = cfg.get_value("video", "fov", fov)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("input", "mouse_sens", mouse_sens)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "fov", fov)
	cfg.save(PATH)


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
