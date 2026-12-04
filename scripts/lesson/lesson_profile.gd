class_name LessonProfile
extends RefCounted
## Which lesson the class is on, and what that unlocks. Features accumulate lesson by lesson.

var lesson_ids: Array[String] = []
var _adds: Dictionary = {}
var _labels: Dictionary = {}
var default_id: String = "1_2"
var hint_tiers: Array[String] = []
var current_id: String = "1_2"
var hint_tier: String = "green"
var extension_on: bool = false
var projection: bool = false
## The teacher's release code from the page address (format-checked only; CaseGate checks the value).
var release_code: String = ""


static func load_from(path: String = "res://data/lessons.json") -> LessonProfile:
	var lp: LessonProfile = LessonProfile.new()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("LessonProfile: cannot open %s" % path)
		return lp
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		lp.setup(data)
	return lp


func setup(data: Dictionary) -> void:
	default_id = String(data.get("default_lesson", "1_2"))
	for t: Variant in data.get("hint_tiers", []):
		hint_tiers.append(String(t))
	for entry: Variant in data.get("lessons", []):
		var d: Dictionary = entry
		var id: String = String(d["id"])
		lesson_ids.append(id)
		_labels[id] = String(d.get("label", id))
		var adds: Array[String] = []
		for a: Variant in d.get("adds", []):
			adds.append(String(a))
		_adds[id] = adds
	current_id = default_id


func has_lesson(id: String) -> bool:
	return lesson_ids.has(id)


## Returns false (and keeps the current lesson) for an unknown id.
func set_lesson(id: String) -> bool:
	if not has_lesson(id):
		return false
	current_id = id
	return true


func index_of(id: String) -> int:
	return lesson_ids.find(id)


func label() -> String:
	return String(_labels.get(current_id, current_id))


func is_at_least(id: String) -> bool:
	var want: int = index_of(id)
	return want >= 0 and index_of(current_id) >= want


func has_feature(feature: String) -> bool:
	var upto: int = index_of(current_id)
	for i: int in range(upto + 1):
		var adds: Array[String] = _adds[lesson_ids[i]]
		if adds.has(feature):
			return true
	return false


func set_hint_tier(tier: String) -> void:
	if hint_tiers.has(tier):
		hint_tier = tier


## Class settings from the page address: choice / flag kinds only, never free text.
func apply_query(query: String) -> void:
	var q: String = query.trim_prefix("?")
	if q == "":
		return
	for pair: String in q.split("&", false):
		var kv: PackedStringArray = pair.split("=", false, 1)
		var key: String = kv[0]
		var val: String = kv[1] if kv.size() > 1 else "1"
		match key:
			"lesson":
				set_lesson(val)
			"mode":
				projection = (val == "projection")
			"ext":
				extension_on = (val != "0")
			"hint":
				set_hint_tier(val)
			"release":
				release_code = val if valid_release_value(val) else ""


## A class-setting choice value: 12 to 32 characters, letters, digits, underscore, hyphen.
static func valid_release_value(v: String) -> bool:
	if v.length() < 12 or v.length() > 32:
		return false
	for i: int in v.length():
		var c: int = v.unicode_at(i)
		var ok: bool = (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95 or c == 45
		if not ok:
			return false
	return true


## Test and debug override from the ELYSE_LESSON environment variable. Never honoured in a web build.
static func env_lesson(web: bool, value: String = "") -> String:
	if web:
		return ""
	var v: String = value if value != "" else OS.get_environment("ELYSE_LESSON")
	return v
