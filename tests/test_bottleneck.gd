extends SceneTree
## The bottleneck view: the first below-healthy pathway segment per profile, where it is drawn, and the rule
## that it is only ever drawn in a hypothetical view (never in an Elyse-bound one, including after she is committed).

const EXPECTED_CHECKS: int = 48
const FIXTURE_CODE: String = "GateFixtureCode7890"
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	_map_checks()
	await _scene_checks()
	await _overlay_checks()
	print("bottleneck tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _info(profile: String, measure: String) -> Dictionary:
	var runner: TrialRunner = CompareModel.runner()
	var snap: Dictionary = runner.run_standard_test(profile, 201)
	return BottleneckMap.for_measure(measure, runner.first_below_segments(snap), runner.mismatches(snap))


func _map_checks() -> void:
	# the GDD pattern: where each profile first falls below healthy
	var asthma: Dictionary = _info("asthma", "o2_breath")
	_check(asthma["stage"] == "airway" and asthma["view"] == "respiratory" and asthma["regions"] == ["bronchioles"], "asthma: the breath number marks the airway (bronchioles)")
	_check(_info("asthma", "o2_cells")["stage"] == "airway", "asthma: oxygen into cells is first low at the airway")
	var anemia: Dictionary = _info("anemia", "o2_cells")
	_check(anemia["stage"] == "carried" and anemia["view"] == "circulatory", "anemia: oxygen into cells is first low in the blood")
	_check(_info("anemia", "o2_breath").is_empty(), "anemia: the breath number is healthy, so nothing is marked")
	var diabetes: Dictionary = _info("diabetes", "glucose_cells")
	_check(diabetes["stage"] == "cells" and diabetes["view"] == "membrane", "diabetes: glucose is first low at getting into cells")
	_check(_info("diabetes", "aa_cells").is_empty() and _info("diabetes", "o2_cells").is_empty(), "diabetes: amino acids and oxygen are healthy, so nothing is marked")
	var pancreas: Dictionary = _info("pancreas", "aa_cells")
	_check(pancreas["stage"] == "digestion" and pancreas["view"] == "digestive" and pancreas["regions"] == ["pancreas"], "pancreas injury: amino acids are first low at breaking food down")
	_check(_info("pancreas", "glucose_cells")["stage"] == "digestion", "pancreas injury: glucose too")
	_check(_info("pancreas", "o2_cells").is_empty(), "pancreas injury: oxygen is healthy, so nothing is marked")
	var none: bool = true
	for p: String in ["healthy", "athlete"]:
		for m: String in CompareModel.MEASURES:
			none = none and _info(p, m).is_empty()
	_check(none, "healthy and athlete runs mark nothing on any measure")
	_check(BottleneckMap.for_measure("nonsense", {}, []).is_empty() and _info("asthma", "nonsense").is_empty(), "an unknown measure marks nothing")
	var slow: Dictionary = _info("slow_circulation", "glucose_cells")
	_check(slow["stage"] == "delivery" and slow["view"] == "circulatory", "slow circulation: glucose is first low in delivery")
	# every module marks exactly its own segment, in hypothetical views only
	var host: Control = Control.new()
	host.size = Vector2(1180, 470)
	root.add_child(host)
	var resp: RespiratoryAdapter = RespiratoryAdapter.new()
	resp.size = host.size
	host.add_child(resp)
	var dig: DigestiveAdapter = DigestiveAdapter.new()
	dig.size = host.size
	host.add_child(dig)
	var circ: CirculatoryAdapter = CirculatoryAdapter.new()
	circ.size = host.size
	host.add_child(circ)
	resp.set_view_options({"hypothetical": true})
	resp.set_bottleneck(asthma)
	_check(resp.draw_data()["bottleneck"]["regions"] == ["bronchioles"] and resp.bottleneck()["stage"] == "airway", "respiratory (what-if): marks bronchioles")
	var marked: int = 0
	for oid: String in resp._buttons:
		if (resp._buttons[oid] as Button).get_theme_stylebox("normal").get_border_width(SIDE_LEFT) == 4:
			marked += 1
	_check(marked == 1 and (resp._buttons["bronchioles"] as Button).get_theme_stylebox("normal").get_border_width(SIDE_LEFT) == 4, "respiratory (what-if): exactly the bronchioles box has the heavy border")
	_check(resp._caption.text.contains("Narrowest point") and resp._caption.text.contains("air reaching the lungs"), "respiratory (what-if): the caption says it in words")
	resp.set_bottleneck({})
	_check(resp.bottleneck().is_empty() and (resp._buttons["bronchioles"] as Button).get_theme_stylebox("normal").get_border_width(SIDE_LEFT) == 2, "respiratory: clearing restores the border")
	resp.set_bottleneck(pancreas)
	_check(resp.bottleneck().is_empty(), "respiratory: a segment that belongs to another module marks nothing here")
	resp.set_view_options({"hypothetical": false})
	resp.set_bottleneck(asthma)
	_check(resp.bottleneck().is_empty() and (resp.draw_data()["bottleneck"] as Dictionary).is_empty(), "respiratory (Elyse-bound): the call is ignored")
	dig.set_view_options({"hypothetical": true})
	dig.set_bottleneck(pancreas)
	_check(dig.draw_data()["bottleneck"]["regions"] == ["pancreas"] and (dig._buttons["pancreas"] as Button).get_theme_stylebox("normal").get_border_width(SIDE_LEFT) == 4, "digestive (what-if): marks the pancreas")
	dig.set_view_options({"hypothetical": false})
	dig.set_bottleneck(pancreas)
	_check(dig.bottleneck().is_empty(), "digestive (Elyse-bound): the call is ignored")
	circ.set_view_options({"hypothetical": true})
	circ.set_bottleneck(anemia)
	_check(circ.draw_data()["bottleneck"]["stage"] == "carried" and circ._caption.text.contains("oxygen carried by the blood"), "circulatory (what-if): says the blood is the narrow point")
	circ.set_view_options({"hypothetical": false})
	circ.set_bottleneck(anemia)
	_check(circ.bottleneck().is_empty(), "circulatory (Elyse-bound): the call is ignored")
	host.queue_free()


func _press(panel: EvidencePanel, profile: String, measure: String) -> void:
	panel.pick_button(profile).pressed.emit()
	panel.run_button().pressed.emit()
	for b: Button in panel.number_buttons():
		if String(b.get_meta("key")) == "num_%s_%s_0" % [measure, profile]:
			b.pressed.emit()
			return


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("2_4")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	tabs.current_tab = body.get_index()
	body.jump("compare")
	await process_frame
	var panel: EvidencePanel = body.compare_panel
	# asthma, breath: respiratory, bronchioles marked, what-if drawn
	_press(panel, "asthma", "o2_breath")
	await process_frame
	_check(body.nav.current() == "respiratory" and body.adapter("respiratory").bottleneck()["regions"] == ["bronchioles"], "scene: the asthma breath number opens the respiratory module with the bronchioles marked")
	_check(bool(body.resolved["hypothetical"]) and String(body.resolved["profile"]) == "asthma", "scene: it is the asthma what-if, labelled hypothetical")
	var others: bool = body.adapter("digestive").bottleneck().is_empty() and body.adapter("circulatory").bottleneck().is_empty() and body.gate_view.bottleneck().is_empty()
	_check(others, "scene: no other view is marked")
	body.go_back()
	await process_frame
	_check(body.adapter("respiratory").bottleneck().is_empty() and not bool(body.resolved["hypothetical"]), "scene: Back clears the mark and returns to the Elyse-bound draw")
	# diabetes, glucose: the membrane gate, the insulin variant, the caption
	_press(panel, "diabetes", "glucose_cells")
	await process_frame
	_check(body.nav.current() == "membrane" and body.gate_view.visible, "scene: the diabetes glucose number opens the membrane gate")
	_check(body.gate_view.bottleneck()["stage"] == "cells" and body.gate_view.caption_text().contains("narrowest point") and body.gate_view.caption_clear(), "scene: the gate caption says narrowest point and stays clear of the wall")
	_check(body.gate_view.elyse_variant, "scene: the what-if diabetes membrane shows the locked-glucose variant")
	_check(body.gate_view.hypothetical, "scene: the what-if gate view is flagged hypothetical (it draws the label)")
	body.go_back()
	await process_frame
	_check(body.gate_view.bottleneck().is_empty() and not body.gate_view.elyse_variant and not body.gate_view.hypothetical, "scene: Back clears the gate mark, the variant and the hypothetical flag (Elyse is not committed)")
	# pancreas, amino acids: digestive, pancreas
	_press(panel, "pancreas", "aa_cells")
	await process_frame
	_check(body.nav.current() == "digestive" and body.adapter("digestive").bottleneck()["regions"] == ["pancreas"], "scene: the pancreas-injury amino-acid number opens the digestive module with the pancreas marked")
	body.go_back()
	await process_frame
	# anemia, oxygen: circulatory
	_press(panel, "anemia", "o2_cells")
	await process_frame
	_check(body.nav.current() == "circulatory" and body.adapter("circulatory").bottleneck()["stage"] == "carried", "scene: the anemia oxygen number opens the circulatory module, marked")
	body.go_back()
	await process_frame
	# healthy numbers mark nothing
	_press(panel, "healthy", "o2_breath")
	await process_frame
	var any_mark: bool = false
	for id: String in ["digestive", "respiratory", "circulatory"]:
		any_mark = any_mark or not body.adapter(id).bottleneck().is_empty()
	_check(not any_mark and body.gate_view.bottleneck().is_empty(), "scene: a healthy number marks nothing anywhere")
	body.go_back()
	await process_frame
	# after Elyse is released and committed: her views draw her profile but never the marking
	var fixture: Dictionary = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	gs.release = fixture
	gs.set_lesson("sandbox")
	gs.lesson.release_code = FIXTURE_CODE
	gs.lesson.projection = true
	_check(bool(gs.gate()["open"]) and gs.patient.commit_diagnosis(gs.lesson, gs.gate(), "diabetes"), "elyse: gate opened by the fixture code and diagnosis committed")
	body.rebuild()
	await process_frame
	_check(String(body.resolved["profile"]) == "diabetes" and not bool(body.resolved["hypothetical"]) and body.gate_view.elyse_variant, "elyse: her views now draw her profile (the diabetes variant, not hypothetical)")
	var leak: bool = false
	for id: String in ["digestive", "respiratory", "circulatory"]:
		var ad: ModuleAdapter = body.adapter(id)
		for info: Dictionary in [_info("asthma", "o2_breath"), _info("pancreas", "aa_cells"), _info("anemia", "o2_cells")]:
			ad.set_bottleneck(info)
			leak = leak or not ad.bottleneck().is_empty() or not (ad.draw_data()["bottleneck"] as Dictionary).is_empty()
	body.gate_view.set_bottleneck(_info("diabetes", "glucose_cells"), bool(body.resolved["hypothetical"]))
	leak = leak or not body.gate_view.bottleneck().is_empty() or body.gate_view.caption_text().contains("narrowest")
	_check(not leak, "elyse: after commit, her views show the overlay but never the bottleneck marking")
	body.jump("membrane")
	await process_frame
	_check(body.gate_view.visible and not body.gate_view.caption_text().contains("narrowest") and body.gate_view.caption_clear() and not body.gate_view.hypothetical, "elyse: her membrane view has the plain caption and no what-if flag")
	gs.lesson.projection = false
	main.queue_free()


## Lesson 2.3: the Compare section has only the five profile toggles. Choosing one opens the module where that
## profile's first low point is, drawn from its standard run, marked and labelled hypothetical.
func _overlay_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	gs.release = CaseGate.load_release()
	gs.lesson.release_code = ""
	gs.lesson.projection = false
	gs.patient = PatientProfile.load_from()
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("2_3")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	tabs.current_tab = body.get_index()
	var panel: EvidencePanel = body.compare_panel
	_check(panel != null and panel.overlay_only, "2.3: the Compare section exists, in toggles-only mode")
	body.jump("compare")
	await process_frame
	var texts: Array[String] = []
	for n: Node in panel.find_children("*", "BaseButton", true, false):
		var bb: BaseButton = n as BaseButton
		if not (bb.has_meta("key") and String(bb.get_meta("key")).begins_with("pick_")):
			texts.append((bb as Button).text)
	_check(texts.is_empty() and panel.run_button() == null and panel.again_button() == null and panel.number_buttons().is_empty(), "2.3 guard: only the five profile toggles exist, no run buttons, no numbers")
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList", "GridContainer"]:
		banned += panel.find_children("*", cls, true, false).size()
	_check(banned == 0 and panel.focus_targets().size() == 5, "2.3 guard: no entry fields, timers or number grid; five keyboard targets")
	gs.progress.mark_sort_done()
	for id: String in ProgressStore.CONDITIONS:
		gs.progress.mark_condition_opened(id)
	var at23: Dictionary = {}
	var expect: Dictionary = {"asthma": "respiratory", "anemia": "circulatory", "diabetes": "membrane", "pancreas": "digestive"}
	for id: String in ["asthma", "anemia", "diabetes", "pancreas"]:
		panel.pick_button(id).pressed.emit()
		await process_frame
		at23[id] = body.nav.current()
		var marked: bool = not body.gate_view.bottleneck().is_empty() if body.nav.current() == "membrane" else not body.adapter(body.nav.current()).bottleneck().is_empty()
		_check(body.nav.current() == expect[id] and marked and String(body.resolved["profile"]) == id and bool(body.resolved["hypothetical"]), "2.3: %s opens the %s view, marked, drawn with that profile and hypothetical" % [id, expect[id]])
		body.go_back()
		await process_frame
	_check(gs.progress.compare_runs.is_empty() and not gs.progress.is_complete(), "2.3: opening all four profiles earns no comparison run and is_complete() stays false")
	panel.pick_button("healthy").pressed.emit()
	await process_frame
	var any_mark: bool = false
	for id2: String in ["digestive", "respiratory", "circulatory"]:
		any_mark = any_mark or not body.adapter(id2).bottleneck().is_empty()
	_check(body.nav.current() == "digestive" and not any_mark and not bool(body.resolved["hypothetical"]), "2.3: Healthy is the plain healthy view, unmarked and not flagged hypothetical")
	# 2.4: clicking the profile's primary number opens the same module as the 2.3 toggle did
	body.go_back()
	gs.set_lesson("2_4")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	body.jump("compare")
	await process_frame
	var same: bool = true
	for id3: String in ["asthma", "anemia", "diabetes", "pancreas"]:
		_press(body.compare_panel, id3, String(BottleneckMap.PRIMARY_MEASURE[id3]))
		await process_frame
		same = same and body.nav.current() == at23[id3]
		body.go_back()
		await process_frame
	_check(same and not body.compare_panel.overlay_only and body.compare_panel.run_button() != null, "2.4: the primary number opens the same module as the 2.3 toggle, and the run buttons are back")
	main.queue_free()
