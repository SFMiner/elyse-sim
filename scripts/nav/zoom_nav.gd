class_name ZoomNav
extends RefCounted
## Where the player is in the body views and how they got there (a stack, so Back and the breadcrumb work),
## plus the rule for which model profile a view may draw. Pure logic; BodyView draws it.
## Rule (review C3): a zoom from an Elyse-bound view is drawn with PatientProfile.view_profile(), which is the
## neutral healthy profile until Elyse's results are released and committed. A condition profile is drawn only
## in a view flagged hypothetical, and that view is labelled.

const TARGETS: Array[String] = ["body", "compare", "guess", "mitochondrion", "digestive", "respiratory", "circulatory", "villus", "alveolus", "membrane", "tissue_cell"]
const NAMES: Dictionary = {
	"body": "Body", "compare": "Compare", "guess": "Guess the profile", "mitochondrion": "Mitochondrion", "digestive": "Digestive system", "respiratory": "Respiratory system", "circulatory": "Circulatory system",
	"villus": "Villus", "alveolus": "Alveolus", "membrane": "Cell membrane", "tissue_cell": "Tissue cells",
}
const TISSUE_TARGETS: Array[String] = ["villus", "alveolus", "membrane", "tissue_cell"]
const PROFILES: Array[String] = ["healthy", "diabetes", "anemia", "pancreas", "asthma", "slow_circulation", "athlete"]

var stack: Array[String] = ["body"]


func current() -> String:
	return stack[stack.size() - 1]


func breadcrumb() -> String:
	var parts: Array[String] = []
	for t: String in stack:
		parts.append(String(NAMES[t]))
	return " > ".join(PackedStringArray(parts))


## Opens `target` on top of the current view. Unknown targets and tissue views the lesson has not unlocked are refused.
func zoom_to(target: String, lesson: LessonProfile) -> bool:
	if not TARGETS.has(target) or target == "body":
		return false
	if target == "compare":
		if not lesson.has_feature("standard_test") and not lesson.has_feature("condition_overlays"):
			return false
	elif target == "guess":
		if not lesson.has_feature("guess_profile"):
			return false
	elif target == "mitochondrion":
		if not lesson.has_feature("mitochondrion") or not lesson.has_feature("tissue_gates"):
			return false
	elif TISSUE_TARGETS.has(target) and not lesson.has_feature("tissue_gates"):
		return false
	elif not TISSUE_TARGETS.has(target) and not lesson.has_feature("organ_tooltips"):
		return false
	if current() == target:
		return true
	stack.append(target)
	return true


## From the view picker: start again from the body and open `target` (so the breadcrumb is Body > target).
func jump_to(target: String, lesson: LessonProfile) -> bool:
	var saved: Array[String] = stack.duplicate()
	stack = ["body"]
	if zoom_to(target, lesson):
		return true
	stack = saved
	return false


func can_go_back() -> bool:
	return stack.size() > 1


func back() -> bool:
	if stack.size() <= 1:
		return false
	stack.pop_back()
	return true


func reset() -> void:
	stack = ["body"]


## entry = {mode: "elyse"} or {mode: "hypothetical", profile: id}.
## Returns {profile: String, hypothetical: bool}.
static func resolve(entry: Dictionary, patient: PatientProfile, lesson: LessonProfile, gate: Dictionary) -> Dictionary:
	if String(entry.get("mode", "elyse")) == "hypothetical":
		var wanted: String = String(entry.get("profile", "healthy"))
		return {"profile": wanted if PROFILES.has(wanted) else "healthy", "hypothetical": true}
	return {"profile": patient.view_profile(lesson, gate), "hypothetical": false}
