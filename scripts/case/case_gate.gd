class_name CaseGate
extends RefCounted
## Decides whether Elyse's case results may be shown. Pure logic, no state.
## Open needs: the lesson is 2.7 or later (or the sandbox), AND the teacher's release code is right,
## AND either projection mode is on or the student has earned it (ProgressStore complete).
## A missing code and a wrong code give exactly the same answer, so a guess teaches nothing.

const FIRST_LESSON: String = "2_7"
const LOCKED_TEXT: String = "Elyse's results are released by your teacher."


static func load_release(path: String = "res://data/release.json") -> Dictionary:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data if data is Dictionary else {}


static func code_matches(code: String, release: Dictionary) -> bool:
	if code == "" or String(release.get("algo", "")) != "sha256":
		return false
	var want: String = String(release.get("hash", ""))
	if want == "":
		return false
	return (String(release.get("prefix", "")) + code).sha256_text() == want


## Returns {open: bool, reason: "ok" | "locked", missing: Array[String]}.
## `missing` is filled only for a right code that still lacks progress, in neutral wording.
static func evaluate(lesson: LessonProfile, release_code: String, progress: ProgressStore, release: Dictionary) -> Dictionary:
	var missing: Array[String] = []
	var result: Dictionary = {"open": false, "reason": "locked", "missing": missing}
	if not lesson.is_at_least(FIRST_LESSON):
		return result
	if not code_matches(release_code, release):
		return result
	if lesson.projection or (progress != null and progress.is_complete()):
		return {"open": true, "reason": "ok", "missing": missing}
	if progress != null:
		missing.append_array(progress.missing())
	else:
		missing.append_array(ProgressStore.new("").missing())
	return result
