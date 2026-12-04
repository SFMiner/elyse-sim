extends SceneTree
## Lesson 2.7: the Lab Report release, the rule-out grid and the commit. Checks that the grid never rules a row out
## itself, that a wrong commit unlocks nothing and its nudge never names the answer, that the leak scan is scoped to
## Elyse-bound text, and that the locked wording is identical for a wrong code and for no code.

const EXPECTED_CHECKS: int = 49
const FIXTURE_CODE: String = "GateFixtureCode7890"
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]
const NAMES: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]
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


func _init() -> void:
	await process_frame
	_model_checks()
	await _layout_checks()
	await _scene_checks()
	print("rule-out tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _words(row: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for c: Variant in row["cells"]:
		out.append(String((c as Dictionary)["word"]))
	return out


func _model_checks() -> void:
	var open: Dictionary = {"open": true, "reason": "ok", "missing": []}
	var patient: PatientProfile = PatientProfile.load_from()
	var report: Dictionary = patient.lab_report(_lesson("2_7"), open)
	var grid: RuleOutGrid = RuleOutGrid.new(report)
	var rows: Array[Dictionary] = grid.rows()
	_check(rows.size() == 5 and String(rows[0]["id"]) == "elyse" and (rows[0]["cells"] as Array).size() == 4, "grid: an Elyse row and four condition rows, four measures each")
	var ids: Array[String] = []
	for r: Dictionary in rows.slice(1):
		ids.append(String(r["id"]))
	_check(ids == CONDITIONS, "grid: the four possible conditions, in claim order")
	# acceptance (GDD section 10): Elyse's row reads "only glucose differs"
	_check(_words(rows[0]) == ["no", "yes", "yes", "yes"], "acceptance: Elyse's row reads only glucose differs from healthy")
	_check(int((rows[0]["cells"] as Array)[0]["value"]) == 19 and int((rows[0]["cells"] as Array)[1]["value"]) == 54, "Elyse's row carries her own numbers (19 glucose, 54 amino acids)")
	# the tuning pins: 54 matches healthy; pancreas injury stays near 20 so the contrast is obvious
	_check(CompareModel.grid_word("aa_cells", 54.0) == "yes", "tuning: 54 amino acids counts as matching healthy")
	var pancreas_aa: int = int(((grid.row("pancreas")["cells"] as Array)[1] as Dictionary)["value"])
	_check(pancreas_aa >= 15 and pancreas_aa <= 25 and _words(grid.row("pancreas"))[1] == "no", "tuning: pancreas injury amino acids stay near 20 (%d) and read no" % pancreas_aa)
	# the GDD pattern per condition row
	_check(_words(grid.row("diabetes")) == ["no", "yes", "yes", "yes"], "row: diabetes differs from healthy only on glucose")
	_check(_words(grid.row("pancreas")) == ["no", "no", "yes", "yes"], "row: pancreas injury differs on glucose and amino acids")
	_check(_words(grid.row("anemia")) == ["yes", "yes", "no", "yes"], "row: anemia differs only on oxygen into cells")
	_check(_words(grid.row("asthma")) == ["yes", "yes", "no", "no"], "row: asthma differs on oxygen into cells and per breath")
	# the grid never eliminates anything itself
	var none_out: bool = true
	for id: String in CONDITIONS:
		none_out = none_out and not grid.is_ruled_out(id)
	_check(none_out and grid.rows().size() == 5, "grid: nothing is ruled out until the player does it, and no row is ever removed")
	_check(grid.toggle_ruled_out("asthma") and grid.is_ruled_out("asthma") and not grid.is_ruled_out("anemia"), "grid: a toggle rules out exactly that one condition")
	_check(not grid.toggle_ruled_out("asthma") and not grid.is_ruled_out("asthma"), "grid: toggling again undoes it")
	_check(not grid.toggle_ruled_out("elyse") and not grid.toggle_ruled_out("nonsense"), "grid: Elyse's row and unknown ids cannot be ruled out")
	# differs and the wrong-commit nudge
	_check(grid.differs("diabetes").is_empty() and grid.differs("pancreas") == ["aa_cells"] and grid.differs("anemia") == ["glucose_cells", "o2_cells"] and grid.differs("asthma") == ["glucose_cells", "o2_cells", "o2_breath"], "differs: where each condition's row and Elyse's row disagree")
	var leak: bool = false
	for id: String in ["pancreas", "anemia", "asthma"]:
		var t: String = grid.wrong_text(id).to_lower()
		for n: String in NAMES:
			leak = leak or t.contains(n)
		leak = leak or not t.contains("disagree on")
	_check(not leak, "nudge: names the measures where the rows disagree, never a condition")
	_check(grid.wrong_text("pancreas").to_lower().contains("amino acids absorbed by cells"), "nudge: pancreas injury points at amino acids")
	# the commit through PatientProfile: only the supported condition, retry allowed, nothing unlocks on a wrong one
	for wrong: String in ["asthma", "anemia", "pancreas"]:
		var p: PatientProfile = PatientProfile.load_from()
		var l: LessonProfile = _lesson("2_7")
		var accepted: bool = p.commit_diagnosis(l, open, wrong)
		_check(not accepted and not p.diagnosis_committed and p.view_profile(l, open) == "healthy" and not p.can_show_membrane_view(l, open), "commit %s: refused, nothing unlocks, her views stay neutral" % wrong)
	var pr: PatientProfile = PatientProfile.load_from()
	var lr: LessonProfile = _lesson("2_7")
	pr.commit_diagnosis(lr, open, "asthma")
	_check(pr.commit_diagnosis(lr, open, "diabetes") and pr.diagnosis_committed and pr.view_profile(lr, open) == "diabetes" and pr.can_show_membrane_view(lr, open), "commit diabetes: accepted after a wrong try, her views switch and the membrane view unlocks")
	# Dr. Walker 2.7 while locked: no numbers, no condition name, no "ready" or "attached"
	var dm: DoctorMessages = DoctorMessages.load_from()
	var locked: String = ""
	var opened: String = ""
	for m: Variant in dm.unlocked(_lesson("2_7")):
		if String((m as Dictionary)["id"]) == "walker_2_7":
			locked = String((m as Dictionary)["text"])
	for m: Variant in dm.unlocked(_lesson("2_7"), open):
		if String((m as Dictionary)["id"]) == "walker_2_7":
			opened = String((m as Dictionary)["text"])
	var lt: String = locked.to_lower()
	var bad: bool = lt == ""
	for n: String in NAMES + ["glucose", "attached", "ready", "lab report", "19", "54", "273"]:
		bad = bad or lt.contains(n)
	_check(not bad and lt.contains("teacher"), "Walker 2.7 while locked: points to the teacher, no number, no condition, no 'ready' or 'attached'")
	_check(opened.to_lower().contains("lab report") and opened.to_lower().contains("diabetes"), "Walker 2.7 once the gate is open: the full message")
	var wrong_gate: Dictionary = CaseGate.evaluate(_lesson("2_7"), "WrongCodeWrongCode1", ProgressStore.new(""), CaseGate.load_release())
	var no_gate: Dictionary = CaseGate.evaluate(_lesson("2_7"), "", ProgressStore.new(""), CaseGate.load_release())
	var t_wrong: Array = dm.unlocked(_lesson("2_7"), wrong_gate)
	var t_none: Array = dm.unlocked(_lesson("2_7"), no_gate)
	_check(t_wrong == t_none and wrong_gate == no_gate, "locked wording: a wrong code and no code give identical messages and gate results")


func _layout_checks() -> void:
	var open: Dictionary = {"open": true, "reason": "ok", "missing": []}
	var report: Dictionary = PatientProfile.load_from().lab_report(_lesson("2_7"), open)
	for height: int in [364, 470]:
		var host: Control = Control.new()
		host.size = Vector2(1180, height)
		root.add_child(host)
		var view: RuleOutGridView = RuleOutGridView.new(RuleOutGrid.new(report))
		view.size = host.size
		host.add_child(view)
		await process_frame
		await process_frame
		view.show_result("Not yet. That row and Elyse's row disagree on: glucose absorbed by cells, oxygen absorbed by cells, oxygen taken in per breath. Compare them, then try again.")
		await process_frame
		var tag: String = "%d px" % height
		var bounds: Rect2 = Rect2(Vector2.ZERO, host.size)
		var whole: bool = true
		var inside: bool = true
		for l: Label in view.text_labels():
			if l.text == "":
				continue
			whole = whole and l.get_line_count() == l.get_visible_line_count()
			inside = inside and bounds.encloses(l.get_global_rect())
		whole = whole and view.result_label().get_line_count() == view.result_label().get_visible_line_count()
		inside = inside and bounds.encloses(view.result_label().get_global_rect())
		_check(whole and inside, "%s: every heading, cell and message line is whole and inside the frame" % tag)
		var btns_ok: bool = true
		var apart: bool = true
		var f: Array[Control] = view.focus_targets()
		for i: int in f.size():
			var r: Rect2 = f[i].get_global_rect()
			btns_ok = btns_ok and r.size.y >= 44.0 and bounds.encloses(r) and f[i].focus_mode == Control.FOCUS_ALL
			for j: int in range(i + 1, f.size()):
				apart = apart and not r.intersects(f[j].get_global_rect())
		_check(f.size() == 8 and btns_ok and apart, "%s: eight buttons (rule out and diagnose, per condition), at least 44 px, inside the frame, not overlapping, keyboard reachable" % tag)
		_check(bounds.encloses(view.get_global_rect()), "%s: the whole grid fits the frame" % tag)
		host.queue_free()
		await process_frame


func _tab_text(node: Node) -> String:
	var out: String = ""
	for n: Node in node.find_children("*", "Label", true, false):
		out += (n as Label).text + "\n"
	return out


func _messages_text(board: Node) -> String:
	var out: String = ""
	for n: Node in board.find_children("*", "Label", true, false):
		var t: String = (n as Label).text
		if t.begins_with("To: "):
			out += t + "\n"
	return out


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	var lab: Node = main.find_child("Lab Report", true, false)
	var board: Node = main.find_child("Evidence Board", true, false)
	# --- locked: no code and a wrong code read identically; no condition name or number in Elyse-bound text
	var texts: Dictionary = {}
	for lid: String in ["2_7", "3_5", "sandbox"]:
		for code: String in ["", "WrongCodeWrongCode1"]:
			gs.release = CaseGate.load_release()
			gs.lesson.release_code = code
			gs.lesson.projection = false
			gs.set_lesson(lid)
			await process_frame
			await process_frame
			texts["%s|%s" % [lid, code]] = _tab_text(lab) + _messages_text(board)
	var same: bool = true
	var clean: bool = true
	for lid2: String in ["2_7", "3_5", "sandbox"]:
		same = same and texts["%s|" % lid2] == texts["%s|WrongCodeWrongCode1" % lid2]
		var low: String = String(texts["%s|" % lid2]).to_lower()
		for bad: String in NAMES + ["glucose", "attached", "19", "54", "273", "matches healthy"]:
			clean = clean and not low.contains(bad)
	_check(same, "locked: the Lab Report and message text is identical for a wrong code and for no code, at 2.7, 3.5 and the sandbox")
	_check(clean, "leak scan (Elyse-bound text only): no condition name, no number, no 'attached' in the locked Lab Report or Dr. Walker messages")
	_check(String(texts["2_7|"]).contains("released by your teacher") and String(texts["2_7|"]).contains("Your teacher will release"), "locked: both texts point to the teacher")
	var grid_view: Variant = lab.grid_view
	_check(grid_view == null, "locked: no grid exists in the scene")
	# --- open (fixture release code plus projection mode)
	gs.release = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	gs.lesson.release_code = FIXTURE_CODE
	gs.lesson.projection = true
	gs.patient = PatientProfile.load_from()
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	_check(lab.grid_view != null and _tab_text(lab).contains("Lab Report is open"), "open: the grid appears once the gate is open")
	var opened_msg: String = _messages_text(board)
	_check(opened_msg.to_lower().contains("lab report") and opened_msg.to_lower().contains("diabetes"), "open: the full Walker 2.7 message shows")
	var tabs: TabContainer = lab.get_parent() as TabContainer
	tabs.current_tab = lab.get_index()
	await process_frame
	await process_frame
	var holder_rect: Rect2 = lab.get_global_rect()
	var gv: RuleOutGridView = lab.grid_view
	_check(holder_rect.encloses(gv.get_global_rect()) and tabs.get_global_rect().encloses(gv.get_global_rect()), "open: the grid fits inside the real Lab Report tab (%.0f px tall)" % holder_rect.size.y)
	var body: Node = main.find_child("Body", true, false)
	_check(String(body.resolved["profile"]) == "healthy" and not body.gate_view.elyse_variant, "open but not committed: her Body views are still neutral")
	# --- real buttons: rule out is a toggle that changes nothing else
	var before_rows: int = gv.grid.rows().size()
	gv.rule_button("anemia").pressed.emit()
	await process_frame
	_check(gv.grid.is_ruled_out("anemia") and gv.rule_button("anemia").text == "Ruled out" and gv.grid.rows().size() == before_rows and not gv.grid.is_ruled_out("asthma"), "rule out: the toggle says Ruled out for that condition only, and no row disappears")
	# --- a wrong commit unlocks nothing; the nudge names measures, never the answer
	for wrong: String in ["asthma", "anemia", "pancreas"]:
		gv.commit_button(wrong).pressed.emit()
		await process_frame
		var msg: String = gv.result_label().text.to_lower()
		var names_one: bool = false
		for n: String in NAMES:
			names_one = names_one or msg.contains(n)
		_check(msg.contains("disagree on") and not names_one and not gs.patient.diagnosis_committed, "wrong commit %s: a measure nudge, no condition named, nothing committed" % wrong)
		_check(String(body.resolved["profile"]) == "healthy" and not body.gate_view.elyse_variant and not gs.patient.can_show_membrane_view(gs.lesson, gs.gate()), "wrong commit %s: her views stay neutral and the membrane view stays shut" % wrong)
	# --- the supported commit
	gv.commit_button("diabetes").pressed.emit()
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	_check(gs.patient.diagnosis_committed and String(body.resolved["profile"]) == "diabetes" and not bool(body.resolved["hypothetical"]), "diabetes commit: her Body views now draw her profile (not hypothetical)")
	_check(body.gate_view.elyse_variant and gs.patient.can_show_membrane_view(gs.lesson, gs.gate()), "diabetes commit: her membrane view with the locked-glucose variant is open")
	_check(_tab_text(lab).contains("Diagnosis recorded") and lab.grid_view != null, "diabetes commit: the Lab Report says so and keeps the grid")
	# --- she stays neutral again if the gate shuts
	gs.lesson.release_code = ""
	gs.lesson.projection = false
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	_check(String(body.resolved["profile"]) == "healthy" and lab.grid_view == null, "gate shut again: neutral views and no grid")
	gs.lesson.projection = false
	main.queue_free()
