class_name ProgressStore
extends RefCounted
## What this student has earned toward seeing Elyse's results. Saved in user:// (per game, per browser).
## Clearing browser data or changing device loses it; projection mode with the release code is the fallback.

const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]

var sort_done: bool = false
var conditions_opened: Array[String] = []
var compare_runs: Array[String] = []
var _path: String = ""


## An empty path keeps everything in memory (used by tests and by the neutral "nothing earned" case).
func _init(path: String = "user://progress.json") -> void:
	_path = path
	if path != "":
		_load()


func mark_sort_done() -> void:
	if not sort_done:
		sort_done = true
		_save()


func mark_condition_opened(id: String) -> void:
	if CONDITIONS.has(id) and not conditions_opened.has(id):
		conditions_opened.append(id)
		_save()


func mark_compare_run(profile_id: String) -> void:
	if CONDITIONS.has(profile_id) and not compare_runs.has(profile_id):
		compare_runs.append(profile_id)
		_save()


func is_complete() -> bool:
	return sort_done and conditions_opened.size() == CONDITIONS.size() and compare_runs.size() == CONDITIONS.size()


## Neutral wording only: steps and counts, never a condition name.
func missing() -> Array[String]:
	var out: Array[String] = []
	if not sort_done:
		out.append("Finish sorting the evidence (Lesson 1.3)")
	if conditions_opened.size() < CONDITIONS.size():
		out.append("Open all four possible-condition cards (Lesson 2.2): %d of %d" % [conditions_opened.size(), CONDITIONS.size()])
	if compare_runs.size() < CONDITIONS.size():
		out.append("Run a standard test for each of the four profiles (Lesson 2.4): %d of %d" % [compare_runs.size(), CONDITIONS.size()])
	return out


func _save() -> void:
	if _path == "":
		return
	var f: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"sort_done": sort_done, "conditions_opened": conditions_opened, "compare_runs": compare_runs}))


func _load() -> void:
	if not FileAccess.file_exists(_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	if not (data is Dictionary):
		return
	var d: Dictionary = data
	sort_done = bool(d.get("sort_done", false))
	for id: Variant in d.get("conditions_opened", []):
		if CONDITIONS.has(String(id)) and not conditions_opened.has(String(id)):
			conditions_opened.append(String(id))
	for id: Variant in d.get("compare_runs", []):
		if CONDITIONS.has(String(id)) and not compare_runs.has(String(id)):
			compare_runs.append(String(id))
