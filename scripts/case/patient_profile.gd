class_name PatientProfile
extends RefCounted
## Elyse's case. Nothing about the diagnosis is reachable before Lesson 2.7.

var _public: Dictionary = {}
var _locked: Dictionary = {}
var diagnosis_committed: bool = false


static func load_from(path: String = "res://data/case_elyse.json") -> PatientProfile:
	var pp: PatientProfile = PatientProfile.new()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("PatientProfile: cannot open %s" % path)
		return pp
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		pp.setup(data)
	return pp


func setup(data: Dictionary) -> void:
	_public = (data.get("public", {}) as Dictionary).duplicate(true)
	_locked = (data.get("locked", {}) as Dictionary).duplicate(true)


func identity() -> Dictionary:
	return _public.duplicate(true)


func evidence_items() -> Array:
	return (_public.get("evidence", []) as Array).duplicate(true)


func healthy_bands() -> Dictionary:
	return (_public.get("healthy_bands", {}) as Dictionary).duplicate(true)


func journal_seed() -> int:
	return int(_public.get("journal_seed", 1))


## Every accessor takes the CaseGate result, so the locked block is unreachable in code, not just hidden in the UI.
func _unlocked(lesson: LessonProfile, gate: Dictionary) -> bool:
	return bool(gate.get("open", false)) and lesson.has_feature(String(_locked.get("unlock_feature", "lab_report")))


## Lab Report values, or {} while the gate is shut.
func lab_report(lesson: LessonProfile, gate: Dictionary) -> Dictionary:
	if not _unlocked(lesson, gate):
		return {}
	return (_locked.get("lab_report", {}) as Dictionary).duplicate(true)


## Which condition profile an Elyse-bound view runs. Neutral until the player commits at 2.7 or later.
func view_profile(lesson: LessonProfile, gate: Dictionary) -> String:
	if _unlocked(lesson, gate) and diagnosis_committed:
		return String(_locked.get("profile", "healthy"))
	return "healthy"


func can_show_membrane_view(lesson: LessonProfile, gate: Dictionary) -> bool:
	return _unlocked(lesson, gate) and diagnosis_committed


## The player commits to a diagnosis (a condition id). Only possible once the Lab Report is open, and only the
## supported condition is accepted: a wrong commit changes nothing and unlocks nothing, so it can be retried.
func commit_diagnosis(lesson: LessonProfile, gate: Dictionary, choice: String) -> bool:
	if not _unlocked(lesson, gate) or choice == "":
		return false
	if choice != String(_locked.get("diagnosis", "")):
		return false
	diagnosis_committed = true
	return true


func is_correct(choice: String) -> bool:
	return diagnosis_committed and choice == String(_locked.get("diagnosis", ""))
