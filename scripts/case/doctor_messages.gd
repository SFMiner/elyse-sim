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


## `gate` is the CaseGate result. A message that has a "locked_text" shows it while the gate is shut (the default),
## so the 2.7 message names no condition, no number and does not say a report is ready until it really is.
func unlocked(lesson: LessonProfile, gate: Dictionary = {}) -> Array:
	var out: Array = []
	for m: Variant in _all:
		var d: Dictionary = m
		if lesson.has_feature(String(d.get("unlocks_with", ""))):
			var copy: Dictionary = d.duplicate(true)
			if copy.has("locked_text") and not bool(gate.get("open", false)):
				copy["text"] = String(copy["locked_text"])
			copy.erase("locked_text")
			out.append(copy)
	return out
