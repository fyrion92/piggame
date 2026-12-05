extends Node
## Autoload "Settings": speichert Optionen in user://settings.cfg und wendet sie an.

signal changed

const PATH := "user://settings.cfg"

var mouse_sens := 1.0 # Multiplikator auf Player.MOUSE_SENS
var invert_y := false
var volume := 0.8 # Gesamtlautstärke 0..1
var sfx_volume := 1.0 # Effekte 0..1
var fullscreen := false
var vsync := true
var fov := 75.0
var quality := 1 # 0 niedrig, 1 mittel, 2 hoch
var shadows := true
var msaa := 1 # 0 aus, 1 = 2x, 2 = 4x
var brightness := 1.0
var show_fps := false
var outlines := false # Comic-Umrisse an den Schweinen
var dof := false # Tiefenunschärfe
var vignette := false

# Wird vom Menü gesetzt: welcher Spielstand (1-3) und ob geladen werden soll
var slot := 1
var load_game := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mouse_sens = cfg.get_value("input", "mouse_sens", mouse_sens)
	invert_y = cfg.get_value("input", "invert_y", invert_y)
	volume = cfg.get_value("audio", "volume", volume)
	sfx_volume = cfg.get_value("audio", "sfx_volume", sfx_volume)
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	vsync = cfg.get_value("video", "vsync", vsync)
	fov = cfg.get_value("video", "fov", fov)
	quality = cfg.get_value("video", "quality", quality)
	shadows = cfg.get_value("video", "shadows", shadows)
	msaa = cfg.get_value("video", "msaa", msaa)
	brightness = cfg.get_value("video", "brightness", brightness)
	show_fps = cfg.get_value("video", "show_fps", show_fps)
	outlines = cfg.get_value("video", "outlines", outlines)
	dof = cfg.get_value("video", "dof", dof)
	vignette = cfg.get_value("video", "vignette", vignette)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("input", "mouse_sens", mouse_sens)
	cfg.set_value("input", "invert_y", invert_y)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "shadows", shadows)
	cfg.set_value("video", "msaa", msaa)
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("video", "outlines", outlines)
	cfg.set_value("video", "dof", dof)
	cfg.set_value("video", "vignette", vignette)
	cfg.save(PATH)


func reset_defaults() -> void:
	mouse_sens = 1.0
	invert_y = false
	volume = 0.8
	sfx_volume = 1.0
	fullscreen = false
	vsync = true
	fov = 75.0
	quality = 1
	shadows = true
	msaa = 1
	brightness = 1.0
	show_fps = false
	outlines = false
	dof = false
	vignette = false
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(msaa, 0, 2)]
	changed.emit()
