class_name Sfx
extends RefCounted
## Erzeugt alle Sounds per Code, damit keine Audio-Dateien nötig sind.

const RATE := 22050
static var _cache: Dictionary = {}


static func _tone(f0: float, f1: float, length: float, vol: float, square: bool) -> AudioStreamWAV:
	var n := int(RATE * length)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var f := lerpf(f0, f1, t)
		phase += TAU * f / float(RATE)
		var s := sin(phase)
		if square:
			s = signf(s) * 0.6
		else:
			s = s * 0.7 + sin(phase * 2.0) * 0.3
		var env := sin(PI * t)
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## Quietschen: steigende Tonhöhe, pro Farbe etwas anders.
static func squeak(color_idx: int) -> AudioStreamWAV:
	color_idx = color_idx % 12
	var key := "squeak%d" % color_idx
	if not _cache.has(key):
		var base := 800.0 + color_idx * 140.0
		_cache[key] = _tone(base, base * 1.9, 0.17, 0.6, false)
	return _cache[key]


static func buzz() -> AudioStreamWAV:
	if not _cache.has("buzz"):
		_cache["buzz"] = _tone(160.0, 110.0, 0.25, 0.4, true)
	return _cache["buzz"]


static func cash() -> AudioStreamWAV:
	if not _cache.has("cash"):
		_cache["cash"] = _tone(900.0, 1500.0, 0.14, 0.5, false)
	return _cache["cash"]
