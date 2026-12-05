extends SceneTree
## Phase 5 step 6: the curriculum table (GDD section 8) as tests, lesson by lesson.
##
## 1. data/lessons.json against the GDD: the lesson order, what each lesson adds, accumulation, 2.5 and the sandbox.
## 2. Every feature flag has something that reads it, or is named below as riding on another flag (and the list is not stale).
## 3. What each lesson shows in the live game (the Body tab's views, the Evidence Board's claims, Dr. Walker's messages),
##    one row per GDD line. The tab list itself is tests/test_tabs.gd.
## 4. The diagnosis safeguard in all 15 lessons, the sandbox included: the whole truth table of lesson x teacher code x
##    student progress x projection, the commit attempts, and a scan of every label and button for Elyse's results.

const EXPECTED_CHECKS: int = 568
const FIXTURE_CODE: String = "CurriculumFixture42"
## Dr. Walker's 3.4 message: the text with the gate open, and the wording while it is shut (no condition, no number).
const WALKER_34_OPEN: String = "Thank you for finishing the diagnosis. Elyse has started treatment. Your next assignment is to find out how world-class athletes release energy."
const WALKER_34_SHUT: String = "Your next assignment is to find out how world-class athletes release energy. When your teacher releases Elyse's results, you can finish her diagnosis too."
const IDS: Array[String] = ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]
## What each lesson adds, from GDD section 8 (1.1 adds nothing and is not a row: it is the pre-assessment).
const ADDS: Dictionary = {
	"1_2": ["meet_elyse", "evidence_board", "claims_three"],
	"1_3": ["journal", "evidence_sort", "rule_out_sleep_diet", "healthy_cell_check"],
	"2_1": ["tissue_gates", "tissue_cells"],
	"2_2": ["claims_conditions", "doctor_message_2_2", "organ_tooltips"],
	"2_3": ["condition_overlays", "bottleneck_view"],
	"2_4": ["standard_test", "range_band", "zoom_number"],
	"2_5": [],
	"2_6": ["guess_profile", "hint_tiers"],
	"2_7": ["doctor_message_2_7", "lab_report", "rule_out_grid", "commit_diagnosis"],
	"3_1": ["rest_jog", "cell_input_switches"],
	"3_2": ["mitochondrion", "atom_view"],
	"3_3": ["protein_repair"],
	"3_4": ["doctor_message_3_4", "athlete_profile"],
	"3_5": ["limiting_factor"],
	"sandbox": [],
}
## Flags nothing in scripts/ or data/ reads by name. Each rides on a flag that is read, unlocked in the same lesson.
const NO_OWN_GATE: Dictionary = {
	"meet_elyse": ["", "the Evidence Board tab has no feature gate and is always shown; nothing more to gate"],
	"evidence_board": ["", "the Evidence Board tab has no feature gate (its row in the tab table is empty): it is always shown"],
	"healthy_cell_check": ["", "NOT BUILT as its own thing: the three cells arrive with the gates at 2.1 (see the findings)"],
	"tissue_cells": ["tissue_gates", "the cells are built with the gates in BodyView.rebuild"],
	"bottleneck_view": ["condition_overlays", "the bottleneck colouring is part of the compare view and the zoom navigation"],
	"range_band": ["standard_test", "the healthy range band is part of the compare panel"],
	"zoom_number": ["standard_test", "clicking a number is part of the compare panel"],
	"hint_tiers": ["guess_profile", "the tier comes from the page address; the guess panel reads it"],
	"rule_out_grid": ["lab_report", "the grid is part of the Lab Report tab"],
	"commit_diagnosis": ["lab_report", "the commit is a button in the Lab Report tab; PatientProfile reads lab_report"],
	"atom_view": ["mitochondrion", "the atom view is the mitochondrion view's steps"],
}

var _pass: int = 0
var _fail: int = 0
var _notes: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	_lessons_json()
	_flag_readers()
	await _live_rows()
	await _safeguard()
	_findings()
	for n: String in _notes:
		print("INFO ", n)
	print("curriculum tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _profile(id: String) -> LessonProfile:
	var lp: LessonProfile = LessonProfile.load_from()
	lp.set_lesson(id)
	return lp


# === 1. lessons.json against the GDD ===

func _lessons_json() -> void:
	var lp: LessonProfile = LessonProfile.load_from()
	_check(lp.lesson_ids == IDS, "lessons.json: the lessons run %s" % str(IDS))
	_check(not lp.has_lesson("1_1"), "lessons.json: 1.1 is not a lesson (pre-assessment, no new features)")
	_check(lp.default_id == "1_2", "lessons.json: the game opens at 1.2")
	var tiers: Array[String] = ["green", "blue", "purple"]
	_check(lp.hint_tiers == tiers, "lessons.json: the three hint tiers are green, blue, purple (GDD 2.6)")
	var adds: Dictionary = lp.get("_adds")
	var all: Array[String] = []
	for id: String in IDS:
		var want: Array = ADDS[id]
		var got: Array = adds[id]
		_check(got == want, "lesson %s adds %s (GDD section 8), found %s" % [id, str(want), str(got)])
		for f: String in want:
			all.append(f)
	_check(all.size() == 31 and _unique(all), "no feature is added twice (%d flags)" % all.size())
	# accumulation: a flag is on in its own lesson and every later one, and off before
	for id: String in IDS:
		var l: LessonProfile = _profile(id)
		var wrong: Array[String] = []
		for owner: String in IDS:
			for f: String in ADDS[owner] as Array:
				var should: bool = IDS.find(owner) <= IDS.find(id)
				if l.has_feature(f) != should:
					wrong.append(f)
		_check(wrong.is_empty(), "lesson %s: features accumulate, none early and none lost (%s)" % [id, ", ".join(wrong)])
	var last: LessonProfile = _profile("sandbox")
	var every: bool = true
	for f: String in all:
		every = every and last.has_feature(f)
	_check(every, "the sandbox has every feature")
	_check((adds["2_5"] as Array).is_empty() and _features_at("2_5") == _features_at("2_4"), "2.5 is an assessment: no new functionality")
	_check(_features_at("3_5") == _features_at("sandbox"), "the sandbox adds nothing beyond 3.5")


func _features_at(id: String) -> Array[String]:
	var out: Array[String] = []
	var l: LessonProfile = _profile(id)
	for owner: String in IDS:
		for f: String in ADDS[owner] as Array:
			if l.has_feature(f):
				out.append(f)
	return out


func _unique(a: Array[String]) -> bool:
	var seen: Dictionary = {}
	for s: String in a:
		if seen.has(s):
			return false
		seen[s] = true
	return true


# === 2. every flag has a reader ===

func _flag_readers() -> void:
	var text: String = ""
	text += _read_all("res://scripts", ".gd")
	text += _read_all("res://data", ".json", ["lessons.json"])
	var unread: Array[String] = []
	for id: String in IDS:
		for f: String in ADDS[id] as Array:
			if not _is_read(text, f):
				unread.append(f)
	for f: String in unread:
		_check(NO_OWN_GATE.has(f), "flag %s has no reader in scripts/ or data/ and is not named as riding on another" % f)
	for f: String in NO_OWN_GATE:
		_check(unread.has(f), "flag %s is named as having no reader, but something reads it now (remove it from the list)" % f)
		var carrier: String = String((NO_OWN_GATE[f] as Array)[0])
		if carrier != "":
			_check(_lesson_of(carrier) == _lesson_of(f), "flag %s rides on %s and unlocks in the same lesson (%s, %s)" % [f, carrier, _lesson_of(f), _lesson_of(carrier)])
			_check(_is_read(text, carrier), "flag %s rides on %s, which is read" % [f, carrier])
	_notes.append("flags with no reader of their own: %s" % ", ".join(unread))


## A flag is read when code asks has_feature("flag") or a data file names it as what a row needs, unlocks with or unlocks on.
func _is_read(text: String, flag: String) -> bool:
	if text.contains('has_feature("%s")' % flag):
		return true
	for key: String in ["needs", "unlocks_with", "unlock_feature"]:
		if text.contains('"%s": "%s"' % [key, flag]):
			return true
	return false


func _lesson_of(flag: String) -> String:
	for id: String in IDS:
		if (ADDS[id] as Array).has(flag):
			return id
	return ""


func _read_all(dir: String, ext: String, skip: Array[String] = []) -> String:
	var out: String = ""
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(ext) and not skip.has(f):
			out += FileAccess.get_file_as_string(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		out += _read_all(dir.path_join(d), ext, skip)
	return out


# === 3. what each lesson shows ===

func _live_rows() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	var body: Node = main.find_child("Body", true, false)
	for id: String in IDS:
		gs.set_lesson(id)
		await process_frame
		await process_frame
		var at: int = IDS.find(id)
		var modules: Array = (body.get("_adapters") as Dictionary).keys()
		modules.sort()
		var claims: Array[String] = gs.board.visible_claims(gs.lesson)
		claims.sort()
		var msgs: Array = []
		for m: Variant in gs.messages.unlocked(gs.lesson, gs.gate()):
			msgs.append(String((m as Dictionary)["id"]))
		# 1.2: three claims, nothing else on the board's claim list
		_check(claims == _want_claims(at), "lesson %s: the claims offered are %s, found %s" % [id, str(_want_claims(at)), str(claims)])
		# Dr. Walker: 2.2, 2.7 and 3.4 each release their own message and keep it
		_check(msgs == _want_messages(at), "lesson %s: Dr. Walker's messages are %s, found %s" % [id, str(_want_messages(at)), str(msgs)])
		# 1.3: the journal and the evidence sort
		var sort_on: bool = at >= IDS.find("1_3")
		var board_view: Node = main.find_child("Evidence Board", true, false)
		_check(_count_buttons(board_view, "Higher") > 0 == sort_on, "lesson %s: the evidence sort (Higher / Lower) is %s" % [id, "on" if sort_on else "off"])
		# Body tab: what is built in it
		var tissue: bool = at >= IDS.find("2_1")
		var organs: bool = at >= IDS.find("2_2")
		_check((body.get("gate_view") != null) == tissue and (body.get("cell_view") != null) == tissue, "lesson %s: the gates and cells are %s" % [id, "built" if tissue else "not built"])
		_check(modules == (["circulatory", "digestive", "respiratory"] if organs else []), "lesson %s: the organ views are %s, found %s" % [id, "the three systems" if organs else "none", str(modules)])
		var overlays: bool = at >= IDS.find("2_3")
		var panel: Variant = body.get("compare_panel")
		_check((panel != null) == overlays, "lesson %s: the Compare panel is %s" % [id, "built" if overlays else "not built"])
		if panel != null:
			var only_overlays: bool = at < IDS.find("2_4")
			_check(bool((panel as Object).get("overlay_only")) == only_overlays, "lesson %s: Compare shows %s" % [id, "condition overlays only (no standard test yet)" if only_overlays else "the standard test"])
			var run: Button = (panel as Object).get("_run_button") as Button
			_check((run != null and run.text == "Run standard test") == not only_overlays, "lesson %s: the Run standard test button is %s" % [id, "absent" if only_overlays else "there"])
			var again: Button = (panel as Object).get("_again_button") as Button
			_check((again != null and again.text == "Run another trial") == not only_overlays, "lesson %s: the Run another trial button is %s" % [id, "absent" if only_overlays else "there"])
		_check((body.get("guess_panel") != null) == (at >= IDS.find("2_6")), "lesson %s: Guess the profile is %s" % [id, "there" if at >= IDS.find("2_6") else "absent"])
		var cells: Variant = body.get("cell_view")
		_check(cells == null or bool((cells as Object).get("switches_enabled")) == (at >= IDS.find("3_1")), "lesson %s: the remove-an-input switches are %s" % [id, "on" if at >= IDS.find("3_1") else "off"])
		_check((body.get("mito_view") != null) == (at >= IDS.find("3_2")), "lesson %s: the mitochondrion and its atom view are %s" % [id, "built" if at >= IDS.find("3_2") else "not built"])
		_check(bool(gs.lesson.has_feature("athlete_profile")) == (at >= IDS.find("3_4")) and bool(body.get("compare").get("athlete_allowed")) == (at >= IDS.find("3_4")), "lesson %s: the athlete profile is %s" % [id, "allowed" if at >= IDS.find("3_4") else "not allowed"])
		# 2.1: slow circulation is a comparison profile and the compare view does not exist yet
		if id == "2_1":
			_check(body.get("compare_panel") == null, "lesson 2.1: the optional slow-circulation contrast has no control (the compare view arrives at 2.3)")
		# the tabs that are separate: repair (3.3) and the limiting-factor puzzle (3.5)
		var titles: Array[String] = []
		for i: int in tabs.get_tab_count():
			if not tabs.is_tab_hidden(i):
				titles.append(tabs.get_tab_title(i))
		_check(titles.has("Repair") == (at >= IDS.find("3_3")) and titles.has("Limiting factor") == (at >= IDS.find("3_5")), "lesson %s: Repair (3.3) and Limiting factor (3.5) appear on time" % id)
	main.queue_free()
	await process_frame


func _want_claims(at: int) -> Array[String]:
	var out: Array[String] = ["diet", "medical", "sleep"]
	if at >= IDS.find("2_2"):
		out.append_array(["anemia", "asthma", "diabetes", "pancreas"])
	out.sort()
	return out


func _want_messages(at: int) -> Array:
	var out: Array = []
	if at >= IDS.find("2_2"):
		out.append("walker_2_2")
	if at >= IDS.find("2_7"):
		out.append("walker_2_7")
	if at >= IDS.find("3_4"):
		out.append("walker_3_4")
	return out


func _count_buttons(node: Node, text: String) -> int:
	var n: int = 0
	for b: Node in node.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(text):
			n += 1
	return n


# === 4. the diagnosis safeguard ===

func _safeguard() -> void:
	var gs: Node = root.get_node("GameState")
	var release: Dictionary = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	var first: int = IDS.find(CaseGate.FIRST_LESSON)
	var open_at: int = 0
	var shut_at: int = 0
	# the whole truth table: open exactly when the lesson is 2.7 or later (the sandbox is ordered after 3.5), the code is
	# right, and the student has earned it or the teacher projects
	for id: String in IDS:
		for code: String in ["", "WrongCode000000", FIXTURE_CODE]:
			for complete: bool in [false, true]:
				for projection: bool in [false, true]:
					var lp: LessonProfile = _profile(id)
					lp.projection = projection
					var pr: ProgressStore = _progress(complete)
					var g: Dictionary = CaseGate.evaluate(lp, code, pr, release)
					var want: bool = IDS.find(id) >= first and code == FIXTURE_CODE and (complete or projection)
					_check(bool(g["open"]) == want, "gate at %s, code %s, progress %s, projection %s: %s" % [id, "right" if code == FIXTURE_CODE else ("none" if code == "" else "wrong"), "done" if complete else "not done", str(projection), "open" if want else "shut"])
					if want:
						open_at += 1
					else:
						shut_at += 1
	_notes.append("gate truth table: %d open cases, %d shut cases over %d lessons" % [open_at, shut_at, IDS.size()])
	# a missing code and a wrong code answer identically, so a guess teaches nothing (also names no step)
	var a: Dictionary = CaseGate.evaluate(_profile("2_7"), "", _progress(true), release)
	var b: Dictionary = CaseGate.evaluate(_profile("2_7"), "WrongCode000000", _progress(true), release)
	_check(a == b, "a missing code and a wrong code give the same answer")
	# commits through the real game state, every choice, in every lesson, with the gate shut and then (2.7 on) open
	gs.release = release
	var secret: Dictionary = PatientProfile.load_from().lab_report(_profile("2_7"), {"open": true, "reason": "ok", "missing": []})
	_check(not secret.is_empty(), "control: the fixture can read Elyse's results through an open gate")
	for id: String in IDS:
		gs.progress = _progress(false)
		gs.set_lesson(id)
		gs.lesson.release_code = ""
		gs.patient = PatientProfile.load_from()
		var committed: bool = false
		for choice: String in ["diabetes", "anemia", "pancreas", "asthma", "healthy", ""]:
			committed = committed or bool(gs.commit_diagnosis(choice))
		_check(not committed and not bool(gs.patient.diagnosis_committed), "lesson %s, gate shut: no commit is accepted, whatever the choice" % id)
		var shut_g: Dictionary = gs.gate()
		_check(gs.patient.lab_report(gs.lesson, shut_g).is_empty() and gs.patient.view_profile(gs.lesson, shut_g) == "healthy" and not gs.patient.can_show_membrane_view(gs.lesson, shut_g), "lesson %s, gate shut: no lab report, a neutral view profile, no membrane view" % id)
		var msgs: Array = gs.messages.unlocked(gs.lesson, shut_g)
		var walker_27: String = ""
		for m: Variant in msgs:
			if String((m as Dictionary)["id"]) == "walker_2_7":
				walker_27 = String((m as Dictionary)["text"])
		_check(walker_27 == "" or (walker_27.begins_with("Your teacher will release") and not _has_secret_words(walker_27)), "lesson %s, gate shut: Dr. Walker's 2.7 message is the locked wording" % id)
		var walker_34: String = ""
		for m: Variant in msgs:
			if String((m as Dictionary)["id"]) == "walker_3_4":
				walker_34 = String((m as Dictionary)["text"])
		_check(walker_34 == "" or (walker_34 == WALKER_34_SHUT and not _has_secret_words(walker_34)), "lesson %s, gate shut: Dr. Walker's 3.4 message is the locked wording" % id)
		_check(not _has_secret_words(JSON.stringify(gs.patient.identity())) and not _has_secret_words(JSON.stringify(gs.patient.evidence_items())), "lesson %s: the public patient data names no result" % id)
	# open: the right code and projection on; only 2.7 onward commits, only the supported condition
	for id: String in IDS:
		gs.progress = _progress(false)
		gs.set_lesson(id)
		gs.lesson.release_code = FIXTURE_CODE
		gs.lesson.projection = true
		gs.patient = PatientProfile.load_from()
		var wrong_ok: bool = false
		for choice: String in ["anemia", "pancreas", "asthma", "healthy", ""]:
			wrong_ok = wrong_ok or bool(gs.commit_diagnosis(choice))
		var right_ok: bool = bool(gs.commit_diagnosis("diabetes"))
		var should_open: bool = IDS.find(id) >= first
		_check(not wrong_ok and right_ok == should_open, "lesson %s, code right and projection on: only the supported condition commits, and only from 2.7 (%s)" % [id, "commits" if should_open else "refused"])
		var open_34: String = ""
		for m: Variant in gs.messages.unlocked(gs.lesson, gs.gate()):
			if String((m as Dictionary)["id"]) == "walker_3_4":
				open_34 = String((m as Dictionary)["text"])
		_check(open_34 == "" or (should_open and open_34 == WALKER_34_OPEN), "lesson %s, gate open: Dr. Walker's 3.4 message is the current text (no diagnosis needs to be committed first)" % id)
		gs.lesson.projection = false
		gs.lesson.release_code = ""
	# what a student can read: every label and button in the live shell, in every lesson, gate shut, for Elyse's results
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var leaked_ids: Array[String] = []
	var numbers: Array[String] = []
	for k: Variant in secret:
		numbers.append(str(int(secret[k])) if secret[k] is float or secret[k] is int else "")
	var scanned: int = 0
	for id: String in IDS:
		gs.progress = _progress(false)
		gs.patient = PatientProfile.load_from()
		gs.lesson.release_code = ""
		gs.lesson.projection = false
		gs.set_lesson(id)
		await process_frame
		await process_frame
		var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
		for i: int in tabs.get_tab_count():
			if tabs.is_tab_hidden(i):
				continue
			tabs.current_tab = i
			await process_frame
			for t: String in _texts(tabs.get_child(i)):
				scanned += 1
				if _leaks(t, numbers):
					leaked_ids.append("%s / %s: %s" % [id, tabs.get_tab_title(i), t.left(70)])
	# controls: the detector fires on a real leak and stays quiet on the labelled what-if profile
	_check(_leaks("Elyse has diabetes.", numbers) and _leaks("lab_report", numbers), "control: the scan flags a sentence that gives Elyse's diagnosis and a raw id")
	_check(not _leaks("Hypothetical: Diabetes (a what-if run, not Elyse)", numbers), "control: the scan lets the labelled what-if profile through")
	_check(numbers.size() >= 4 and not numbers.has(""), "control: the scan knows Elyse's %d result numbers" % numbers.size())
	# and with the gate open, her results do show in the Lab Report, so the scan could have seen them
	gs.progress = _progress(true)
	gs.patient = PatientProfile.load_from()
	gs.lesson.release_code = FIXTURE_CODE
	gs.lesson.projection = true
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	var open_tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	var seen_open: bool = false
	for i: int in open_tabs.get_tab_count():
		if open_tabs.get_tab_title(i) == "Lab Report":
			open_tabs.current_tab = i
			await process_frame
			for t: String in _texts(open_tabs.get_child(i)):
				seen_open = seen_open or t.contains(str(int(secret["glucose_cells"])))
	_check(seen_open, "control: with the gate open the Lab Report's own text carries her numbers (so a shut-gate scan would see a leak)")
	_check(scanned > 2000, "the text scan was not vacuous (%d texts read)" % scanned)
	_check(leaked_ids.is_empty(), "no label or button shows Elyse's results or her diagnosis while the gate is shut: %s" % "; ".join(leaked_ids.slice(0, 4)))
	main.queue_free()
	await process_frame


func _progress(complete: bool) -> ProgressStore:
	var p: ProgressStore = ProgressStore.new("")
	if complete:
		p.mark_sort_done()
		for c: String in ProgressStore.CONDITIONS:
			p.mark_condition_opened(c)
			p.mark_compare_run(c)
	return p


## The words that would give the result away if they showed before the gate opens.
func _has_secret_words(s: String) -> bool:
	var l: String = s.to_lower()
	return l.contains("diabetes") or l.contains("glucose_cells") or l.contains("lab_report") or l.contains("\"locked\"")


## Text a student can read from one node and its children: labels, buttons, tooltips, list items.
func _texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
		if n is Label:
			out.append((n as Label).text)
		if n is Button:
			out.append((n as Button).text)
		if n is Control and (n as Control).tooltip_text != "":
			out.append((n as Control).tooltip_text)
	return out


## Elyse's own results: a sentence that says she has diabetes, or her lab numbers beside her name or a measure word.
func _leaks(text: String, numbers: Array[String]) -> bool:
	var l: String = text.to_lower()
	if l.contains("glucose_cells") or l.contains("lab_report"):
		return true
	var says: RegEx = RegEx.create_from_string("elyse('s)?\\s+(has|had|have|is diagnosed|was diagnosed)[^.]{0,40}diabetes|diabetes[^.]{0,30}(is|was) elyse")
	if says.search(l) != null:
		return true
	if l.contains("elyse") and (l.contains("19") or l.contains("54") or l.contains("273")):
		for n: String in numbers:
			if n != "" and RegEx.create_from_string("(^|[^0-9.])%s([^0-9]|$)" % n).search(l) != null and l.contains("elyse"):
				return true
	return false


# === findings ===

func _findings() -> void:
	_notes.append("GDD rows not built as written: 1.2 'observe healthy systems; follow-a-molecule' (GDD 5a puts observation in the Amplify sim; the click-a-token trail in GDD 4 has no code); 1.3 'healthy cell check' and 'membrane what-fits gate' (both arrive at 2.1 with the gates and cells; GDD 4a says 2.1); 2.1 'optional slow-circulation contrast' (the profile exists in conditions.json but no 2.1 control reaches it; GDD 13 leaves it open)")
