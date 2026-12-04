extends SceneTree
## Lesson 2.6 "Guess the profile": fixed seeded case lists per hint tier, what each tier shows, athlete held back
## until 3.4, Elyse never a case, wrong and right answers, the real panel and buttons, layout at both frame heights.

const EXPECTED_CHECKS: int = 51
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _lesson(id: String, tier: String = "green") -> LessonProfile:
	var lp: LessonProfile = LessonProfile.load_from()
	lp.set_lesson(id)
	lp.set_hint_tier(tier)
	return lp


func _init() -> void:
	await process_frame
	_model_checks()
	await _panel_checks()
	await _scene_checks()
	print("guess tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _model_checks() -> void:
	# determinism: a fresh session starts at position 0; two sessions with the same settings agree
	for tier: String in ["green", "blue", "purple"]:
		var a: GuessModel = GuessModel.new(tier, _lesson("2_6", tier))
		var b: GuessModel = GuessModel.new(tier, _lesson("2_6", tier))
		_check(a.position == 0 and a.hidden() == (GuessModel.LISTS[tier] as Array)[0], "%s: a fresh session starts at list position 0" % tier)
		var seq_a: Array[String] = []
		var seq_b: Array[String] = []
		for i: int in GuessModel.SEEDS.size():
			seq_a.append(a.hidden())
			seq_b.append(b.hidden())
			a.check(a.hidden())
			b.check(b.hidden())
		_check(seq_a == seq_b and seq_a == a.case_list(), "%s: two sessions walk the same list in the same order" % tier)
		_check(a.evidence_rows() == b.evidence_rows(), "%s: the same position shows the same evidence" % tier)
	# which profiles each tier can ever hold or offer
	var conds: bool = true
	for id: String in GuessModel.CONDITIONS:
		conds = conds and (GuessModel.LISTS["green"] as Array).has(id) and (GuessModel.LISTS["blue"] as Array).has(id)
	_check(conds, "green and blue lists cover all four possible conditions")
	var bad: bool = false
	for tier: String in ["green", "blue"]:
		for id: Variant in GuessModel.LISTS[tier]:
			bad = bad or not GuessModel.CONDITIONS.has(String(id))
		bad = bad or GuessModel.new(tier, _lesson("2_6", tier)).candidates() != GuessModel.CONDITIONS
	_check(not bad, "green and blue hold only the four conditions and offer only them")
	var pm: GuessModel = GuessModel.new("purple", _lesson("2_6", "purple"))
	_check((GuessModel.LISTS["purple"] as Array).has("slow_circulation") and pm.candidates().has("slow_circulation"), "purple holds and offers slow circulation")
	# athlete: not reachable anywhere before 3.4
	var early: bool = false
	for lid: String in ["2_6", "2_7", "3_1", "3_3"]:
		for tier: String in ["green", "blue", "purple"]:
			var m: GuessModel = GuessModel.new(tier, _lesson(lid, tier))
			early = early or m.case_list().has("athlete") or m.candidates().has("athlete")
	_check(not early, "athlete is not a case or a choice in any tier before Lesson 3.4")
	var late_ok: bool = true
	for lid: String in ["3_4", "3_5", "sandbox"]:
		var p: GuessModel = GuessModel.new("purple", _lesson(lid, "purple"))
		late_ok = late_ok and p.case_list().has("athlete") and p.candidates().has("athlete")
		for tier: String in ["green", "blue"]:
			var g: GuessModel = GuessModel.new(tier, _lesson(lid, tier))
			late_ok = late_ok and not g.case_list().has("athlete") and not g.candidates().has("athlete")
	_check(late_ok, "athlete joins Purple only, from 3.4 and in the sandbox; Green and Blue never hold it")
	# tiers decide what is shown
	var g1: GuessModel = GuessModel.new("green", _lesson("2_6"))
	var b1: GuessModel = GuessModel.new("blue", _lesson("2_6", "blue"))
	var p1: GuessModel = GuessModel.new("purple", _lesson("2_6", "purple"))
	_check(String(g1.evidence_rows()[0]["tag"]) != "" and String(b1.evidence_rows()[0]["tag"]) != "" and String(p1.evidence_rows()[0]["tag"]) == "", "tags: Green and Blue show matches/below, Purple does not")
	_check(g1.hint_lines().size() >= 1 and String(g1.hint_lines()[0]).contains("first low at"), "green: follows the pathway (first low point in words)")
	var bl: Array[String] = b1.hint_lines()
	_check(bl.size() == 3 and String(bl[0]).begins_with("Glucose:") and String(bl[2]).begins_with("Oxygen:") and String(bl[0]).contains("broken down"), "blue: breakdown and delivery counts for glucose, amino acids and oxygen")
	_check(p1.hint_lines().is_empty(), "purple: no extra lines")
	var green_text: String = " ".join(PackedStringArray(g1.hint_lines())).to_lower()
	var names_answer: bool = false
	for tier: String in ["green", "blue", "purple"]:
		var tm: GuessModel = GuessModel.new(tier, _lesson("2_6", tier))
		for i: int in 8:
			var blob: String = (" ".join(PackedStringArray(tm.hint_lines())) + " " + str(tm.evidence_rows())).to_lower()
			for pid: String in ["diabetes", "anemia", "pancreas", "asthma", "athlete", "slow circulation", "elyse"]:
				names_answer = names_answer or blob.contains(pid)
			tm.check(tm.hidden())
	_check(not names_answer and green_text != "", "no tier's evidence text ever names a profile or Elyse")
	# right and wrong answers
	var gm: GuessModel = GuessModel.new("green", _lesson("2_6"))
	var first: String = gm.hidden()
	var wrong: String = "diabetes" if first != "diabetes" else "anemia"
	var r1: Dictionary = gm.check(wrong)
	_check(not bool(r1["correct"]) and gm.hidden() == first and gm.solved == 0, "wrong answer: the case stays and nothing advances")
	var low_text: String = String(r1["text"]).to_lower()
	var leaks: bool = false
	for pid2: String in ["diabetes", "anemia", "pancreas", "asthma"]:
		leaks = leaks or low_text.contains(pid2)
	_check(not leaks and low_text.contains("look again at"), "wrong answer: a neutral nudge that names a measure, never a profile")
	_check(not bool(gm.check("")["correct"]) and gm.check("")["text"] == "Pick a profile first." and gm.position == 0, "no pick: asks for one")
	_check(not bool(gm.check("athlete")["correct"]) and gm.position == 0, "a profile not on offer is refused")
	var r2: Dictionary = gm.check(first)
	_check(bool(r2["correct"]) and gm.position == 1 and gm.solved == 1, "right answer: moves to the next case")
	# the nudge points at a measure that really differs, for every wrong pairing
	var all_name_measure: bool = true
	for h: String in GuessModel.CONDITIONS:
		for gs: String in GuessModel.CONDITIONS:
			if h == gs:
				continue
			var t: GuessModel = GuessModel.new("green", _lesson("2_6"))
			t.position = (GuessModel.LISTS["green"] as Array).find(h)
			all_name_measure = all_name_measure and String(t.check(gs)["text"]).to_lower().contains("look again at")
	_check(all_name_measure, "every wrong pairing of two conditions gets a measure-specific nudge")
	# Elyse is never a case: the guess code has no route to her data
	var clean: bool = true
	for path: String in ["res://scripts/model/guess_model.gd", "res://scripts/ui/guess_panel.gd"]:
		var src: String = FileAccess.get_file_as_string(path).to_lower()
		for tok: String in ["patientprofile", "case_elyse", "gamestate", "lab_report"]:
			clean = clean and not src.contains(tok)
	_check(clean, "guess model and panel never touch PatientProfile, case data, the lab report or GameState")


func _panel_checks() -> void:
	for height: int in [364, 470]:
		for tier: String in ["green", "blue", "purple"]:
			var host: Control = Control.new()
			host.size = Vector2(1180, height)
			root.add_child(host)
			var panel: GuessPanel = GuessPanel.new(GuessModel.new(tier, _lesson("3_4", tier)))
			panel.size = host.size
			host.add_child(panel)
			await process_frame
			await process_frame
			var tag: String = "%s at %d px" % [tier, height]
			var bounds: Rect2 = Rect2(Vector2.ZERO, host.size)
			var ok_in: bool = true
			var whole: bool = true
			var labels: Array[Label] = panel.text_labels()
			for l: Label in labels:
				if l.text == "":
					continue
				ok_in = ok_in and bounds.encloses(l.get_global_rect())
				whole = whole and l.get_line_count() == l.get_visible_line_count()
			_check(ok_in and whole, "%s: every text line is whole and inside the frame" % tag)
			var btn_ok: bool = true
			for c: Control in panel.focus_targets():
				btn_ok = btn_ok and bounds.encloses(c.get_global_rect()) and c.size.y >= 44.0 and c.focus_mode == Control.FOCUS_ALL
			var apart: bool = true
			var f: Array[Control] = panel.focus_targets()
			for i: int in f.size():
				for j: int in range(i + 1, f.size()):
					apart = apart and not f[i].get_global_rect().intersects(f[j].get_global_rect())
			_check(btn_ok and apart, "%s: choices and Check are at least 44 px, inside the frame, not overlapping, keyboard reachable" % tag)
			var result_ok: bool = bounds.encloses(panel.get_global_rect())
			_check(result_ok, "%s: the whole panel fits the frame" % tag)
			host.queue_free()
			await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	gs.patient = PatientProfile.load_from()
	gs.lesson.release_code = ""
	gs.lesson.projection = false
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("2_5")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	_check(body.guess_panel == null, "scene: no Guess section before Lesson 2.6")
	gs.lesson.set_hint_tier("blue")
	gs.set_lesson("2_6")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	tabs.current_tab = body.get_index()
	var panel: GuessPanel = body.guess_panel
	_check(panel != null and panel.model.tier == "blue", "scene: Guess appears at 2.6 and uses the hint tier from the class setting")
	body.jump("guess")
	await process_frame
	await process_frame
	_check(panel.visible and body.nav.breadcrumb() == "Body > Guess the profile", "scene: the Guess button opens the panel")
	var others: Array[String] = []
	for n: Node in panel.find_children("*", "BaseButton", true, false):
		var bb: BaseButton = n as BaseButton
		if not (bb.has_meta("key") and String(bb.get_meta("key")).begins_with("pick_")):
			others.append((bb as Button).text)
	_check(others == ["Check"], "guard: the only button besides the profile choices is Check (%s)" % str(others))
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList"]:
		banned += panel.find_children("*", cls, true, false).size()
	_check(banned == 0, "guard: no sliders, entry fields, timers or list tools")
	# play the real buttons through the whole blue list: one wrong first, then the right answer each time
	var list: Array[String] = panel.model.case_list()
	var played: Array[String] = []
	var advanced: bool = true
	for i: int in list.size():
		var hidden: String = panel.model.hidden()
		played.append(hidden)
		var wrong: String = "diabetes" if hidden != "diabetes" else "anemia"
		panel.pick_button(wrong).pressed.emit()
		panel.check_button().pressed.emit()
		advanced = advanced and panel.model.hidden() == hidden and panel.result_text().contains("Look again")
		panel.pick_button(hidden).pressed.emit()
		var only_one: bool = true
		for id: String in panel.model.candidates():
			only_one = only_one and panel.pick_button(id).text.ends_with("(selected)") == (id == hidden)
		advanced = advanced and only_one
		panel.check_button().pressed.emit()
		advanced = advanced and panel.result_text().begins_with("Yes")
	_check(played == list and advanced, "scene: real presses walk the whole fixed list; a wrong answer keeps the case, a right one moves on, the pick says (selected)")
	_check(not bool(gs.gate()["open"]) and gs.progress.compare_runs.is_empty(), "scene: guessing never opens Elyse's results or earns a comparison run")
	main.queue_free()
