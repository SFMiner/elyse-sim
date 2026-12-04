class_name DoctorMessages
extends RefCounted
## Dr. Walker's three messages, released with the lesson feature that carries them.

var _all: Array = []


static func load_from(path: String = "res://data/messages.json") -> DoctorMessages:
	var dm: DoctorMessages = DoctorMessages.new()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("DoctorMessages: cannot open %s" % path)
		return dm
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		dm._all = (data as Dictionary).get("messages", [])
	return dm


func unlocked(lesson: LessonProfile) -> Array:
	var out: Array = []
	for m: Variant in _all:
		var d: Dictionary = m
		if lesson.has_feature(String(d.get("unlocks_with", ""))):
			out.append(d.duplicate(true))
	return out
