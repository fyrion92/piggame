class_name Style
extends RefCounted
## Gemeinsame Materialien: Holz mit Maserung, Putz, Toon-Shader für Schweine.

const TOON_SHADER := """
shader_type spatial;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float rim_strength = 0.35;
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = albedo.rgb * rim * rim_strength;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.5 + smoothstep(0.45, 0.58, ndl) * 0.5;
	DIFFUSE_LIGHT += LIGHT_COLOR * band * ATTENUATION * 0.5;
	// Glanzpunkt wie bei Gummi-/Plastikfiguren
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, h), 0.0), 36.0);
	SPECULAR_LIGHT += LIGHT_COLOR * smoothstep(0.35, 0.5, spec) * ATTENUATION * 0.3;
}
"""

const TOON_VC_SHADER := """
shader_type spatial;
uniform float rim_strength = 0.35;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * rim * rim_strength;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.5 + smoothstep(0.45, 0.58, ndl) * 0.5;
	DIFFUSE_LIGHT += LIGHT_COLOR * band * ATTENUATION * 0.5;
	vec3 h = normalize(LIGHT + VIEW);
	float spec = pow(max(dot(NORMAL, h), 0.0), 36.0);
	SPECULAR_LIGHT += LIGHT_COLOR * smoothstep(0.35, 0.5, spec) * ATTENUATION * 0.3;
}
"""

static var _cache: Dictionary = {}
static var _toon_shader: Shader
static var _wood_tex: NoiseTexture2D
static var _plaster_tex: NoiseTexture2D


static func _noise(freq: float, lo: float, hi: float) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 3
	var g := Gradient.new()
	g.set_color(0, Color(lo, lo, lo))
	g.set_color(1, Color(hi, hi, hi))
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.color_ramp = g
	return t


## Holz mit Maserung (Triplanar, damit die Körnung an jeder Box gleich groß ist).
static func wood(color: Color) -> StandardMaterial3D:
	var key := "wood%s" % color.to_html()
	if not _cache.has(key):
		if _wood_tex == null:
			_wood_tex = _noise(0.02, 0.62, 1.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = _wood_tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.5, 3.5, 0.5)
		m.roughness = 0.7
		_cache[key] = m
	return _cache[key]


## Leicht gesprenkelter Putz/Wandfarbe.
static func plaster(color: Color) -> StandardMaterial3D:
	var key := "plaster%s" % color.to_html()
	if not _cache.has(key):
		if _plaster_tex == null:
			_plaster_tex = _noise(0.008, 0.84, 1.0)
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.albedo_texture = _plaster_tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.35, 0.35, 0.35)
		m.roughness = 0.95
		_cache[key] = m
	return _cache[key]


## Toon-Material (Stufen im Licht + Rand-Glanz) in der gegebenen Farbe.
static func toon(color: Color) -> ShaderMaterial:
	var key := "toon%s" % color.to_html()
	if not _cache.has(key):
		if _toon_shader == null:
			_toon_shader = Shader.new()
			_toon_shader.code = TOON_SHADER
		var m := ShaderMaterial.new()
		m.shader = _toon_shader
		m.set_shader_parameter("albedo", color)
		_cache[key] = m
	return _cache[key]


const OUTLINE_SHADER := """
shader_type spatial;
render_mode cull_front, unshaded;
uniform float width = 0.014;
void vertex() {
	VERTEX += NORMAL * width;
}
void fragment() {
	ALBEDO = vec3(0.07, 0.04, 0.05);
}
"""


## Schaltet die schwarzen Comic-Umrisse (umgestülpte Hülle) an den Schweinen an oder aus.
static func set_outlines(on: bool) -> void:
	var m := toon_vc()
	if not on:
		m.next_pass = null
		return
	if not _cache.has("outline"):
		var sh := Shader.new()
		sh.code = OUTLINE_SHADER
		var om := ShaderMaterial.new()
		om.shader = sh
		_cache["outline"] = om
	m.next_pass = _cache["outline"]


## Toon-Material, das die Vertexfarben des Meshes benutzt (ganzes Schwein in einem Zeichenaufruf).
static func toon_vc() -> ShaderMaterial:
	if not _cache.has("toon_vc"):
		var sh := Shader.new()
		sh.code = TOON_VC_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_cache["toon_vc"] = m
	return _cache["toon_vc"]


## Grüne, leicht durchsichtige Silhouette (Platzhalter für das nächste Schwein).
static func ghost() -> StandardMaterial3D:
	if not _cache.has("ghost"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.6, 1.0, 0.2, 0.55)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test = true # auch hinter anderen Schweinen sichtbar
		m.render_priority = 5
		_cache["ghost"] = m
	return _cache["ghost"]
