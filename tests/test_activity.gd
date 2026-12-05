extends SceneTree
## Lesson 3.1 (Phase 4 step 2): the Rest / Jog model and panel, the heart and breath gauges, the cell "remove an input"
## switches, Elyse's neutral and record-at-diagnosis views, the Patient-side button, layout at both Body-tab heights.

const EXPECTED_CHECKS: int = 76
const FIXTURE_CODE: String = "ActivityFixture1234"
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma", "pancreas injury"]
const BANNED_WORDS: Array[String] = ["atp", "ribosome", "glycolysis", "energy transfer", "energy stored", "energy storage"]
const PROFILES: Array[String] = ["healthy", "athlete", "anemia", "asthma", "diabetes", "pancreas"]

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _resolved(profile: String, hyp: bool = true) -> Dictionary:
	return {"profile": profile, "hypothetical": hyp}


func _names_condition(text: String) -> bool:
	var t: String = text.to_lower()
	for c: String in CONDITIONS:
		if t.contains(c):
			return true
	return false


func _has_banned(text: String) -> bool:
	var t: String = " " + text.to_lower().replace(".", " ").replace(",", " ").replace(":", " ") + " "
	for w: String in BANNED_WORDS:
		if t.contains(" " + w + " "):
			return true
	return false


func _labels(node: Node) -> Array[String]:
	var out: Array[String] = []
	for n: Node in node.find_children("*", "Label", true, false):
		out.append((n as Label).text)
	return out


func _init() -> void:
	await process_frame
	_model_checks()
	await _layout_checks()
	await _scene_checks()
	print("activity tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _model_checks() -> void:
	var m: ActivityModel = ActivityModel.new()
	_check(m.activity == "rest" and m.source == "elyse", "model: starts at Rest, on Elyse")
	_check(not m.select_activity("walk") and not m.select_activity("") and m.activity == "rest", "model: only Rest and Jog can be chosen (Walk belongs to the Lab Report test)")
	_check(m.select_activity("jog") and m.activity == "jog", "model: Jog can be chosen")
	_check(not m.select_source("athlete") and not m.select_source("slow_circulation") and not m.select_source("bogus"), "model: the athlete is not offered before Lesson 3.4, and unknown sources are refused")
	_check(m.available_sources().size() == 6 and not m.available_sources().has("athlete"), "model: six sources before 3.4")
	var m2: ActivityModel = ActivityModel.new(true)
	_check(m2.available_sources().size() == 7 and m2.select_source("athlete"), "model: seven sources from 3.4, the athlete among them")
	_check(m.entry() == {"mode": "elyse"}, "model: Elyse is an Elyse-bound entry")
	m.select_source("asthma")
	_check(m.entry() == {"mode": "hypothetical", "profile": "asthma"}, "model: any other source is a hypothetical entry")
	# every profile: the gauges rise from Rest to Jog (the cells take in more)
	for p: String in PROFILES:
		var r: ActivityModel = ActivityModel.new(true)
		var rest: Dictionary = r.evaluate(_resolved(p))
		r.select_activity("jog")
		var jog: Dictionary = r.evaluate(_resolved(p))
		_check(float(jog["gauge"]) > float(rest["gauge"]) and float(jog["release"]) > float(rest["release"]), "%s: heart and breath gauges rise from Rest to Jog" % p)
	var healthy: ActivityModel = ActivityModel.new()
	var hr: Dictionary = healthy.evaluate(_resolved("healthy"))
	healthy.select_activity("jog")
	var hj: Dictionary = healthy.evaluate(_resolved("healthy"))
	_check(hr["heart_word"] == "resting" and hr["breath_word"] == "slow" and hj["heart_word"] == "fast" and hj["breath_word"] == "fast", "healthy: Rest reads resting and slow, Jog reads fast")
	var ath: ActivityModel = ActivityModel.new(true)
	ath.select_activity("jog")
	var aj: Dictionary = ath.evaluate(_resolved("athlete"))
	_check(float(aj["gauge"]) > float(hj["gauge"]) and aj["heart_word"] == "fast", "athlete at Jog: the gauges rise above a healthy body's (more red blood cells carry more oxygen)")
	var dj: Dictionary = ActivityModel.new().evaluate(_resolved("diabetes"))
	_check(float(dj["gauge"]) >= 0.0 and float(dj["gauge"]) <= 1.0 and float(hj["gauge"]) <= 1.0 and float(aj["gauge"]) <= 1.0, "gauges stay between 0 and 1")
	_check(hr["status"] == "Energy release: 21 of 21 needed (100%).", "healthy at Rest: the energy release reads in words (%s)" % hr["status"])
	_check(String(hj["status"]).begins_with("Energy release: ") and String(hj["status"]).contains("of 84 needed"), "healthy at Jog: the need is 84 (%s)" % hj["status"])
	_check(healthy.evaluate(_resolved("healthy")) == healthy.evaluate(_resolved("healthy")), "the same choices give the same numbers (one fixed seeded trial)")
	var neutral: Dictionary = ActivityModel.new().evaluate(_resolved("healthy", false))
	var record: Dictionary = ActivityModel.new().evaluate(_resolved("diabetes", false))
	var what_if: Dictionary = ActivityModel.new().evaluate(_resolved("diabetes", true))
	_check(neutral["who"] == ActivityModel.NEUTRAL_TEXT and not bool(neutral["record"]), "Elyse before commit: neutral text, not a record")
	_check(record["who"] == ActivityModel.RECORD_TEXT and bool(record["record"]) and ActivityModel.RECORD_TEXT.contains("record at diagnosis"), "Elyse after commit: her record at diagnosis")
	_check(String(what_if["who"]).begins_with("Hypothetical: Diabetes") and not bool(what_if["record"]), "a what-if profile is labelled Hypothetical")
	_check(not _names_condition(ActivityModel.NEUTRAL_TEXT) and not _names_condition(ActivityModel.RECORD_TEXT) and not _names_condition(String(neutral["status"])) and not _names_condition(String(record["who"])), "leak: the neutral line, the record line and the numbers line name no condition")
	_check(float(record["release"]) < float(neutral["release"]), "her record at diagnosis shows less energy release than the neutral body")
	# the cell switches
	var on: Dictionary = CellInputs.all_on()
	_check(CellInputs.energy_release(on) and CellInputs.energy_text(on) == "Energy release: normal.", "switches: all on -> energy release normal")
	var no_g: Dictionary = {"glucose": false, "oxygen": true, "amino_acid": true}
	var no_o: Dictionary = {"glucose": true, "oxygen": false, "amino_acid": true}
	var no_both: Dictionary = {"glucose": false, "oxygen": false, "amino_acid": true}
	var no_aa: Dictionary = {"glucose": true, "oxygen": true, "amino_acid": false}
	_check(not CellInputs.energy_release(no_g) and CellInputs.energy_text(no_g) == "Energy release: none. Glucose is off.", "switches: glucose off -> energy release none")
	_check(not CellInputs.energy_release(no_o) and CellInputs.energy_text(no_o) == "Energy release: none. Oxygen is off.", "switches: oxygen off -> energy release none")
	_check(not CellInputs.energy_release(no_both) and CellInputs.energy_text(no_both) == "Energy release: none. Glucose and oxygen are off.", "switches: both off -> none")
	_check(CellInputs.energy_release(no_aa) and CellInputs.energy_text(no_aa).begins_with("Energy release: unchanged"), "switches: amino acids off -> energy release unchanged")
	var no_all: Dictionary = {"glucose": false, "oxygen": false, "amino_acid": false}
	_check(not CellInputs.energy_release(no_all), "switches: everything off -> none")
	# wording: no ATP, ribosome, glycolysis, "energy transfer" or "energy stored"; no condition named
	var words_ok: bool = true
	var texts: Array[String] = [ActivityModel.NOTE, ActivityModel.RECORD_TEXT, ActivityModel.NEUTRAL_TEXT]
	for d: Dictionary in [on, no_g, no_o, no_both, no_aa, no_all]:
		texts.append(CellInputs.energy_text(d))
	for w: String in ActivityModel.HEART_WORDS + ActivityModel.BREATH_WORDS:
		texts.append(w)
	for t: String in texts:
		words_ok = words_ok and not _has_banned(t) and not _names_condition(t)
	_check(words_ok, "wording: no ATP, ribosome, glycolysis, 'energy transfer' or 'energy stored', and no condition named in the fixed texts")
	_check(_has_banned("Energy transfer in the cell") and _has_banned("uses ATP.") and not _has_banned("the atp-free text".replace("atp-free", "plain")), "wording scan self-test: it finds the banned words")


func _layout_checks() -> void:
	for height: int in [364, 470]:
		var host: Control = Control.new()
		host.size = Vector2(1180, height)
		root.add_child(host)
		var panel: ActivityPanel = ActivityPanel.new(ActivityModel.new(true), func(_e: Dictionary) -> Dictionary: return {"profile": "healthy", "hypothetical": false})
		panel.size = host.size
		host.add_child(panel)
		await process_frame
		await process_frame
		var tag: String = "%d px" % height
		var bounds: Rect2 = Rect2(Vector2.ZERO, host.size)
		var all_inside: bool = true
		for n: Node in panel.find_children("*", "Control", true, false):
			var c: Control = n as Control
			if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
				all_inside = all_inside and bounds.grow(0.5).encloses(c.get_global_rect())
		_check(all_inside, "%s: every control of the Rest / Jog panel fits inside the frame" % tag)
		var btns: Array[Control] = panel.focus_targets()
		var big: bool = true
		var apart: bool = true
		for i: int in btns.size():
			var r: Rect2 = btns[i].get_global_rect()
			big = big and r.size.y >= 44.0 and r.size.x >= 44.0
			for j: int in range(i + 1, btns.size()):
				apart = apart and not r.intersects(btns[j].get_global_rect())
		_check(btns.size() == 9 and big and apart, "%s: seven profile buttons and Rest and Jog, each at least 44 px, none overlapping" % tag)
		var whole: bool = true
		for l: Label in [panel.status_label(), panel.who_label()]:
			whole = whole and l.size.y + 0.5 >= l.get_minimum_size().y and l.get_line_count() == l.get_visible_line_count()
		_check(whole, "%s: the energy and whose-body lines are whole (no cut-off lines)" % tag)
		var focus_ok: bool = true
		for c2: Control in btns:
			focus_ok = focus_ok and c2.focus_mode == Control.FOCUS_ALL
		_check(focus_ok, "%s: every button takes keyboard focus" % tag)
		panel.activity_button("jog").pressed.emit()
		await process_frame
		_check(panel.last["gauge"] > 0.5 and panel.activity_button("jog").text.ends_with("(selected)") and not panel.activity_button("rest").text.ends_with("(selected)"), "%s: pressing Jog raises the gauges and says (selected)" % tag)
		host.queue_free()
		await process_frame
	# the cell view with its switches at both heights
	for height2: int in [364, 470]:
		var host2: Control = Control.new()
		host2.size = Vector2(1180, height2)
		root.add_child(host2)
		var cv: TissueCellView = TissueCellView.new()
		cv.size = host2.size
		host2.add_child(cv)
		cv.enable_switches()
		await process_frame
		await process_frame
		var tag2: String = "cells %d px" % height2
		var bounds2: Rect2 = Rect2(Vector2.ZERO, host2.size)
		var inside2: bool = true
		for n2: Node in cv.find_children("*", "Control", true, false):
			var c3: Control = n2 as Control
			if c3.is_visible_in_tree() and c3.get_global_rect().size.x > 0.0:
				inside2 = inside2 and bounds2.grow(0.5).encloses(c3.get_global_rect())
		_check(inside2, "%s: every control of the cell view, with its switches, fits inside the frame" % tag2)
		var sw_ok: bool = true
		var sw_apart: bool = true
		var all_sw: Array[Button] = []
		for cid: String in ["brain", "leg_muscle", "arm_muscle_injured"]:
			for iid: String in CellInputs.INPUTS:
				all_sw.append(cv.switch_button(cid, iid))
		for i2: int in all_sw.size():
			var r2: Rect2 = all_sw[i2].get_global_rect()
			sw_ok = sw_ok and r2.size.y >= 44.0 and r2.size.x >= 44.0
			for j2: int in range(i2 + 1, all_sw.size()):
				sw_apart = sw_apart and not r2.intersects(all_sw[j2].get_global_rect())
		_check(all_sw.size() == 9 and sw_ok and sw_apart, "%s: nine switches, each at least 44 px, none overlapping" % tag2)
		var st_whole: bool = true
		for cid2: String in ["brain", "leg_muscle", "arm_muscle_injured"]:
			var sl: Label = cv.switch_status(cid2)
			st_whole = st_whole and sl.size.y + 0.5 >= sl.get_minimum_size().y and sl.get_line_count() == sl.get_visible_line_count()
		_check(st_whole, "%s: the energy lines under the switches are whole" % tag2)
		host2.queue_free()
		await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	var tab: Node = main.find_child("RestJog", true, false)
	_check(tab != null and tab.panel == null and not body.cell_view.switches_enabled, "scene: no Rest / Jog panel and no cell switches before Lesson 3.1")
	# the tab is absent (hidden, not shown locked) before rest_jog unlocks: tested over the whole lesson list
	var lessons: LessonProfile = LessonProfile.load_from()
	var tab_rule_ok: bool = true
	var visible_counts: Dictionary = {}
	var tabs0: TabContainer = body.get_parent() as TabContainer
	for lid: String in ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]:
		gs.set_lesson(lid)
		await process_frame
		lessons.set_lesson(lid)
		var shown: int = 0
		for i: int in tabs0.get_tab_count():
			if not tabs0.is_tab_hidden(i):
				shown += 1
		visible_counts[lid] = shown
		tab_rule_ok = tab_rule_ok and (not tabs0.is_tab_hidden(tab.get_index())) == lessons.has_feature("rest_jog")
	var early_ok: bool = true
	var early_counts: Dictionary = {"1_2": 1, "1_3": 2, "2_1": 3, "2_2": 3, "2_3": 3, "2_4": 3, "2_5": 3, "2_6": 3, "2_7": 4}   # tabs open only once their feature is on
	for lid2: String in early_counts:
		early_ok = early_ok and int(visible_counts[lid2]) == int(early_counts[lid2])
	var late_ok: bool = true
	for lid3: String in ["3_1", "3_2"]:
		late_ok = late_ok and int(visible_counts[lid3]) == 5
	for lid4: String in ["3_3", "3_4"]:
		late_ok = late_ok and int(visible_counts[lid4]) == 6   # the Repair tab joins from 3.3
	for lid5: String in ["3_5", "sandbox"]:
		late_ok = late_ok and int(visible_counts[lid5]) == 7   # the Limiting factor tab joins from 3.5
	_check(tab_rule_ok and early_ok and late_ok, "scene: the Rest / Jog tab is hidden in every lesson before rest_jog unlocks (Chapters 1 and 2 show one to four tabs) and shown from 3.1 and in the sandbox")
	gs.set_lesson("3_1")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	tab = main.find_child("RestJog", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	var panel: ActivityPanel = tab.panel
	_check(panel != null and body.cell_view.switches_enabled, "scene: Lesson 3.1 builds the Rest / Jog panel and the cell switches")
	_check(panel.model.available_sources().size() == 6, "scene: no athlete before 3.4")
	var picker_texts: Array[String] = []
	for n: Node in body.find_children("*", "Button", true, false):
		picker_texts.append((n as Button).text)
	_check(not picker_texts.has("Rest / Jog") and body.get_combined_minimum_size().x <= 1180.0, "scene: the Body tab's picker gets no new button, and the Body tab still fits 1180 px wide (%.0f)" % body.get_combined_minimum_size().x)
	_check(tabs.get_tab_count() == 7 and tabs.get_tab_title(tab.get_index()) == "Rest / Jog" and not tabs.is_tab_hidden(tab.get_index()), "scene: Rest / Jog is the fifth tab (a second picker row failed the height check)")
	tabs.current_tab = tab.get_index()
	await process_frame
	await process_frame
	_check(panel.is_visible_in_tree(), "scene: choosing the tab shows the panel")
	var holder: Control = tab
	_check(holder.size.y <= 400.0 and holder.get_global_rect().grow(0.5).encloses(panel.get_global_rect()), "scene: the panel fits the real tab (%.0f px tall)" % holder.size.y)
	var inside: bool = true
	for n2: Node in panel.find_children("*", "Control", true, false):
		var c: Control = n2 as Control
		if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
			inside = inside and holder.get_global_rect().grow(0.5).encloses(c.get_global_rect())
	_check(inside, "scene: every control of the panel is inside the real tab")
	# the guard: only the Rest / Jog toggle and the whose-body toggles; nothing else
	var odd: Array[String] = []
	for n3: Node in panel.find_children("*", "BaseButton", true, false):
		var key: String = String((n3 as BaseButton).get_meta("key", ""))
		if not (key.begins_with("pick_") or key.begins_with("act_")):
			odd.append((n3 as Button).text)
	_check(odd.is_empty(), "guard: the panel holds only profile toggles and the Rest / Jog toggle (%s)" % str(odd))
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList", "OptionButton"]:
		banned += panel.find_children("*", cls, true, false).size()
	_check(banned == 0, "guard: no sliders, entry fields, timers, drop-downs or list tools in the panel")
	# Elyse before commit: neutral, and nothing in the labels names a condition (the gate is shut)
	_check(not bool(gs.gate()["open"]) and String(panel.last["profile"]) == "healthy" and panel.who_label().text == ActivityModel.NEUTRAL_TEXT, "scene: Elyse is neutral healthy while her results are not released")
	var leak: bool = false
	for t: String in _labels(panel):
		leak = leak or _names_condition(t)
	_check(not leak, "leak: no label in the panel names a condition while Elyse is selected and the gate is shut")
	panel.activity_button("jog").pressed.emit()
	_check(String(panel.last["activity"]) == "jog" and panel.last["gauge"] > 0.5, "scene: the Jog button changes the numbers")
	# a what-if body is labelled
	panel.pick_button("diabetes").pressed.emit()
	_check(panel.who_label().text.begins_with("Hypothetical: Diabetes") and String(panel.last["profile"]) == "diabetes", "scene: choosing Diabetes shows a labelled hypothetical body")
	panel.pick_button("elyse").pressed.emit()
	# the Patient side's button jumps here
	tabs.current_tab = 0
	await process_frame
	var board: Node = main.find_child("Evidence Board", true, false)
	var to_activity: Button = null
	for n4: Node in board.find_children("*", "Button", true, false):
		if String((n4 as Button).get_meta("key", "")) == "open_activity":
			to_activity = n4 as Button
	_check(to_activity != null and to_activity.custom_minimum_size.y >= 44.0, "patient: the Evidence Board has a Rest / Jog button at Lesson 3.1")
	to_activity.pressed.emit()
	await process_frame
	await process_frame
	_check(tabs.current_tab == tab.get_index() and tab.panel.is_visible_in_tree(), "patient: the button opens the Rest / Jog tab")
	tabs.current_tab = body.get_index()
	await process_frame
	# the cell view inside the real Body frame, with its switches
	body.jump("tissue_cell")
	await process_frame
	await process_frame
	var cell_holder: Control = body.cell_view.get_parent() as Control
	var cells_in: bool = true
	for n5: Node in body.cell_view.find_children("*", "Control", true, false):
		var c4: Control = n5 as Control
		if c4.is_visible_in_tree() and c4.get_global_rect().size.x > 0.0:
			cells_in = cells_in and cell_holder.get_global_rect().grow(0.5).encloses(c4.get_global_rect())
	_check(cells_in, "scene: the cell view with its switches fits the real Body frame (%.0f px tall)" % cell_holder.size.y)
	# the cell switches through real buttons
	body.jump("tissue_cell")
	await process_frame
	var cv: TissueCellView = body.cell_view
	var rule_ok: bool = true
	for cid: String in ["brain", "leg_muscle", "arm_muscle_injured"]:
		for off: String in ["glucose", "oxygen", "amino_acid"]:
			for iid: String in CellInputs.INPUTS:
				var b: Button = cv.switch_button(cid, iid)
				b.button_pressed = (iid != off)
				b.pressed.emit()
			var inputs: Dictionary = cv.inputs_of(cid)
			var text: String = cv.switch_status(cid).text
			var energy: bool = CellInputs.energy_release(inputs)
			if off == "amino_acid":
				rule_ok = rule_ok and energy and text.begins_with("Energy release: unchanged")
			else:
				rule_ok = rule_ok and not energy and text.begins_with("Energy release: none")
		# back to all on
		for iid2: String in CellInputs.INPUTS:
			cv.switch_button(cid, iid2).button_pressed = true
			cv.switch_button(cid, iid2).pressed.emit()
		rule_ok = rule_ok and cv.switch_status(cid).text == "Energy release: normal."
	_check(rule_ok, "cells: for all three cells, glucose off or oxygen off stops energy release and amino acids off leaves it unchanged (real switches)")
	var states_ok: bool = true
	cv.switch_button("brain", "glucose").button_pressed = false
	cv.switch_button("brain", "glucose").pressed.emit()
	states_ok = cv.switch_button("brain", "glucose").text == "Glucose: off" and cv.switch_button("leg_muscle", "glucose").text == "Glucose: on" and not CellInputs.energy_release(cv.inputs_of("brain")) and CellInputs.energy_release(cv.inputs_of("leg_muscle"))
	_check(states_ok, "cells: a switch says on or off in words, and one cell's switch does not change another cell")
	cv.switch_button("brain", "glucose").button_pressed = true
	cv.switch_button("brain", "glucose").pressed.emit()
	var focus_ok: bool = true
	for c5: Control in cv.focus_targets():
		focus_ok = focus_ok and c5.focus_mode == Control.FOCUS_ALL
	_check(cv.focus_targets().size() == 12 and focus_ok, "cells: three About buttons and nine switches take keyboard focus")
	var no_made: bool = true
	for t2: String in _labels(cv):
		no_made = no_made and not _has_banned(t2)
	_check(no_made, "cells: no banned wording in the cell view")
	# Elyse after the commit: her record at diagnosis, labelled, leak-scanned
	gs.release = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	gs.lesson.release_code = FIXTURE_CODE
	gs.lesson.projection = true
	gs.patient = PatientProfile.load_from()
	gs.set_lesson("3_1")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	tab = main.find_child("RestJog", true, false)
	panel = tab.panel
	_check(bool(gs.gate()["open"]) and String(panel.last["profile"]) == "healthy" and panel.who_label().text == ActivityModel.NEUTRAL_TEXT, "open but not committed: her Rest / Jog view is still neutral healthy")
	var before_release: float = float(panel.last["release"])
	_check(not gs.commit_diagnosis("asthma") and String(tab.panel.last["profile"]) == "healthy", "a wrong commit changes nothing in her Rest / Jog view")
	gs.commit_diagnosis("diabetes")
	await process_frame
	await process_frame
	tab = main.find_child("RestJog", true, false)
	panel = tab.panel
	_check(String(panel.last["profile"]) == "diabetes" and panel.who_label().text == ActivityModel.RECORD_TEXT, "committed: her view shows diabetes, labelled as her record at diagnosis")
	_check(float(panel.last["release"]) < before_release, "committed: the record shows less energy release than the neutral body")
	var leak2: bool = false
	for t3: String in [panel.who_label().text, panel.status_label().text]:
		leak2 = leak2 or _names_condition(t3)
	_check(not leak2 and not panel.who_label().text.to_lower().contains("now") and not panel.who_label().text.to_lower().contains("currently"), "leak: the record line names no condition and does not call the numbers current")
	main.queue_free()
