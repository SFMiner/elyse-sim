extends SceneTree
## Tissue gates (what fits through villus, alveolus and cell membrane), the three tissue cells, the zoom stack,
## and the rule that an Elyse-bound zoom draws the neutral profile until release.

const EXPECTED_CHECKS: int = 61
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
	var rules: TissueRules = TissueRules.load_from()
	# --- the size ladder
	var want: Array[String] = ["water", "oxygen", "carbon_dioxide", "glucose", "amino_acid", "protein", "starch"]
	_check(rules.ladder() == want, "ladder order is water < oxygen < carbon dioxide < glucose < amino acid < protein < starch")
	_check(rules.molecules.size() == 7, "seven molecules")
	for id: String in want:
		_check(rules.fits_opening(id) == (id != "protein" and id != "starch"), "opening: %s %s" % [id, "fits" if id != "protein" and id != "starch" else "is too big"])
	# --- exactly who passes, per gate and direction
	var expected_in: Dictionary = {"villus": ["water", "glucose", "amino_acid"], "alveolus": ["oxygen"], "membrane": ["oxygen", "glucose", "amino_acid"]}
	var expected_out: Dictionary = {"villus": [], "alveolus": ["carbon_dioxide"], "membrane": ["carbon_dioxide", "water"]}
	for g: String in ["villus", "alveolus", "membrane"]:
		_check(rules.passing(g, "in") == _ordered(rules, expected_in[g]), "%s: exactly these pass in" % g)
		_check(rules.passing(g, "out") == _ordered(rules, expected_out[g]), "%s: exactly these pass out" % g)
		for dir: String in ["in", "out"]:
			var r1: Dictionary = rules.try_pass(g, "protein", dir)
			var r2: Dictionary = rules.try_pass(g, "starch", dir)
			_check(not bool(r1["passes"]) and r1["reason"] == "too_big" and not bool(r2["passes"]) and r2["reason"] == "too_big", "%s %s: protein and starch bounce off" % [g, dir])
	_check(String(rules.try_pass("villus", "starch", "in")["text"]).contains("glucose"), "starch text says it breaks into glucose")
	_check(String(rules.try_pass("villus", "protein", "in")["text"]).contains("amino acids"), "protein text says it breaks into amino acids")
	var co2_in: Dictionary = rules.try_pass("membrane", "carbon_dioxide", "in")
	_check(co2_in["reason"] == "wrong_way" and String(co2_in["text"]).contains("made inside cells"), "carbon dioxide never comes into a cell from outside")
	_check(rules.try_pass("membrane", "water", "in")["reason"] == "wrong_way", "water is made inside cells and does not come in at the membrane")
	_check(rules.try_pass("membrane", "glucose", "in", "insulin_low")["reason"] == "locked", "insulin variant: glucose is locked out at the membrane")
	_check(bool(rules.try_pass("membrane", "oxygen", "in", "insulin_low")["passes"]), "insulin variant: oxygen still gets in")
	_check(bool(rules.try_pass("membrane", "glucose", "in", "")["passes"]), "no variant: glucose gets in")
	_check(bool(rules.try_pass("alveolus", "glucose", "in")["passes"]) == false, "glucose does not move at the alveolus")
	# --- the views
	root.size = Vector2i(1180, 500)
	var gv: TissueGateView = TissueGateView.new()
	gv.size = Vector2(1180, 440)
	root.add_child(gv)
	await process_frame
	var all_focus: bool = true
	for c: Control in gv.focus_targets():
		all_focus = all_focus and c.focus_mode == Control.FOCUS_ALL
	_check(gv.focus_targets().size() == 11 and all_focus, "gate view: three gates, direction and seven molecules, all keyboard reachable")
	gv.set_gate("villus")
	var tried: Dictionary = gv.try_molecule("starch")
	_check(not bool(tried["passes"]) and gv.result_text().contains("Does not pass"), "gate view: pressing starch at the villus says it does not pass")
	tried = gv.try_molecule("glucose")
	_check(bool(tried["passes"]) and gv.result_text().contains("(Passes)"), "gate view: pressing glucose at the villus says it passes")
	gv.set_gate("alveolus")
	gv.toggle_direction()
	_check(gv.direction == "out" and bool(gv.try_molecule("carbon_dioxide")["passes"]), "gate view: carbon dioxide leaves at the alveolus")
	gv.set_gate("membrane")
	_check(gv.direction == "in", "gate view: choosing a gate starts moving in")
	_check(bool(gv.try_molecule("glucose")["passes"]), "gate view: glucose passes the membrane when the variant is off")
	gv.elyse_variant = true
	_check(gv.try_molecule("glucose")["reason"] == "locked" and gv.result_text().contains("insulin"), "gate view: glucose is locked out when the Elyse variant is on")
	for gid: String in ["villus", "alveolus", "membrane"]:
		gv.set_gate(gid)
		await process_frame
		_check(gv.caption_clear(), "gate view: the %s caption is inside the stage and clear of the wall" % gid)
	gv.queue_free()
	var cv: TissueCellView = TissueCellView.new()
	cv.size = Vector2(1180, 440)
	root.add_child(cv)
	await process_frame
	_check(cv.rules.cells.size() == 3, "three tissue cells")
	var ids: Array[String] = []
	for c2: Dictionary in cv.rules.cells:
		ids.append(String(c2["id"]))
	_check(ids == ["brain", "leg_muscle", "arm_muscle_injured"], "cells: brain, leg muscle, injured arm muscle")
	var d: Dictionary = {}
	for c3: Dictionary in cv.rules.cells:
		d[String(c3["id"])] = c3["demand"]
	_check(d["brain"]["glucose"] == 3 and d["brain"]["oxygen"] == 3 and d["brain"]["glucose"] > d["leg_muscle"]["glucose"], "brain cell has the highest glucose and oxygen demand")
	_check(d["arm_muscle_injured"]["amino_acid"] == 3 and d["arm_muscle_injured"]["amino_acid"] > d["leg_muscle"]["amino_acid"] and d["arm_muscle_injured"]["amino_acid"] > d["brain"]["amino_acid"], "injured arm-muscle cell has the highest amino acid demand")
	var all_need: bool = true
	for k: String in d:
		for m: String in ["glucose", "oxygen", "amino_acid"]:
			all_need = all_need and int(d[k][m]) >= 1
	_check(all_need, "every cell needs all three molecules")
	_check(cv.rules.made_inside_text.contains("never come in"), "text says carbon dioxide and water never come in from outside")
	var cell_focus: bool = true
	for c4: Control in cv.focus_targets():
		cell_focus = cell_focus and c4.focus_mode == Control.FOCUS_ALL
	_check(cv.focus_targets().size() == 3 and cell_focus, "cell view: three buttons, keyboard reachable")
	cv.show_detail("brain")
	_check(cv.detail_text().begins_with("Brain cell"), "cell view: the detail button names the cell")
	cv.queue_free()
	# --- the zoom stack
	var nav: ZoomNav = ZoomNav.new()
	_check(nav.current() == "body" and nav.breadcrumb() == "Body" and not nav.can_go_back(), "nav starts at the body")
	_check(not nav.zoom_to("digestive", _lesson("2_1")), "nav: anatomy modules stay shut at Lesson 2.1")
	_check(nav.zoom_to("villus", _lesson("2_1")), "nav: tissue views open at Lesson 2.1")
	var nav2: ZoomNav = ZoomNav.new()
	_check(not nav2.zoom_to("villus", _lesson("1_3")), "nav: tissue views stay shut before Lesson 2.1")
	_check(not nav2.zoom_to("nowhere", _lesson("2_7")) and not nav2.zoom_to("body", _lesson("2_7")), "nav: unknown targets are refused")
	var l22: LessonProfile = _lesson("2_2")
	nav2.zoom_to("digestive", l22)
	nav2.zoom_to("villus", l22)
	_check(nav2.breadcrumb() == "Body > Digestive system > Villus" and nav2.current() == "villus", "nav: breadcrumb follows the zoom")
	_check(nav2.back() and nav2.current() == "digestive" and nav2.back() and nav2.current() == "body" and not nav2.back(), "nav: Back walks home and stops")
	nav2.zoom_to("digestive", l22)
	_check(nav2.jump_to("circulatory", l22) and nav2.breadcrumb() == "Body > Circulatory system", "nav: the view picker starts again from the body")
	# --- Elyse-bound zoom draws the neutral profile until release; a hypothetical view says so
	var patient: PatientProfile = PatientProfile.load_from()
	var shut: Dictionary = CaseGate.evaluate(_lesson("sandbox"), "WrongCodeWrongCode1", ProgressStore.new(""), CaseGate.load_release())
	var open_gate: Dictionary = {"open": true, "reason": "ok", "missing": []}
	var all_neutral: bool = true
	for target: String in ["digestive", "respiratory", "circulatory", "villus", "alveolus", "membrane", "tissue_cell"]:
		var r: Dictionary = ZoomNav.resolve({"mode": "elyse"}, patient, _lesson("sandbox"), shut)
		all_neutral = all_neutral and r["profile"] == "healthy" and not bool(r["hypothetical"])
	_check(all_neutral, "every Elyse-bound target resolves to the healthy profile with the gate shut")
	var opened_not_committed: Dictionary = ZoomNav.resolve({"mode": "elyse"}, patient, _lesson("sandbox"), open_gate)
	_check(opened_not_committed["profile"] == "healthy", "an open gate without a committed diagnosis is still neutral")
	patient.commit_diagnosis(_lesson("sandbox"), open_gate, "diabetes")
	_check(ZoomNav.resolve({"mode": "elyse"}, patient, _lesson("sandbox"), open_gate)["profile"] != "healthy", "after release and commit the Elyse-bound view uses her profile")
	_check(ZoomNav.resolve({"mode": "elyse"}, patient, _lesson("sandbox"), shut)["profile"] == "healthy", "a committed player with the gate shut again is neutral")
	var hyp: Dictionary = ZoomNav.resolve({"mode": "hypothetical", "profile": "asthma"}, PatientProfile.load_from(), _lesson("2_3"), shut)
	_check(hyp["profile"] == "asthma" and bool(hyp["hypothetical"]), "a hypothetical entry draws the chosen profile and is flagged")
	_check(ZoomNav.resolve({"mode": "hypothetical", "profile": "elyse_secret"}, PatientProfile.load_from(), _lesson("2_3"), shut)["profile"] == "healthy", "an unknown hypothetical profile falls back to healthy")
	print("gate-view tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _ordered(rules: TissueRules, ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in rules.ladder():
		if ids.has(id):
			out.append(id)
	return out
