class_name EvidenceBoard
extends RefCounted
## Claims and their status, plus the 1.3 evidence sort (more data = higher quality).

enum Status { OPEN, SUPPORTED, RULED_OUT }

## The four possible-condition cards that appear at Lesson 2.2.
const CONDITION_IDS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]

var claim_status: Dictionary = {}
var _claim_defs: Dictionary = {}
var _doctor_rule_outs: Array[String] = []
## Item ids, best quality first. Starts in the order the cards are dealt.
var order: Array[String] = []
var _days: Dictionary = {}
var sort_touched: bool = false


func load_claims(path: String = "res://data/claims.json") -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("EvidenceBoard: cannot open %s" % path)
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		return
	var d: Dictionary = data
	for group: String in ["stage_one", "conditions"]:
		for c: Variant in d.get(group, []):
			var cd: Dictionary = c
			_claim_defs[String(cd["id"])] = cd
			claim_status[String(cd["id"])] = Status.OPEN
	for r: Variant in d.get("ruled_out_by_doctor_2_2", []):
		_doctor_rule_outs.append(String(r))


func set_evidence(items: Array) -> void:
	order.clear()
	_days.clear()
	for it: Variant in items:
		var d: Dictionary = it
		order.append(String(d["id"]))
		_days[String(d["id"])] = int(d["days"])
	# Deal the cards least-data first, so the player always has to sort them.
	order.sort_custom(func(a: String, b: String) -> bool: return int(_days[a]) < int(_days[b]))
	sort_touched = false


## Claims visible at this lesson.
func visible_claims(lesson: LessonProfile) -> Array[String]:
	var out: Array[String] = []
	for id: String in _claim_defs:
		var need: String = String((_claim_defs[id] as Dictionary).get("needs", ""))
		if need == "" or lesson.has_feature(need):
			out.append(id)
	return out


func claim_label(id: String) -> String:
	return String((_claim_defs.get(id, {}) as Dictionary).get("label", id))


func move_higher(id: String) -> bool:
	return _move(id, -1)


func move_lower(id: String) -> bool:
	return _move(id, 1)


func _move(id: String, step: int) -> bool:
	var i: int = order.find(id)
	var j: int = i + step
	if i < 0 or j < 0 or j >= order.size():
		return false
	order[i] = order[j]
	order[j] = id
	sort_touched = true
	return true


## True when no item sits above one that has more days of data.
func is_sort_correct() -> bool:
	for i: int in range(order.size() - 1):
		if int(_days[order[i]]) < int(_days[order[i + 1]]):
			return false
	return sort_touched


## The player may rule out sleep or diet only after the sort is right, and only once the journals exist.
func can_rule_out(id: String, lesson: LessonProfile) -> bool:
	if id != "sleep" and id != "diet":
		return false
	return lesson.has_feature("rule_out_sleep_diet") and is_sort_correct()


func rule_out(id: String, lesson: LessonProfile) -> bool:
	if not can_rule_out(id, lesson):
		return false
	claim_status[id] = Status.RULED_OUT
	return true


## Called when a lesson is set: Dr. Walker's 2.2 message rules sleep and diet out for everyone.
func apply_doctor_messages(lesson: LessonProfile) -> void:
	if lesson.has_feature("doctor_message_2_2"):
		for id: String in _doctor_rule_outs:
			claim_status[id] = Status.RULED_OUT


func status_of(id: String) -> int:
	return int(claim_status.get(id, Status.OPEN))
