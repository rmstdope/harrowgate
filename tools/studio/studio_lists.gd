class_name StudioLists
extends RefCounted
## Turns the game's data into the lists Content Studio reads [D59]. A development tool: no part of
## the game.

## The words after a mesh's subject [D93]. The studio adds its own framing after these.
const STYLE := (
	"Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky "
	+ "simplified forms, large simple shapes, lineless, soft ambient light, no cast shadow."
)


static func mesh_items(meshes: Array[MeshDefinition]) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for mesh: MeshDefinition in meshes:
		var subject: String = mesh.text.strip_edges().rstrip(". ")
		var item: Dictionary = {
			# The studio's ids take "-" and no "_"; the game's take "_" and no "-".
			"id": String(mesh.id).replace("_", "-"),
			"text": "%s. %s" % [subject, STYLE],
			"kind": mesh.kind,
			"height": mesh.height,
		}
		items.append(item)
	return items


## A list's file, as it is written.
static func text_of(items: Array[Dictionary]) -> String:
	return JSON.stringify(items, "  ", false) + "\n"


## Writes the mesh list to `path` and says what stopped it; empty when it was written. A list with
## a fault is not written at all, as the studio would take a left-out mesh to be removed.
static func write_meshes(list: MeshList, path: String) -> PackedStringArray:
	if not list.problems.is_empty():
		return list.problems
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return PackedStringArray(
			["%s: cannot be written (%s)" % [path, error_string(FileAccess.get_open_error())]]
		)
	file.store_string(text_of(mesh_items(list.meshes)))
	return PackedStringArray()
