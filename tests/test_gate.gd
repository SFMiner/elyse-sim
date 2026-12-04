extends SceneTree
## The diagnosis safeguard: CaseGate matrix, ProgressStore, the release class setting, what a locked
## gate hides, and a scan proving the real release code appears nowhere in the repo.

const EXPECTED_CHECKS: int = 106
const FIXTURE_CODE: String = "GateFixtureCode7890"
const FORBIDDEN: Array[String] = ["diabetes", "anemia", "pancreas", "asthma", "elyse has", "glucose"]

var _pass: int = 0
var _fail: int = 0
var _release: Dictionary = {}


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _lesson(id: String, projection: bool = false) -> LessonProfile:
	var lp: LessonProfile = LessonProfile.load_from()
	lp.set_lesson(id)
	lp.projection = projection
	return lp


func _progress(kind: String) -> ProgressStore:
	var p: ProgressStore = ProgressStore.new("")
	if kind == "partial":
		p.mark_sort_done()
		p.mark_condition_opened("diabetes")
		p.mark_condition_opened("anemia")
		p.mark_compare_run("diabetes")
	elif kind == "full":
		p.mark_sort_done()
		for id: String in ProgressStore.CONDITIONS:
			p.mark_condition_opened(id)
			p.mark_compare_run(id)
	return p


func _has_forbidden(lines: Array) -> bool:
	var text: String = " ".join(PackedStringArray(lines)).to_lower()
	for w: String in FORBIDDEN:
		if text.contains(w):
			return true
	return false


## True when any run of code characters in `text` hashes (with the production prefix) to the release hash.
func _text_holds_code(text: String, rx: RegEx, release: Dictionary) -> bool:
	for m: RegExMatch in rx.search_all(text):
		var run: String = m.get_string()
		if run.length() <= 32 and CaseGate.code_matches(run, release):
			return true
		if run.length() > 20 and run.length() <= 120:
			for i: int in range(run.length() - 19):
				if CaseGate.code_matches(run.substr(i, 20), release):
					return true
	return false


func _scan_dir(dir: String, rx: RegEx, counter: Array[int]) -> Array[String]:
	var hits: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		var ext: String = f.get_extension()
		if not ["gd", "json", "md", "py", "js", "sh", "ps1", "cfg", "tscn", "tres", "godot", "html", "txt"].has(ext):
			continue
		var path: String = dir.path_join(f)
		var text: String = FileAccess.get_file_as_string(path)
		if text.length() > 2000000:
			continue
		counter[0] += 1
		if _text_holds_code(text, rx, _release):
			hits.append(path)
	for d: String in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "build" or d == "shots":
			continue
		hits.append_array(_scan_dir(dir.path_join(d), rx, counter))
	return hits


func _init() -> void:
	var prod: Dictionary = CaseGate.load_release()
	_release = prod
	var fixture: Dictionary = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	var wrong: String = "NotTheRightCode1234"
	# --- matrix: every lesson at or after 2.7, and the sandbox
	for lid: String in ["2_7", "3_1", "3_5", "sandbox"]:
		var cases: Array = [
			["no code, full progress", "", "full", false, false, false],
			["wrong code, full progress", wrong, "full", false, false, false],
			["right code, no progress", FIXTURE_CODE, "none", false, false, true],
			["right code, partial progress", FIXTURE_CODE, "partial", false, false, true],
			["right code, full progress", FIXTURE_CODE, "full", false, true, false],
			["projection, right code, no progress", FIXTURE_CODE, "none", true, true, false],
			["projection, wrong code", wrong, "none", true, false, false],
		]
		for c: Array in cases:
			var g: Dictionary = CaseGate.evaluate(_lesson(lid, c[3]), c[1], _progress(c[2]), fixture)
			_check(bool(g["open"]) == c[4], "%s / %s: open should be %s" % [lid, c[0], str(c[4])])
			_check((not (g["missing"] as Array).is_empty()) == c[5], "%s / %s: missing list presence" % [lid, c[0]])
			if c[5]:
				_check(not _has_forbidden(g["missing"]), "%s / %s: step text names no condition" % [lid, c[0]])
		var none_g: Dictionary = CaseGate.evaluate(_lesson(lid), "", _progress("full"), fixture)
		var wrong_g: Dictionary = CaseGate.evaluate(_lesson(lid), wrong, _progress("full"), fixture)
		_check(none_g == wrong_g, "%s: a wrong code and no code give identical results" % lid)
	# --- before 2.7 nothing opens, whatever the code, progress or mode
	for lid: String in ["1_2", "2_2", "2_6"]:
		var g2: Dictionary = CaseGate.evaluate(_lesson(lid, true), FIXTURE_CODE, _progress("full"), fixture)
		_check(not bool(g2["open"]), "%s: locked even with code, progress and projection" % lid)
		_check((g2["missing"] as Array).is_empty(), "%s: no step list before 2.7" % lid)
	# --- the release class setting
	for bad: String in ["short", "ThisCodeIsFarFarTooLongToBeAValidChoiceValue", "has space in it 12", "symbol!symbol!1234"]:
		var q: LessonProfile = _lesson("2_7")
		q.apply_query("?release=" + bad)
		_check(q.release_code == "", "malformed release value ignored: " + bad)
	_check(LessonProfile.valid_release_value("Abc_def-GHI123"), "well-formed release value accepted")
	var q2: LessonProfile = LessonProfile.load_from()
	q2.apply_query("?lesson=2_7&release=" + FIXTURE_CODE)
	_check(q2.release_code == FIXTURE_CODE and q2.current_id == "2_7", "release value read from the address")
	_check(LessonProfile.load_from().release_code == "", "no release value by default")
	# --- what a shut gate hides inside PatientProfile
	var shut: Dictionary = CaseGate.evaluate(_lesson("sandbox"), wrong, _progress("full"), fixture)
	var open: Dictionary = CaseGate.evaluate(_lesson("sandbox"), FIXTURE_CODE, _progress("full"), fixture)
	for lid: String in ["3_5", "sandbox"]:
		var p: PatientProfile = PatientProfile.load_from()
		var l: LessonProfile = _lesson(lid)
		_check(p.lab_report(l, shut).is_empty(), lid + ": no lab report through a shut gate")
		_check(not p.commit_diagnosis(l, shut, "diabetes"), lid + ": cannot commit through a shut gate")
		_check(p.view_profile(l, shut) == "healthy", lid + ": neutral profile through a shut gate")
		_check(not p.can_show_membrane_view(l, shut), lid + ": no membrane view through a shut gate")
	var po: PatientProfile = PatientProfile.load_from()
	_check(not po.lab_report(_lesson("sandbox"), open).is_empty(), "sandbox: lab report through an open gate")
	_check(po.commit_diagnosis(_lesson("sandbox"), open, "diabetes"), "sandbox: commit through an open gate")
	# --- Dr. Walker: Lesson 3.4 message is shown to everyone, with or without the case (it names no result)
	var dm: DoctorMessages = DoctorMessages.load_from()
	_check(dm.unlocked(_lesson("3_4")).size() == 3, "3.4: all three messages shown with the gate shut")
	var walker: String = ""
	for m: Variant in dm.unlocked(_lesson("3_4")):
		if String((m as Dictionary)["id"]) == "walker_3_4":
			walker = String((m as Dictionary)["text"]).to_lower()
	_check(walker != "" and not _has_forbidden([walker.replace("elyse has started", "")]), "walker_3_4 text names no condition or result")
	# --- ProgressStore
	var path: String = "user://test_progress_gate.json"
	var ps: ProgressStore = ProgressStore.new(path)
	ps.mark_sort_done()
	ps.mark_condition_opened("asthma")
	ps.mark_compare_run("pancreas")
	var back: ProgressStore = ProgressStore.new(path)
	_check(back.sort_done and back.conditions_opened == ["asthma"] and back.compare_runs == ["pancreas"], "progress round trip through user://")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(not _progress("none").is_complete() and not _progress("partial").is_complete() and _progress("full").is_complete(), "completeness")
	var idem: ProgressStore = _progress("full")
	idem.mark_condition_opened("diabetes")
	idem.mark_compare_run("diabetes")
	_check(idem.conditions_opened.size() == 4 and idem.compare_runs.size() == 4, "recording twice changes nothing")
	var junk: ProgressStore = ProgressStore.new("")
	junk.mark_condition_opened("healthy")
	junk.mark_compare_run("bogus")
	_check(junk.conditions_opened.is_empty() and junk.compare_runs.is_empty(), "unknown ids are not recorded")
	_check(_progress("none").missing().size() == 3, "an empty record lists three steps")
	_check(_progress("partial").missing().size() == 2 and String(_progress("partial").missing()[0]).ends_with("2 of 4"), "partial record counts steps")
	var tr: TrialRunner = TrialRunner.new()
	var snap: Dictionary = tr.run_standard_test("anemia", 7)
	var rec: ProgressStore = ProgressStore.new("")
	if bool(snap["done"]):
		rec.mark_compare_run("anemia")
	_check(rec.compare_runs == ["anemia"], "a finished standard test records a comparison run")
	# --- code_matches edge cases
	_check(not CaseGate.code_matches("", prod), "empty code never matches the production hash")
	_check(not CaseGate.code_matches(FIXTURE_CODE, {}), "no release data: nothing matches")
	_check(not CaseGate.code_matches("", {"algo": "sha256", "prefix": "", "hash": ""}), "an empty hash matches nothing")
	# --- the real release code is nowhere in the repo
	var rx: RegEx = RegEx.new()
	rx.compile("[A-Za-z0-9_-]{12,}")
	var counter: Array[int] = [0]
	var hits: Array[String] = _scan_dir("res://", rx, counter)
	_check(hits.is_empty(), "production release code found in: " + str(hits))
	_check(counter[0] > 40, "scan read a sensible number of files (%d)" % counter[0])
	_check(_text_holds_code("x = \"%s\";" % FIXTURE_CODE, rx, fixture), "scanner finds a planted code (self-test)")
	print("gate tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)
