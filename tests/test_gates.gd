extends SceneTree
## Tissue gates (what fits through villus, alveolus and cell membrane), the three tissue cells, the zoom stack,
## and the rule that an Elyse-bound zoom draws the neutral profile until release.

const EXPECTED_CHECKS: int = 62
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
	# --- fit (size only) and direction (where there is more) are separate questions
	var moving_want: Dictionary = {
		"villus": ["water", "glucose", "amino_acid"],
		"alveolus": ["oxygen", "carbon_dioxide"],
		"membrane": ["water", "oxygen", "carbon_dioxide", "glucose", "amino_acid"],
	}
	for g: String in ["villus", "alveolus", "membrane"]:
		_check(rules.moving(g) == _ordered(rules, moving_want[g]), "%s: exactly these molecules move across" % g)
		var r1: Dictionary = rules.try_pass(g, "protein")
		var r2: Dictionary = rules.try_pass(g, "starch")
		_check(not bool(r1["passes"]) and r1["reason"] == "too_big" and not bool(r2["passes"]) and r2["reason"] == "too_big", "%s: protein and starch bounce off" % g)
	# no molecule under the opening limit is ever "Does not pass" because of direction, at any gate
	var refused: Array[String] = []
	var arrow_missing: Array[String] = []
	var no_reason: Array[String] = []
	for g: String in ["villus", "alveolus", "membrane"]:
		for id: String in rules.ladder():
			var r: Dictionary = rules.try_pass(g, id)
			if rules.fits_opening(id):
				if not bool(r["passes"]) or r["reason"] == "wrong_way":
					refused.append("%s/%s" % [g, id])
				if int((rules.gates[g]["moves"] as Dictionary).get(id, {"to": -1})["to"]) >= 0 and (int(r["to"]) < 0 or int(r["from"]) != 1 - int(r["to"])):
					arrow_missing.append("%s/%s" % [g, id])
				# every gas and water result at a gas or water gate names a direction and gives "more ... than" as the reason
				var is_diffusing: bool = (id == "oxygen" or id == "carbon_dioxide" or (id == "water" and g == "membrane")) and (rules.gates[g]["moves"] as Dictionary).has(id)
				if is_diffusing:
					var t: String = String(r["text"])
					if String(r["cause"]) != "diffusion" or not (t.contains(" more ") and t.contains(" than ")):
						no_reason.append("%s/%s" % [g, id])
	_check(refused.is_empty(), "no molecule that fits is refused at any gate %s" % str(refused))
	_check(arrow_missing.is_empty(), "every moving molecule has a direction (to and from are opposite sides) %s" % str(arrow_missing))
	_check(no_reason.is_empty(), "every gas and water result says 'more ... than' as its reason %s" % str(no_reason))
	var ox: Dictionary = rules.try_pass("alveolus", "oxygen")
	var cd: Dictionary = rules.try_pass("alveolus", "carbon_dioxide")
	_check(int(ox["to"]) == 1 and int(cd["to"]) == 0 and int(ox["to"]) != int(cd["to"]), "alveolus: oxygen and carbon dioxide move in opposite directions")
	_check(String(ox["text"]).contains("more oxygen in the air") and String(cd["text"]).contains("more carbon dioxide in the blood"), "alveolus: each says which side has more")
	var mem_ok: bool = int(rules.try_pass("membrane", "oxygen")["to"]) == 1 and int(rules.try_pass("membrane", "carbon_dioxide")["to"]) == 0 and int(rules.try_pass("membrane", "water")["to"]) == 0
	_check(mem_ok, "membrane: oxygen goes in; carbon dioxide and water go out")
	_check(int(rules.try_pass("villus", "glucose")["to"]) == 1 and String(rules.try_pass("villus", "glucose")["cause"]) == "" and not String(rules.try_pass("villus", "glucose")["text"]).contains(" more "), "villus: nutrients pass into the blood, with no concentration claim")
	_check(String(rules.try_pass("villus", "starch")["text"]).contains("glucose"), "starch text says it breaks into glucose")
	_check(String(rules.try_pass("villus", "protein")["text"]).contains("amino acids"), "protein text says it breaks into amino acids")
	_check(rules.try_pass("membrane", "glucose", "insulin_low")["reason"] == "locked", "insulin variant: glucose is locked out at the membrane")
	_check(bool(rules.try_pass("membrane", "oxygen", "insulin_low")["passes"]), "insulin variant: oxygen still gets in")
	_check(bool(rules.try_pass("membrane", "glucose", "")["passes"]), "no variant: glucose gets in")
	var about_diff: int = 0
	for g: String in ["villus", "alveolus", "membrane"]:
		about_diff += String(rules.gates[g]["about"]).to_lower().count("diffusion")
	_check(about_diff == 2 and String(rules.gates["alveolus"]["about"]).contains("diffusion") and String(rules.gates["membrane"]["about"]).contains("diffusion"), "'diffusion' is named once in the alveolus about line and once in the membrane's")
	# --- the views
	root.size = Vector2i(1180, 500)
	var gv: TissueGateView = TissueGateView.new()
	gv.size = Vector2(1180, 440)
	root.add_child(gv)
	await process_frame
	var all_focus: bool = true
	for c: Control in gv.focus_targets():
		all_focus = all_focus and c.focus_mode == Control.FOCUS_ALL
	_check(gv.focus_targets().size() == 10 and all_focus, "gate view: three gates and seven molecules, all keyboard reachable")
	gv.set_gate("villus")
	var tried: Dictionary = gv.try_molecule("starch")
	_check(not bool(tried["passes"]) and gv.result_text().contains("Does not pass"), "gate view: pressing starch at the villus says it does not pass")
	tried = gv.try_molecule("glucose")
	_check(bool(tried["passes"]) and gv.result_text().contains("(Passes)"), "gate view: pressing glucose at the villus says it passes")
	gv.set_gate("alveolus")
	var co2: Dictionary = gv.try_molecule("carbon_dioxide")
	_check(bool(co2["passes"]) and gv.result_text().contains("spreads out into the air") and not gv.result_text().contains("Does not pass"), "gate view: carbon dioxide spreads out into the air at the alveolus")
	gv.set_gate("membrane")
	_check(bool(gv.try_molecule("glucose")["passes"]), "gate view: glucose passes the membrane when the variant is off")
	gv.elyse_variant = true
	_check(gv.try_molecule("glucose")["reason"] == "locked" and gv.result_text().contains("insulin"), "gate view: glucose is locked out when the Elyse variant is on")
	for gid: String in ["villus", "alveolus", "membrane"]:
		gv.set_gate(gid)
		await process_frame
		_check(gv.caption_clear(), "gate view: the %s caption is inside the stage and clear of the wall" % gid)
	# the stage: an arrow for every molecule that fits and moves, pointing the way the rules give; no vague side names
	gv.elyse_variant = false
	var stage: Control = gv.get("_stage") as Control
	var bad_arrow: Array[String] = []
	var bad_labels: Array[String] = []
	for gid2: String in ["villus", "alveolus", "membrane"]:
		for win_w: float in [440.0, 760.0, 1180.0]:
			# the stage is as wide as the window is in base px, and drawn at the real UI scale (FrameFit), never smaller
			var ui_scale: float = FrameFit.view_scale(Vector2(win_w, 500.0), 1.0)
			gv.set_gate(gid2)
			stage.size = Vector2(floorf(win_w / ui_scale), 140.0)
			var rects: Array[Rect2] = stage.call("label_rects")
			var wall_x: float = stage.size.x * 0.5 - 14.0
			var lay: Array = stage.call("_label_layouts")
			var gap_screen: float = minf(wall_x - rects[0].end.x, rects[1].position.x - (wall_x + 28.0)) * ui_scale
			var need_gap: float = 6.0 if win_w <= 440.0 else 8.0
			var smallest: float = minf(float(lay[0]["size"]), float(lay[1]["size"])) * ui_scale
			if not stage.call("labels_clear") or gap_screen < need_gap or smallest < 11.0:
				bad_labels.append("%s@%d (gap %.1f screen px, text %.1f screen px)" % [gid2, int(win_w), gap_screen, smallest])
		for mid: String in rules.ladder():
			gv.try_molecule(mid)
			var arr: Dictionary = stage.call("arrow")
			var want_to: int = int((rules.gates[gid2]["moves"] as Dictionary).get(mid, {"to": -1})["to"])
			if want_to >= 0 and rules.fits_opening(mid):
				var dir_ok: bool = not arr.is_empty() and ((arr["to"] as Vector2).x > (arr["from"] as Vector2).x) == (want_to == 1)
				if not dir_ok:
					bad_arrow.append("%s/%s" % [gid2, mid])
			elif not arr.is_empty():
				bad_arrow.append("%s/%s has an arrow it should not have" % [gid2, mid])
		for side: String in rules.gates[gid2]["sides"]:
			if side.to_lower().contains("other side") or side == "Inside" or side == "Outside":
				bad_labels.append("%s: '%s'" % [gid2, side])
	_check(bad_arrow.is_empty(), "stage: every fitting molecule that moves has an arrow in the direction the rules give %s" % str(bad_arrow))
	_check(bad_labels.is_empty(), "stage: side names are real places, never 'Other side', and fit the stage at 440, 760 and 1180 wide %s" % str(bad_labels))
	gv.set_gate("alveolus")
	gv.try_molecule("oxygen")
	var ox_arrow: Dictionary = stage.call("arrow")
	gv.try_molecule("carbon_dioxide")
	var co_arrow: Dictionary = stage.call("arrow")
	_check(not ox_arrow.is_empty() and not co_arrow.is_empty() and ((ox_arrow["to"] as Vector2).x > (ox_arrow["from"] as Vector2).x) != ((co_arrow["to"] as Vector2).x > (co_arrow["from"] as Vector2).x), "stage: at the alveolus the oxygen and carbon dioxide arrows point opposite ways")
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
	_check(cv.rules.made_inside_text.contains("more of them inside") and not cv.rules.made_inside_text.contains("never"), "text says the cell makes carbon dioxide and water, so there is more inside and they spread out")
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
