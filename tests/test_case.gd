extends SceneTree
## Case logic: lesson gating, diagnosis hiding, evidence sort, journal, doctor messages, class settings.

const EXPECTED_CHECKS: int = 79
## An open gate result: proves the lesson rule still blocks on its own.
const OPEN: Dictionary = {"open": true, "reason": "ok", "missing": []}
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _lesson(id: String) -> LessonProfile:
	var lp: LessonProfile = LessonProfile.load_from()
	lp.set_lesson(id)
	return lp


func _contains_secret(v: Variant) -> bool:
	var s: String = JSON.stringify(v).to_lower()
	return s.contains("diabetes") or s.contains("\"glucose_cells\"") or s.contains("lab_report") or s.contains("\"locked\"")


func _init() -> void:
	# --- gating
	var lp: LessonProfile = LessonProfile.load_from()
	_check(lp.current_id == "1_2", "default lesson is 1.2")
	_check(lp.has_feature("evidence_board") and lp.has_feature("claims_three"), "1.2 has the board")
	_check(not lp.has_feature("journal"), "1.2 has no journal")
	_check(not lp.set_lesson("9_9") and lp.current_id == "1_2", "unknown lesson refused")
	_check(_lesson("1_3").has_feature("journal") and _lesson("1_3").has_feature("evidence_board"), "features accumulate")
	_check(not _lesson("2_1").has_feature("claims_conditions"), "no condition cards at 2.1")
	_check(_lesson("2_2").has_feature("claims_conditions"), "condition cards at 2.2")
	_check(not _lesson("2_6").has_feature("lab_report"), "no lab report at 2.6")
	_check(_lesson("2_7").has_feature("lab_report") and _lesson("2_7").has_feature("rule_out_grid"), "lab report at 2.7")
	_check(_lesson("3_5").has_feature("lab_report"), "lab report stays after 2.7")
	_check(_lesson("2_7").is_at_least("2_7") and not _lesson("2_6").is_at_least("2_7"), "is_at_least")
	# --- diagnosis hiding
	for id: String in ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6"]:
		var l: LessonProfile = _lesson(id)
		var p: PatientProfile = PatientProfile.load_from()
		_check(p.lab_report(l, OPEN).is_empty(), "lab report empty at " + id)
		_check(p.view_profile(l, OPEN) == "healthy", "neutral view profile at " + id)
		_check(not _contains_secret(p.identity()) and not _contains_secret(p.evidence_items()), "no secret in public data at " + id)
		_check(not p.commit_diagnosis(l, OPEN, "diabetes"), "cannot commit before 2.7 at " + id)
		_check(not p.can_show_membrane_view(l, OPEN), "no membrane view at " + id)
	var l7: LessonProfile = _lesson("2_7")
	var p7: PatientProfile = PatientProfile.load_from()
	_check(not p7.lab_report(l7, OPEN).is_empty() and int(p7.lab_report(l7, OPEN)["glucose_cells"]) == 19, "lab report at 2.7")
	_check(p7.view_profile(l7, OPEN) == "healthy" and not p7.can_show_membrane_view(l7, OPEN), "still neutral before commit")
	_check(p7.commit_diagnosis(l7, OPEN, "diabetes"), "commit at 2.7")
	_check(p7.view_profile(l7, OPEN) == "diabetes" and p7.can_show_membrane_view(l7, OPEN), "membrane view after commit")
	_check(p7.is_correct("diabetes") and not p7.is_correct("anemia"), "diagnosis check")
	var pc: PatientProfile = PatientProfile.load_from()
	pc.diagnosis_committed = true
	_check(not pc.can_show_membrane_view(_lesson("2_6"), OPEN), "committed flag alone is not enough")
	# --- evidence sort
	var b: EvidenceBoard = EvidenceBoard.new()
	b.load_claims()
	b.set_evidence(PatientProfile.load_from().evidence_items())
	var l13: LessonProfile = _lesson("1_3")
	_check(b.order.size() == 5, "five evidence cards")
	_check(not b.is_sort_correct(), "cards are dealt unsorted")
	_check(not b.can_rule_out("sleep", l13), "cannot rule out before sorting")
	var guard: int = 0
	while not b.is_sort_correct() and guard < 100:
		guard += 1
		var moved: bool = false
		for i: int in range(b.order.size() - 1, 0, -1):
			var days_hi: int = _days(b.order[i])
			var days_lo: int = _days(b.order[i - 1])
			if days_hi > days_lo:
				moved = b.move_higher(b.order[i])
				break
		if not moved:
			break
	_check(b.is_sort_correct(), "sort completed with Higher/Lower only")
	_check(_days(b.order[0]) == 30 and _days(b.order[1]) == 30, "month journals on top")
	_check(b.can_rule_out("sleep", l13) and b.can_rule_out("diet", l13), "rule out allowed after sort at 1.3")
	_check(not b.can_rule_out("medical", l13), "cannot rule out medical")
	_check(not b.can_rule_out("sleep", _lesson("1_2")), "cannot rule out at 1.2")
	_check(b.rule_out("sleep", l13) and b.status_of("sleep") == EvidenceBoard.Status.RULED_OUT, "sleep ruled out")
	_check(not b.move_higher(b.order[0]), "top card cannot go higher")
	_check(b.visible_claims(_lesson("1_2")).size() == 3 and b.visible_claims(_lesson("2_2")).size() == 7, "visible claims by lesson")
	# doctor message at 2.2 rules both out
	var b2: EvidenceBoard = EvidenceBoard.new()
	b2.load_claims()
	b2.apply_doctor_messages(_lesson("2_1"))
	_check(b2.status_of("diet") == EvidenceBoard.Status.OPEN, "not ruled out at 2.1")
	b2.apply_doctor_messages(_lesson("2_2"))
	_check(b2.status_of("sleep") == EvidenceBoard.Status.RULED_OUT and b2.status_of("diet") == EvidenceBoard.Status.RULED_OUT, "2.2 message rules out sleep and diet")
	# --- journal
	var j: Journal = Journal.new()
	j.generate(1301)
	var in_band: bool = true
	for v: float in j.sleep_hours:
		in_band = in_band and v >= 8.0 and v <= 10.0
	for v: int in j.starch:
		in_band = in_band and v >= 6 and v <= 8
	for v: int in j.protein:
		in_band = in_band and v >= 2 and v <= 4
	_check(j.days() == 30 and in_band, "30 days inside the band")
	_check(is_equal_approx(j.mean_sleep(), 9.0), "mean sleep is 9")
	var j2: Journal = Journal.new()
	j2.generate(1301)
	_check(j2.sleep_hours == j.sleep_hours and j2.starch == j.starch, "journal deterministic")
	# --- messages
	var dm: DoctorMessages = DoctorMessages.load_from()
	_check(dm.unlocked(_lesson("2_1")).size() == 0, "no messages at 2.1")
	_check(dm.unlocked(_lesson("2_2")).size() == 1 and dm.unlocked(_lesson("2_7")).size() == 2 and dm.unlocked(_lesson("3_4")).size() == 3, "messages release by lesson")
	# --- class settings and env override
	var q: LessonProfile = LessonProfile.load_from()
	q.apply_query("?lesson=2_4&mode=projection&ext&hint=blue")
	_check(q.current_id == "2_4" and q.projection and q.extension_on and q.hint_tier == "blue", "class settings applied")
	var q2: LessonProfile = LessonProfile.load_from()
	q2.apply_query("?lesson=bogus&hint=pink&mode=x")
	_check(q2.current_id == "1_2" and q2.hint_tier == "green" and not q2.projection, "bad settings ignored")
	_check(LessonProfile.env_lesson(true, "2_7") == "", "ELYSE_LESSON ignored on web")
	_check(LessonProfile.env_lesson(false, "2_7") == "2_7", "ELYSE_LESSON honoured off web")
	print("case tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _days(id: String) -> int:
	for it: Variant in PatientProfile.load_from().evidence_items():
		if String((it as Dictionary)["id"]) == id:
			return int((it as Dictionary)["days"])
	return -1
