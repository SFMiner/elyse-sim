extends SceneTree
## Lesson 3.3 (Phase 4 step 4): protein repair of the injured arm cell. The rule (building needs respiration, amino acids,
## and an energy release of at least repair_min_release of need at Walk, on the typical jitter-free meal), the margins
## around that threshold, the panel's controls, wording and layout, and the Repair tab's lesson gate.

const EXPECTED_CHECKS: int = 52
const BANNED_WORDS: Array[String] = ["atp", "ribosome", "ribosomes", "glycolysis", "energy transfer", "energy stored", "energy storage"]
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma", "athlete"]
const NEUTRAL: Dictionary = {"profile": "healthy", "hypothetical": false}

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _has_banned(text: String) -> bool:
	var t: String = " " + text.to_lower().replace(".", " ").replace(",", " ").replace(":", " ").replace("(", " ").replace(")", " ") + " "
	for w: String in BANNED_WORDS:
		if t.contains(" " + w + " "):
			return true
	return false


func _names_condition(text: String) -> bool:
	var t: String = text.to_lower()
	for c: String in CONDITIONS:
		if t.contains(c):
			return true
	return false


func _hyp(profile: String) -> Dictionary:
	return {"profile": profile, "hypothetical": true}


func _init() -> void:
	await process_frame
	_rule_checks()
	await _panel_checks()
	await _scene_checks()
	print("repair tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _rule_checks() -> void:
	var cfg: Dictionary = EnergyBalance.config()
	var thr: float = float(cfg["repair_min_release"])
	_check(is_equal_approx(thr, 0.55) and RepairModel.total_steps() == 8, "config: the stall threshold is 0.55 of need and a repair is 8 steps")
	# the typical meal is the model's jitter-free base: no seed, so it repeats exactly
	var a: Dictionary = EnergyBalance.evaluate_typical("diabetes", "walk")
	var b: Dictionary = EnergyBalance.evaluate_typical("diabetes", "walk")
	_check(float(a["release"]) == float(b["release"]) and bool(a["typical"]), "typical meal: no seed, so the same every time")
	# the margin: every profile at least 3 points from the threshold, and the two values the plan pins
	var margin_ok: bool = true
	var fractions: Dictionary = {}
	for p: String in ["healthy", "athlete", "asthma", "anemia", "pancreas", "diabetes"]:
		var f: float = float(EnergyBalance.evaluate_typical(p, "walk")["fraction"])
		fractions[p] = f
		margin_ok = margin_ok and absf(f - thr) >= 0.03
	_check(margin_ok, "margin: every profile is at least 3 points from the 0.55 threshold on the typical meal")
	_check(absf(float(fractions["diabetes"]) - 0.482) < 0.001 and absf(float(fractions["pancreas"]) - 0.598) < 0.001, "margin: diabetes is 0.482 and pancreas 0.598 of need (pinned)")
	_check(float(fractions["diabetes"]) < thr and float(fractions["pancreas"]) > thr and float(fractions["anemia"]) > thr and float(fractions["asthma"]) > thr, "margin: only diabetes falls below the threshold")
	# the typical meal agrees with the seeded trial Rest / Jog uses, to within the meal jitter, and names the same limiter
	var near_ok: bool = true
	for p2: String in ["healthy", "asthma", "anemia", "pancreas", "diabetes"]:
		var seeded: Dictionary = EnergyBalance.evaluate(p2, ActivityModel.SEED, "walk")
		var typ: Dictionary = EnergyBalance.evaluate_typical(p2, "walk")
		near_ok = near_ok and absf(float(seeded["fraction"]) - float(typ["fraction"])) < 0.05 and String(seeded["limiter"]) == String(typ["limiter"])
	_check(near_ok, "typical meal: within 5 points of the Rest / Jog seeded trial (seed 201) and the same limiter, for every profile")
	# steps to mend
	var steps: Dictionary = {}
	for p3: String in ["healthy", "athlete", "asthma", "anemia", "pancreas", "diabetes"]:
		steps[p3] = RepairModel.steps_to_mend(p3)
	_check(int(steps["healthy"]) == 8 and int(steps["athlete"]) == 8, "repair: a healthy body mends in the 8 steps")
	_check(int(steps["diabetes"]) == -1, "repair: a body below the threshold (diabetes) never mends")
	_check(int(steps["asthma"]) > 8 and int(steps["anemia"]) > 8 and int(steps["pancreas"]) > 8 and int(steps["pancreas"]) < RepairModel.MAX_STEPS, "repair: asthma, anemia and pancreas all mend, each slower than healthy")
	_check(int(steps["asthma"]) <= int(steps["anemia"]) and int(steps["anemia"]) <= int(steps["pancreas"]), "repair: the lower the energy release, the slower the mending")
	_check(int(steps["asthma"]) == 11 and int(steps["anemia"]) == 12 and int(steps["pancreas"]) == 42, "repair: the step counts are pinned (asthma 11, anemia 12, pancreas 42)")
	# the pancreas profile is slow because few amino acids reach the cells
	var pan: Dictionary = RepairModel.new(true).evaluate(_hyp("pancreas"))
	_check(float(pan["amino_share"]) < 0.5 and bool(pan["building"]), "repair: pancreas builds, slowly, because fewer amino acids reach the cells")
	# no respiration, no building, even with amino acids and a healthy body
	var m: RepairModel = RepairModel.new()
	m.set_input("glucose", false)
	for i: int in 5:
		m.next_step(NEUTRAL)
	_check(m.done() == 0 and m.points == 0.0 and String(m.evaluate(NEUTRAL)["reason"]) == "respiration", "rule: glucose off, so no protein is built even with amino acids present")
	var m2: RepairModel = RepairModel.new()
	m2.set_input("oxygen", false)
	m2.next_step(NEUTRAL)
	_check(m2.done() == 0 and String(m2.evaluate(NEUTRAL)["reason"]) == "respiration", "rule: oxygen off, so no protein is built")
	var m3: RepairModel = RepairModel.new()
	m3.set_input("glucose", false)
	m3.set_input("oxygen", false)
	m3.next_step(NEUTRAL)
	_check(m3.done() == 0 and not bool(m3.evaluate(NEUTRAL)["building"]), "rule: both off, so nothing is built")
	# amino acids off: no building even with energy; and the energy release itself does not change
	var m4: RepairModel = RepairModel.new()
	var with_amino: Dictionary = m4.evaluate(NEUTRAL)
	m4.set_input("amino_acid", false)
	var without: Dictionary = m4.evaluate(NEUTRAL)
	for i2: int in 5:
		m4.next_step(NEUTRAL)
	_check(m4.done() == 0 and String(without["reason"]) == "amino" and float(without["release"]) == float(with_amino["release"]), "rule: amino acids off, so no protein is built, and energy release is unchanged")
	# the stall below the threshold, whatever the switches say
	var m5: RepairModel = RepairModel.new()
	for i3: int in 20:
		m5.next_step(_hyp("diabetes"))
	_check(m5.done() == 0 and String(m5.evaluate(_hyp("diabetes"))["reason"]) == "energy", "rule: below 0.55 of need the repair stalls with all three inputs on")
	# stepping: whole steps, states, text, the end, start over, source change
	var m6: RepairModel = RepairModel.new()
	_check(m6.state() == "injured" and m6.repair_text() == "Repair: 0 of 8", "view: starts Injured, 'Repair: 0 of 8'")
	for i4: int in 3:
		m6.next_step(NEUTRAL)
	_check(m6.state() == "mending" and m6.repair_text() == "Repair: 3 of 8", "view: three steps give 'Repair: 3 of 8' and Mending")
	for i5: int in 12:
		m6.next_step(NEUTRAL)
	var taken: int = m6.steps_taken
	m6.next_step(NEUTRAL)
	_check(m6.state() == "mended" and m6.done() == 8 and m6.steps_taken == taken and m6.points == 8.0, "view: it stops at Mended, 8 of 8, and further steps change nothing")
	m6.start_over()
	_check(m6.done() == 0 and m6.steps_taken == 0 and m6.state() == "injured", "view: Start over goes back to Injured")
	m6.next_step(NEUTRAL)
	m6.select_source("elyse")
	_check(m6.points > 0.0, "view: choosing the body already chosen keeps the progress")
	m6.select_source("diabetes")
	_check(m6.points == 0.0 and m6.source == "diabetes", "view: choosing a different body starts the repair again")
	_check(not m6.select_source("athlete") and m6.source == "diabetes", "view: the athlete cannot be chosen before 3.4")
	_check(RepairModel.new(true).select_source("athlete"), "view: the athlete can be chosen from 3.4")
	_check(not m6.set_input("insulin", false), "rule: only the three named inputs are switches")
	# determinism of a whole run
	var run_a: RepairModel = RepairModel.new()
	var run_b: RepairModel = RepairModel.new()
	for i6: int in 11:
		run_a.next_step(_hyp("anemia"))
		run_b.next_step(_hyp("anemia"))
	_check(run_a.points == run_b.points and run_a.done() == run_b.done(), "determinism: the same steps give the same repair every time")
	# wording of every line the model can say
	var words_ok: bool = true
	var no_cond: bool = true
	var lines: Array[String] = [RepairPanel.NOTE, RepairModel.TYPICAL_TEXT]
	for r: String in ["respiration", "energy", "amino", ""]:
		lines.append(RepairModel.reason_text({"reason": r}))
	lines.append(RepairModel.energy_text(pan))
	lines.append(m6.repair_text())
	for st: String in RepairModel.STATE_WORDS:
		lines.append(String(RepairModel.STATE_WORDS[st]))
	for t: String in lines:
		words_ok = words_ok and not _has_banned(t)
		no_cond = no_cond and not _names_condition(t)
	_check(words_ok, "wording: no ATP, ribosome, glycolysis, 'energy transfer' or 'energy stored'")
	_check(no_cond, "leak: no repair line names a condition")
	_check(RepairModel.energy_text(pan).to_lower().contains("typical meal"), "wording: the energy line says it is for a typical meal")
	# Elyse's source follows the neutral rule: a neutral resolver gives a healthy, non-hypothetical view
	var el: Dictionary = RepairModel.new().evaluate(NEUTRAL)
	_check(String(el["who"]) == ActivityModel.NEUTRAL_TEXT and not bool(el["hypothetical"]) and not bool(el["record"]), "leak: Elyse's view is neutral healthy until her diagnosis is committed")
	var hv: Dictionary = RepairModel.new().evaluate(_hyp("diabetes"))
	_check(String(hv["who"]).begins_with("Hypothetical:") and String(hv["who"]).contains("not Elyse"), "leak: a what-if body is labelled hypothetical")


func _panel_checks() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 364)
	root.add_child(host)
	var model: RepairModel = RepairModel.new()
	var p: RepairPanel = RepairPanel.new(model, func(e: Dictionary) -> Dictionary: return NEUTRAL if String(e["mode"]) == "elyse" else {"profile": String(e["profile"]), "hypothetical": true})
	p.size = host.size
	host.add_child(p)
	await process_frame
	await process_frame
	var keys: Array[String] = []
	for n: Node in p.find_children("*", "BaseButton", true, false):
		keys.append(String((n as BaseButton).get_meta("key", "")))
	keys.sort()
	var want: Array[String] = ["in_amino_acid", "in_glucose", "in_oxygen", "pick_anemia", "pick_asthma", "pick_diabetes", "pick_elyse", "pick_healthy", "pick_pancreas", "step_again", "step_next"]
	_check(keys == want, "guard: the only controls are the six bodies, three switches, Next step and Start over")
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList", "OptionButton"]:
		banned += p.find_children("*", cls, true, false).size()
	_check(banned == 0, "guard: no sliders, entry fields, timers, drop-downs or list tools")
	var focus_ok: bool = true
	for c: Control in p.focus_targets():
		focus_ok = focus_ok and c.focus_mode == Control.FOCUS_ALL
	_check(p.focus_targets().size() == 11 and focus_ok, "keyboard: all eleven controls take focus")
	_check(p.repair_label().text == "Repair: 0 of 8 (injured)", "panel: starts at 'Repair: 0 of 8 (injured)'")
	for i: int in 8:
		p.next_button().pressed.emit()
	_check(p.repair_label().text == "Repair: 8 of 8 (mended)" and p.next_button().disabled, "panel: eight presses of Next step give 'Repair: 8 of 8 (mended)' and switch Next step off")
	p.again_button().pressed.emit()
	p.input_button("glucose").pressed.emit()
	p.next_button().pressed.emit()
	_check(p.repair_label().text == "Repair: 0 of 8 (injured)" and p.reason_label().text == RepairModel.reason_text({"reason": "respiration"}) and p.input_button("glucose").text == "Glucose: off", "panel: with glucose off nothing is built and the reason is given in words")
	p.input_button("glucose").pressed.emit()
	p.pick_button("diabetes").pressed.emit()
	p.next_button().pressed.emit()
	_check(p.repair_label().text == "Repair: 0 of 8 (injured)" and p.reason_label().text == RepairModel.reason_text({"reason": "energy"}) and p.who_label().text.begins_with("Hypothetical:"), "panel: the diabetes what-if stalls, says why, and is labelled hypothetical")
	_check(p.pick_button("diabetes").text.ends_with("(selected)") and not p.pick_button("healthy").text.ends_with("(selected)"), "panel: the chosen body says (selected)")
	p.pick_button("elyse").pressed.emit()
	for height: int in [364, 470]:
		host.size = Vector2(1180, height)
		p.size = host.size
		p.pick_button("healthy").pressed.emit()
		for i2: int in 4:
			p.next_button().pressed.emit()
		await process_frame
		await process_frame
		var tag: String = "%d px" % height
		var bounds: Rect2 = Rect2(Vector2.ZERO, host.size)
		var inside: bool = true
		for n2: Node in p.find_children("*", "Control", true, false):
			var c2: Control = n2 as Control
			if c2.is_visible_in_tree() and c2.get_global_rect().size.x > 0.0:
				inside = inside and bounds.grow(0.5).encloses(c2.get_global_rect())
		_check(inside, "%s: every control fits inside the frame" % tag)
		var targets: Array[Control] = p.focus_targets()
		var big: bool = true
		var apart: bool = true
		for i3: int in targets.size():
			var r: Rect2 = targets[i3].get_global_rect()
			big = big and r.size.y >= 44.0 and r.size.x >= 44.0
			for j3: int in range(i3 + 1, targets.size()):
				apart = apart and not r.intersects(targets[j3].get_global_rect())
		_check(big and apart, "%s: buttons at least 44 px and not overlapping" % tag)
		var whole: bool = true
		for l: Label in [p.repair_label(), p.reason_label(), p.energy_label(), p.who_label()]:
			whole = whole and l.size.y + 0.5 >= l.get_minimum_size().y and l.get_line_count() == l.get_visible_line_count()
		_check(whole, "%s: the repair, reason, energy and who lines are whole (no cut-off lines)" % tag)
	host.queue_free()
	await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("3_2")
	await process_frame
	await process_frame
	var tab: Node = main.find_child("Repair", true, false)
	var tabs: TabContainer = tab.get_parent() as TabContainer
	_check(tab.panel == null and tabs.is_tab_hidden(tab.get_index()), "scene: no repair panel, and the Repair tab is hidden, at Lesson 3.2")
	var lessons: LessonProfile = LessonProfile.load_from()
	var rule_ok: bool = true
	var counts: Dictionary = {}
	for lid: String in ["1_2", "2_1", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]:
		gs.set_lesson(lid)
		await process_frame
		lessons.set_lesson(lid)
		rule_ok = rule_ok and (not tabs.is_tab_hidden(tab.get_index())) == lessons.has_feature("protein_repair")
		counts[lid] = (tab.panel != null)
	_check(rule_ok and counts["3_2"] == false and counts["3_3"] == true and counts["sandbox"] == true and counts["2_7"] == false, "scene: the Repair tab and panel exist from Lesson 3.3 and in the sandbox, and not before")
	gs.set_lesson("3_3")
	await process_frame
	await process_frame
	tab = main.find_child("Repair", true, false)
	tabs.current_tab = tab.get_index()
	await process_frame
	await process_frame
	var panel: RepairPanel = tab.panel
	_check(tabs.get_tab_title(tab.get_index()) == "Repair" and panel.is_visible_in_tree() and panel.model.available_sources().size() == 6, "scene: Lesson 3.3 shows the Repair tab with no athlete")
	_check(String(panel.last["profile"]) == "healthy" and not bool(panel.last["hypothetical"]) and panel.who_label().text == ActivityModel.NEUTRAL_TEXT, "leak: Elyse's repair view is neutral healthy before the diagnosis is committed")
	var holder: Control = tab
	var inside: bool = true
	for n: Node in panel.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
			inside = inside and holder.get_global_rect().grow(0.5).encloses(c.get_global_rect())
	_check(inside and holder.size.y <= 400.0, "scene: every control of the panel is inside the real tab (%.0f px tall)" % holder.size.y)
	var head: Control = tabs
	_check(head.get_combined_minimum_size().x <= 1180.0, "scene: six tabs fit 1180 px wide (%.0f)" % head.get_combined_minimum_size().x)
	main.queue_free()
