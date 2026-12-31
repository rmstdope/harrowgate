class_name MeshDefinition
extends Resource
## A mesh the game wants made [D59, D73]: what the game says about it to
## tools/assets/make_mesh.py. Whatever passes it on adds the style words [D93] after `text`.
## Seeds, triangle counts and texture size are not the game's to say.

const KINDS: PackedStringArray = ["prop", "humanoid", "creature"]

## The asset's id.
@export var id: StringName
## The words for its subject.
@export var text: String
@export_enum("prop", "humanoid", "creature") var kind: String = ""
## In metres.
@export var height: float


## The id as Content Studio spells it, which takes no `_`.
static func studio_id(mesh_id: StringName) -> String:
	return String(mesh_id).replace("_", "-")


## What is wrong with the entry, one line for each field. Empty when it is good. Every field's
## default is refused, so one that a file leaves out or misspells does not pass.
func problems() -> PackedStringArray:
	var found: PackedStringArray = []
	var allowed: RegEx = RegEx.create_from_string("\\A[a-z0-9]+(_[a-z0-9]+)*\\z")
	if allowed.search(id) == null:
		found.append(
			"id must be lower-case words and digits joined by one underscore, not '%s'" % id
		)
	if text.strip_edges().rstrip(".!? ").is_empty():
		found.append("text is empty")
	if not KINDS.has(kind):
		found.append("kind must be one of %s, not '%s'" % [", ".join(KINDS), kind])
	if not (is_finite(height) and height > 0.0):
		found.append("height must be above 0, not %s" % height)
	return found
