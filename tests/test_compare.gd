extends SceneTree
## Lesson 2.4 comparison: the model's seeded trials, the word tags, the panel's layout at both Body-tab heights,
## the "only two run buttons" guard, earned progress through the REAL panel and buttons, and the what-if zoom.

const EXPECTED_CHECKS: int = 46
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


func _select(panel: EvidencePanel, profile_id: String) -> void:
	panel.pick_button(profile_id).pressed.emit()


func _init() -> void:
	await process_frame
	_model_checks()
	await _layout_checks()
	await _scene_checks()
	print("compare tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _model_checks() -> void:
	var m: CompareModel = CompareModel.new()
	_check(m.runs.is_empty() and m.selected == "healthy", "model: starts empty with Healthy picked")
	_check(not m.select("elyse") and not m.select("athlete") and not m.select("slow_circulation"), "model: only healthy and the four possible conditions can be picked")
	var first: Dictionary = m.run_standard()
	var again: Dictionary = m.run_standard()
	_check(m.runs.size() == 1 and int(first["seed"]) == CompareModel.SEEDS[0] and again == first, "model: pressing Run standard test twice shows the same trial")
	var second: Dictionary = m.run_another()
	_check(m.runs.size() == 2 and int(second["seed"]) == CompareModel.SEEDS[1] and int(second["index"]) == 1, "model: Run another trial takes the next seed in the list")
	var m2: CompareModel = CompareModel.new()
	m2.select("healthy")
	m2.run_standard()
	m2.run_another()
	_check(m2.runs[0]["measures"] == m.runs[0]["measures"] and m2.runs[1]["measures"] == m.runs[1]["measures"], "model: two sessions get the same trials in the same order")
	var f: CompareModel = CompareModel.new()
	f.select("asthma")
	var fresh: Dictionary = f.run_another()
	_check(int(fresh["index"]) == 0, "model: another trial before any standard test starts at the first seed")
	for i: int in 7:
		m.run_another()
	_check(m.shown().size() == CompareModel.MAX_SHOWN and m.runs.size() == 9, "model: at most five columns are shown")
	# the word tags and the grid words agree for every measure and every kind of value
	var agree: bool = true
	var all_kinds: Dictionary = {}
	for meas: String in CompareModel.MEASURES:
		var b: RangeBand = CompareModel.band(meas)
		for v: float in [b.low * 0.2, b.low * 0.5, b.low, (b.low + b.high) * 0.5, b.high, b.high * 1.5, b.high * 3.0]:
			var cls: String = CompareModel.band_class(meas, v)
			all_kinds[cls] = true
			var tag_matches: bool = not CompareModel.tag(meas, v).begins_with("below")
			agree = agree and tag_matches == (CompareModel.grid_word(meas, v) == "yes") and tag_matches == b.matches(v)
	_check(agree and all_kinds.size() == 3, "tags: 'matches' in the Evidence tag iff 'yes' in the grid iff RangeBand.matches, for below, within and above")
	var gb: RangeBand = CompareModel.band("glucose_cells")
	var above: float = gb.high * 2.0
	_check(CompareModel.tag("glucose_cells", above) == "above healthy (matches)" and CompareModel.grid_word("glucose_cells", above) == "yes", "tags: an above-band value reads 'above healthy (matches)' and 'yes'")
	_check(CompareModel.tag("glucose_cells", 19.0) == "below healthy" and CompareModel.grid_word("glucose_cells", 19.0) == "no", "tags: 19 glucose is below healthy and 'no'")
	_check(CompareModel.grid_word("aa_cells", 54.0) == "yes", "tags: 54 amino acids matches healthy (the tuning pin)")
	var nav: ZoomNav = ZoomNav.new()
	_check(not nav.zoom_to("compare", _lesson("2_2")) and nav.zoom_to("compare", _lesson("2_3")) and nav.zoom_to("compare", _lesson("2_4")), "nav: Compare opens at Lesson 2.3 (toggles only) and 2.4, not before")


func _layout_checks() -> void:
	for height: int in [364, 470]:
		var host: Control = Control.new()
		host.size = Vector2(1180, height)
		root.add_child(host)
		var panel: EvidencePanel = EvidencePanel.new()
		panel.size = host.size
		host.add_child(panel)
		await process_frame
		for id: String in ["healthy", "diabetes", "anemia", "pancreas", "asthma"]:
			_select(panel, id)
			panel.press_run_standard()
		await process_frame
		await process_frame
		var tag: String = "%d px" % height
		var bounds: Rect2 = Rect2(Vector2.ZERO, host.size)
		var nums: Array[Button] = panel.number_buttons()
		var big: bool = true
		var inside: bool = true
		var apart: bool = true
		for i: int in nums.size():
			var r: Rect2 = nums[i].get_global_rect()
			big = big and r.size.y >= 44.0 and r.size.x >= 44.0
			inside = inside and bounds.encloses(r)
			for j: int in range(i + 1, nums.size()):
				apart = apart and not r.intersects(nums[j].get_global_rect())
		_check(nums.size() == 20 and big, "%s: twenty number buttons, each at least 44 px" % tag)
		_check(inside and apart, "%s: number buttons inside the frame and not overlapping" % tag)
		var tags_ok: bool = true
		var tags_apart: bool = true
		var tl: Array[Label] = panel.tag_labels()
		for i: int in tl.size():
			var lr: Rect2 = tl[i].get_global_rect()
			tags_ok = tags_ok and bounds.encloses(lr) and tl[i].size.y + 0.5 >= tl[i].get_minimum_size().y and tl[i].get_line_count() == tl[i].get_visible_line_count()
			for j: int in range(i + 1, tl.size()):
				tags_apart = tags_apart and not lr.intersects(tl[j].get_global_rect())
		for hl: Label in panel.header_labels():
			tags_ok = tags_ok and bounds.encloses(hl.get_global_rect()) and hl.size.y + 0.5 >= hl.get_minimum_size().y and hl.get_line_count() == hl.get_visible_line_count() and hl.get_line_count() == 2
		for hl2: Label in panel.header_labels():
			print("hdr", hl2.text.replace("
","|"), hl2.size, hl2.get_minimum_size(), hl2.get_line_count(), hl2.get_visible_line_count(), hl2.get_global_rect())
		print("tags", tags_ok, tags_apart)
		_check(tl.size() == 20 and tags_ok and tags_apart, "%s: word tags and column headings are whole (no cut-off lines), inside the frame, not overlapping" % tag)
		var all_inside: bool = true
		for n: Node in panel.find_children("*", "Control", true, false):
			var c: Control = n as Control
			if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
				all_inside = all_inside and bounds.grow(0.5).encloses(c.get_global_rect())
		_check(all_inside, "%s: every control of the panel fits inside the frame" % tag)
		var focus_ok: bool = true
		for c2: Control in panel.focus_targets():
			focus_ok = focus_ok and c2.focus_mode == Control.FOCUS_ALL
		_check(panel.focus_targets().size() == 27 and focus_ok, "%s: five profile buttons, two run buttons and every number take keyboard focus" % tag)
		host.queue_free()
		await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("2_2")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	_check(body.compare_panel == null, "scene: no Compare section before Lesson 2.3")
	gs.set_lesson("2_4")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	tabs.current_tab = body.get_index()
	await process_frame
	var panel: EvidencePanel = body.compare_panel
	_check(panel != null and not panel.visible, "scene: the Compare section exists at 2.4 and starts hidden")
	var compare_pick: Button = null
	for n: Node in body.find_children("*", "Button", true, false):
		if (n as Button).text == "Compare":
			compare_pick = n as Button
	_check(compare_pick != null, "scene: a Compare button sits in the Body tab's view picker")
	compare_pick.pressed.emit()
	await process_frame
	await process_frame
	_check(panel.visible and body.nav.current() == "compare", "scene: pressing Compare shows the panel and the breadcrumb says so")
	# the 360 px frame the Body tab really gives it
	var holder: Control = panel.get_parent() as Control
	_check(holder.size.y <= 380.0 and panel.get_global_rect().size.y <= holder.get_global_rect().size.y + 0.5, "scene: the panel fits the real Body-tab frame (%.0f px tall)" % holder.size.y)
	# the guard: only the two run buttons, a picker, and number buttons; no sliders, entry fields, timers
	var texts: Array[String] = []
	for n: Node in panel.find_children("*", "BaseButton", true, false):
		var bb: BaseButton = n as BaseButton
		if bb.has_meta("key") and (String(bb.get_meta("key")).begins_with("num_") or String(bb.get_meta("key")).begins_with("pick_")):
			continue
		texts.append((bb as Button).text)
	_check(texts == ["Run standard test", "Run another trial"], "guard: the only run buttons are Run standard test and Run another trial (profile choice and numbers are not run buttons) (%s)" % str(texts))
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList"]:
		for n: Node in panel.find_children("*", cls, true, false):
			banned += 1
	_check(banned == 0, "guard: no sliders, entry fields, timers or list tools in the panel")
	# earned progress through the real panel and buttons
	gs.progress.mark_sort_done()
	for id: String in ProgressStore.CONDITIONS:
		gs.progress.mark_condition_opened(id)
	_check(not gs.progress.is_complete() and gs.progress.missing().size() == 1, "progress: sort and cards done, comparison runs still missing")
	_select(panel, "healthy")
	panel.run_button().pressed.emit()
	_check(gs.progress.compare_runs.is_empty(), "progress: a Healthy test is not a condition comparison")
	var steps: Array[int] = []
	for id: String in ["diabetes", "anemia", "pancreas", "asthma"]:
		_select(panel, id)
		panel.run_button().pressed.emit()
		steps.append(gs.progress.compare_runs.size())
		if id != "asthma":
			_check(not gs.progress.is_complete(), "progress: not complete after the %s test" % id)
	_check(steps == [1, 2, 3, 4] and gs.progress.is_complete(), "progress: four real button presses, one per profile, earn the step")
	var cols: int = panel.number_buttons().size() / 4
	panel.run_button().pressed.emit()
	_check(panel.number_buttons().size() / 4 == cols, "progress: pressing Run standard test again adds no column")
	panel.again_button().pressed.emit()
	_check(panel.number_buttons().size() / 4 == mini(cols + 1, CompareModel.MAX_SHOWN), "progress: Run another trial adds a column (up to five shown)")
	# what-if zoom: the number opens the module drawn with THAT profile, labelled hypothetical
	_select(panel, "asthma")
	var only_asthma: bool = true
	for id2: String in CompareModel.PROFILES:
		only_asthma = only_asthma and panel.pick_button(id2).button_pressed == (id2 == "asthma")
	_check(only_asthma and panel.model.selected == "asthma", "scene: choosing a profile shows exactly that profile pressed")
	var words_ok: bool = true
	var one_group: bool = true
	var group: ButtonGroup = panel.pick_button("healthy").button_group
	for id3: String in CompareModel.PROFILES:
		var pbtn: Button = panel.pick_button(id3)
		words_ok = words_ok and pbtn.text.ends_with("(selected)") == (id3 == "asthma")
		one_group = one_group and pbtn.button_group == group and group != null
	_check(words_ok and one_group, "scene: the chosen profile also says (selected) in its text, and all five share one ButtonGroup")
	var asthma_num: Button = null
	for b: Button in panel.number_buttons():
		if String(b.get_meta("key")).begins_with("num_o2_breath_asthma_0"):
			asthma_num = b
	_check(asthma_num != null, "zoom: the asthma O2-per-breath number is on screen")
	asthma_num.pressed.emit()
	await process_frame
	_check(body.nav.current() == "respiratory" and body.nav.breadcrumb() == "Body > Compare > Respiratory system", "zoom: the breath number opens the respiratory module via Compare")
	_check(String(body.resolved["profile"]) == "asthma" and bool(body.resolved["hypothetical"]), "zoom: it is drawn with the asthma profile and flagged hypothetical")
	var resp: ModuleAdapter = body.adapter("respiratory")
	_check(resp.visible and _label_texts(resp).contains("Hypothetical"), "zoom: the module says Hypothetical")
	body.go_back()
	await process_frame
	_check(body.nav.current() == "compare" and panel.visible, "zoom: Back returns to Compare")
	_check(String(body.resolved["profile"]) == "healthy" and not bool(body.resolved["hypothetical"]) and not _label_texts(resp).contains("Hypothetical"), "zoom: back in the body views the Elyse-bound draw returns, neutral and unlabelled")
	# Elyse's own results never appear in the comparison
	var leak: bool = false
	for n: Node in panel.find_children("*", "Label", true, false):
		var t: String = (n as Label).text.to_lower()
		leak = leak or t.contains("elyse")
	_check(not leak and not bool(gs.gate()["open"]), "guard: no Elyse text in the panel and her gate stays shut")
	main.queue_free()


func _label_texts(node: Node) -> String:
	var out: String = ""
	for n: Node in node.find_children("*", "Label", true, false):
		out += (n as Label).text + "\n"
	return out

