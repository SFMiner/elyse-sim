class_name ArtLib
extends RefCounted
## The only place that knows where organ art lives. Final art in res://assets/organs/ wins; otherwise the
## placeholder from res://assets/placeholder/organs/ is used and recorded. The release export leaves the
## placeholder folder out, so a release build shows nothing for art that has not been replaced yet.

const FINAL_DIR: String = "res://assets/organs/"
const PLACEHOLDER_DIR: String = "res://assets/placeholder/organs/"

static var placeholders_used: Array[String] = []


## `rel` is a path such as "respiratory/left_lung.png".
static func organ(rel: String) -> Texture2D:
	var final_path: String = FINAL_DIR + rel
	if ResourceLoader.exists(final_path):
		return load(final_path) as Texture2D
	var ph_path: String = PLACEHOLDER_DIR + rel
	if ResourceLoader.exists(ph_path):
		if not placeholders_used.has(rel):
			placeholders_used.append(rel)
		return load(ph_path) as Texture2D
	push_warning("ArtLib: no art for %s" % rel)
	return null
