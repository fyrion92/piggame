class_name Assets
extends RefCounted
## Lädt optionale Fremd-Modelle (.glb/.gltf). Fehlt die Datei, gibt es null zurück,
## und der Aufrufer nutzt die selbstgebaute Form als Rückfall.


static func model(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is PackedScene:
		return (res as PackedScene).instantiate() as Node3D
	return null


## Lädt ein Mesh (z. B. importierte .obj). Gibt null zurück, wenn es fehlt.
static func mesh(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	return res as Mesh
