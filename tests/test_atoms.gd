extends SceneTree
## Lesson 3.2 (Phase 4 step 3): the atom layout (the same 36 atoms regroup), the mitochondrion view's three steps,
## its constant atom counter, the energy glow and carbon dioxide trail, wording, layout, and the zoom from a cell.

const EXPECTED_CHECKS: int = 67
const BANNED_WORDS: Array[String] = ["atp", "ribosome", "ribosomes", "glycolysis", "energy transfer", "energy stored", "energy storage"]
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]
const COUNTER: String = "Atoms before: 36. Atoms after: 36. Carbon 6, hydrogen 12, oxygen 18, in every step."

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _has_banned(text: String) -> bool:
	var t: String = " " + text.to_lower().replace(".", " ").replace(",", " ").replace(":", " ") + " "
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


func _labels(node: Node) -> Array[String]:
	var out: Array[String] = []
	for n: Node in node.find_children("*", "Label", true, false):
		out.append((n as Label).text)
	return out


func _init() -> void:
	await process_frame
	_layout_checks()
	await _view_checks()
	await _scene_checks()
	print("atoms tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _layout_checks() -> void:
	var lay: AtomLayout = AtomLayout.new()
	var ids: Dictionary = {}
	for a: Dictionary in lay.atoms:
		ids[int(a["id"])] = true
	_check(lay.atoms.size() == 36 and ids.size() == 36, "layout: 36 distinct atoms")
	_check(lay.count("C") == 6 and lay.count("H") == 12 and lay.count("O") == 18, "layout: carbon 6, hydrogen 12, oxygen 18")
	var before: Dictionary = lay.groups("before")
	var after: Dictionary = lay.groups("after")
	_check(before.size() == 7 and after.size() == 12, "layout: 7 groups before (1 glucose, 6 oxygen), 12 after (6 carbon dioxide, 6 water)")
	var f: Dictionary = AtomLedger.FORMULAS
	_check(before["glucose"] == f["glucose"], "layout: the glucose group is C6 H12 O6")
	var o2_ok: bool = true
	var co2_ok: bool = true
	var h2o_ok: bool = true
	for k: int in 6:
		o2_ok = o2_ok and before["oxygen_%d" % k] == f["oxygen"]
		co2_ok = co2_ok and after["carbon_dioxide_%d" % k] == f["carbon_dioxide"]
		h2o_ok = h2o_ok and after["water_%d" % k] == f["water"]
	_check(o2_ok, "layout: six oxygen molecules, O2 each")
	_check(co2_ok, "layout: six carbon dioxide molecules, CO2 each")
	_check(h2o_ok, "layout: six water molecules, H2O each")
	var tot_b: Dictionary = {"C": 0, "H": 0, "O": 0}
	var tot_a: Dictionary = {"C": 0, "H": 0, "O": 0}
	for g: String in before:
		for e: String in AtomLedger.ELEMENTS:
			tot_b[e] += int(before[g][e])
	for g2: String in after:
		for e2: String in AtomLedger.ELEMENTS:
			tot_a[e2] += int(after[g2][e2])
	_check(tot_b == tot_a and tot_b == {"C": 6, "H": 12, "O": 18}, "layout: the groups before and after hold the same atoms")
	_check(AtomLedger.atoms(AtomLedger.REACTANTS)["O"] == float(lay.count("O")), "layout: the picture's oxygen count equals the ledger's")
	# every atom keeps its element and is in exactly one group in each grouping; positions are separate and inside the box
	var apart_ok: bool = true
	var inside_ok: bool = true
	var moves_ok: bool = true
	for state: int in [0, 1, 2]:
		for i: int in lay.atoms.size():
			var pi: Vector2 = lay.position_in(i, state)
			var ri: float = float(AtomLayout.RADIUS[String(lay.atoms[i]["element"])])
			inside_ok = inside_ok and pi.x - ri >= -0.001 and pi.y - ri >= -0.001 and pi.x + ri <= AtomLayout.BOX.x + 0.001 and pi.y + ri <= AtomLayout.BOX.y + 0.001
			if state == 1:
				continue
			for j: int in range(i + 1, lay.atoms.size()):
				var rj: float = float(AtomLayout.RADIUS[String(lay.atoms[j]["element"])])
				apart_ok = apart_ok and pi.distance_to(lay.position_in(j, state)) >= ri + rj - 0.001
	for i2: int in lay.atoms.size():
		moves_ok = moves_ok and (lay.atoms[i2]["from"] as Vector2).distance_to(lay.atoms[i2]["to"] as Vector2) > 0.05
	_check(apart_ok, "layout: no two atoms overlap before or after")
	_check(inside_ok, "layout: every atom sits inside the box in all three steps")
	_check(moves_ok, "layout: every atom moves to a new place (nothing is created or destroyed)")
	_check(lay.position_in(0, 0).is_equal_approx(lay.atoms[0]["from"]) and lay.position_in(0, 2).is_equal_approx(lay.atoms[0]["to"]) and lay.position_in(0, 1).is_equal_approx((lay.atoms[0]["from"] as Vector2).lerp(lay.atoms[0]["to"] as Vector2, 0.5)), "layout: step 1 is the start, step 3 the end, step 2 halfway")
	# lineage: every carbon from glucose; every water oxygen from an O2 molecule; every water hydrogen from glucose; each
	# carbon dioxide's oxygens are one of glucose's and one of an O2 molecule; each carbon dioxide's carbon is from glucose
	var carbon_ok: bool = true
	var water_o_ok: bool = true
	var water_h_ok: bool = true
	var co2_o_ok: bool = true
	var o2_split_ok: bool = true
	var from_o2: Dictionary = {}
	var co2_o: Dictionary = {}
	for a2: Dictionary in lay.atoms:
		var el: String = String(a2["element"])
		var before_g: String = String(a2["before"])
		var after_g: String = String(a2["after"])
		if el == "C":
			carbon_ok = carbon_ok and before_g == "glucose" and after_g.begins_with("carbon_dioxide")
		elif after_g.begins_with("water"):
			if el == "O":
				water_o_ok = water_o_ok and before_g.begins_with("oxygen_")
				from_o2[before_g] = int(from_o2.get(before_g, 0)) + 1
			else:
				water_h_ok = water_h_ok and before_g == "glucose"
		elif el == "O":
			if not co2_o.has(after_g):
				co2_o[after_g] = []
			(co2_o[after_g] as Array).append(before_g.begins_with("oxygen_"))
	for g: String in co2_o:
		var kinds: Array = co2_o[g]
		co2_o_ok = co2_o_ok and kinds.size() == 2 and kinds.count(true) == 1 and kinds.count(false) == 1
	for k: String in from_o2:
		o2_split_ok = o2_split_ok and int(from_o2[k]) == 1
	_check(carbon_ok, "layout: every carbon starts in glucose and ends in a carbon dioxide")
	_check(water_o_ok and from_o2.size() == 6 and o2_split_ok, "layout: every water's oxygen comes from an O2 molecule (one atom from each of the six)")
	_check(water_h_ok, "layout: every water's hydrogens come from glucose")
	_check(co2_o_ok and co2_o.size() == 6, "layout: each carbon dioxide's two oxygens are one of glucose's and one from an O2 molecule")


func _view_checks() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 364)
	root.add_child(host)
	var v: MitochondrionView = MitochondrionView.new()
	v.size = host.size
	host.add_child(v)
	await process_frame
	await process_frame
	_check(v.state == 0 and v.caption_label().text == MitochondrionView.CAPTIONS[0], "view: starts at Before")
	_check(v.counter_label().text == COUNTER and v.counter_text() == COUNTER, "view: the counter reads 36 and 36, carbon 6, hydrogen 12, oxygen 18 (worked out from the layout)")
	var counter_same: bool = true
	var energy: Array[bool] = []
	var trail: Array[bool] = []
	var captions: Array[String] = []
	for i: int in 3:
		v.step_button(i).pressed.emit()
		counter_same = counter_same and v.counter_label().text == COUNTER
		energy.append(v.energy_shown())
		trail.append(v.trail_shown())
		captions.append(v.caption_label().text)
	_check(counter_same, "view: the counter is the same in all three steps")
	_check(energy == [false, false, true], "view: energy is shown as released only in After")
	_check(trail == [false, false, true], "view: the carbon dioxide trail appears only in After")
	_check(captions == MitochondrionView.CAPTIONS, "view: each step has its caption")
	_check(v.trail_note().text.contains("not only carbon dioxide") and v.trail_note().text.contains("oxygen that was not used"), "view: the breath out is not described as only carbon dioxide")
	_check(MitochondrionView.TRAIL == ["Cell", "Blood", "Lungs", "Out with the breath"], "view: the trail runs cell, blood, lungs, out")
	v.step_button(0).pressed.emit()
	_check(v.next_button().text == "Next step" and not v.next_button().disabled, "view: Next step is available at Before")
	v.next_button().pressed.emit()
	_check(v.state == 1 and v.step_button(1).text.ends_with("(selected)") and not v.step_button(0).text.ends_with("(selected)"), "view: Next step goes to Regrouping and says (selected)")
	v.next_button().pressed.emit()
	_check(v.state == 2 and v.next_button().disabled, "view: Next step reaches After and then switches off")
	var group: ButtonGroup = v.step_button(0).button_group
	_check(group != null and v.step_button(1).button_group == group and v.step_button(2).button_group == group, "view: the three step buttons share one group")
	v.set_cell("Brain cell")
	_check(_labels(v).any(func(t: String) -> bool: return t == "Inside the brain cell:"), "view: the title names the cell")
	# before and after captions never bring carbon dioxide or water in from outside
	_check(not MitochondrionView.CAPTIONS[0].to_lower().contains("carbon dioxide") and not MitochondrionView.CAPTIONS[0].to_lower().contains("water") and MitochondrionView.CAPTIONS[0].contains("have entered"), "view: Before shows only glucose and oxygen entering; carbon dioxide and water appear only after the regrouping")
	# guard: only the three steps and Next
	var keys: Array[String] = []
	for n: Node in v.find_children("*", "BaseButton", true, false):
		keys.append(String((n as BaseButton).get_meta("key", "")))
	keys.sort()
	_check(keys == ["step_0", "step_1", "step_2", "step_next"], "guard: the only controls are the three steps and Next step")
	var banned: int = 0
	for cls: String in ["Slider", "SpinBox", "LineEdit", "TextEdit", "Timer", "CheckBox", "CheckButton", "Tree", "ItemList", "OptionButton"]:
		banned += v.find_children("*", cls, true, false).size()
	_check(banned == 0, "guard: no sliders, entry fields, timers, drop-downs or list tools")
	var focus_ok: bool = true
	for c: Control in v.focus_targets():
		focus_ok = focus_ok and c.focus_mode == Control.FOCUS_ALL
	_check(v.focus_targets().size() == 4 and focus_ok, "view: the four buttons take keyboard focus")
	# wording
	var words_ok: bool = true
	var all_text: Array[String] = []
	all_text.append_array(MitochondrionView.CAPTIONS)
	all_text.append_array(MitochondrionView.TRAIL)
	all_text.append(MitochondrionView.TRAIL_NOTE)
	all_text.append(MitochondrionView.TRAIL_WAIT)
	all_text.append_array(_labels(v))
	for b: Button in v.find_children("*", "Button", true, false):
		all_text.append(b.text)
	for t: String in all_text:
		words_ok = words_ok and not _has_banned(t) and not _names_condition(t)
	_check(words_ok, "wording: no ATP, ribosome, glycolysis, 'energy transfer' or 'energy stored', and no condition named")
	_check(MitochondrionView.CAPTIONS[2].contains("Energy is released"), "wording: the end step says energy is released")
	# layout at both Body-tab heights
	host.queue_free()
	await process_frame
	for height: int in [364, 470]:
		var h2: Control = Control.new()
		h2.size = Vector2(1180, height)
		root.add_child(h2)
		var v2: MitochondrionView = MitochondrionView.new()
		v2.size = h2.size
		h2.add_child(v2)
		await process_frame
		for st: int in [0, 2]:
			v2.set_state(st)
			await process_frame
			await process_frame
			var tag: String = "%d px, step %d" % [height, st + 1]
			var bounds: Rect2 = Rect2(Vector2.ZERO, h2.size)
			var inside: bool = true
			for n2: Node in v2.find_children("*", "Control", true, false):
				var c2: Control = n2 as Control
				if c2.is_visible_in_tree() and c2.get_global_rect().size.x > 0.0:
					inside = inside and bounds.grow(0.5).encloses(c2.get_global_rect())
			_check(inside, "%s: every control fits inside the frame" % tag)
			var btns: Array[Control] = v2.focus_targets()
			var big: bool = true
			var apart: bool = true
			for i3: int in btns.size():
				var r: Rect2 = btns[i3].get_global_rect()
				big = big and r.size.y >= 44.0 and r.size.x >= 44.0
				for j3: int in range(i3 + 1, btns.size()):
					apart = apart and not r.intersects(btns[j3].get_global_rect())
			_check(big and apart, "%s: buttons at least 44 px and not overlapping" % tag)
			var whole: bool = true
			for l: Label in [v2.counter_label(), v2.caption_label(), v2.trail_note()]:
				whole = whole and l.size.y + 0.5 >= l.get_minimum_size().y and l.get_line_count() == l.get_visible_line_count()
			_check(whole, "%s: the counter, caption and trail note are whole (no cut-off lines)" % tag)
			var small: float = v2.atom_scale() * float(AtomLayout.RADIUS["H"])
			_check(small >= 6.5, "%s: the smallest atom (hydrogen) is at least 6.5 px in radius (%.1f)" % [tag, small])
		h2.queue_free()
		await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var lessons: LessonProfile = LessonProfile.load_from()
	var nav: ZoomNav = ZoomNav.new()
	var refuse_ok: bool = true
	var allow_ok: bool = true
	for lid: String in ["1_2", "2_1", "2_7", "3_1"]:
		lessons.set_lesson(lid)
		refuse_ok = refuse_ok and not nav.zoom_to("mitochondrion", lessons) and nav.current() == "body"
	for lid2: String in ["3_2", "3_3", "3_5", "sandbox"]:
		lessons.set_lesson(lid2)
		nav.reset()
		allow_ok = allow_ok and nav.zoom_to("mitochondrion", lessons) and nav.current() == "mitochondrion"
	_check(refuse_ok and allow_ok, "nav: the mitochondrion is refused before Lesson 3.2 and open from 3.2 and in the sandbox")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("3_1")
	await process_frame
	await process_frame
	var body: Node = main.find_child("Body", true, false)
	_check(body.mito_view == null and not body.cell_view.inside_enabled, "scene: no mitochondrion view and no Look inside buttons at Lesson 3.1")
	gs.set_lesson("3_2")
	await process_frame
	await process_frame
	body = main.find_child("Body", true, false)
	var tabs: TabContainer = body.get_parent() as TabContainer
	tabs.current_tab = body.get_index()
	await process_frame
	_check(body.mito_view != null and body.cell_view.inside_enabled, "scene: Lesson 3.2 builds the mitochondrion view and the Look inside buttons")
	body.jump("tissue_cell")
	await process_frame
	await process_frame
	var cv: TissueCellView = body.cell_view
	var big: bool = true
	var inside: bool = true
	var holder: Control = cv.get_parent() as Control
	for cid: String in ["brain", "leg_muscle", "arm_muscle_injured"]:
		var b: Button = cv.inside_button(cid)
		big = big and b.get_global_rect().size.y >= 44.0 and b.text == "Look inside"
	for n: Node in cv.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
			inside = inside and holder.get_global_rect().grow(0.5).encloses(c.get_global_rect())
	_check(big, "scene: each of the three cells has a Look inside button of at least 44 px")
	_check(inside, "scene: the cell view with switches and Look inside fits the real Body frame (%.0f px tall)" % holder.size.y)
	# the picker bar must fit 1180 px with every possible breadcrumb (a long one used to widen it past the frame)
	var crumb_ok: bool = true
	var font: Font = body._crumb.get_theme_font("font")
	var crumbs: Array[String] = ["Body > Tissue cells > Mitochondrion"]
	for t0: String in ["digestive", "respiratory", "circulatory", "villus", "alveolus", "membrane"]:
		crumbs.append("Body > Compare > %s" % ZoomNav.NAMES[t0])
	for cr: String in crumbs:
		crumb_ok = crumb_ok and font.get_string_size(cr, HORIZONTAL_ALIGNMENT_LEFT, -1, body.PICKER_FONT).x <= body.CRUMB_WIDTH - 4.0
	_check(crumb_ok, "scene: every breadcrumb fits the crumb's fixed width, so the picker bar cannot grow past the frame")
	_check(body.get_combined_minimum_size().x <= 1180.0, "scene: the Body tab fits 1180 px wide (%.0f)" % body.get_combined_minimum_size().x)
	cv.inside_button("brain").pressed.emit()
	await process_frame
	await process_frame
	_check(body.nav.current() == "mitochondrion" and body.nav.breadcrumb() == "Body > Tissue cells > Mitochondrion" and body.mito_view.visible and not cv.visible, "scene: Look inside opens the mitochondrion by the zoom path")
	_check(body.mito_view.state == 0 and _labels(body.mito_view).has("Inside the brain cell:"), "scene: it opens at Before, titled with the cell that was chosen")
	var mv: MitochondrionView = body.mito_view
	var mi: bool = true
	for n3: Node in mv.find_children("*", "Control", true, false):
		var c3: Control = n3 as Control
		if c3.is_visible_in_tree() and c3.get_global_rect().size.x > 0.0:
			mi = mi and holder.get_global_rect().grow(0.5).encloses(c3.get_global_rect())
	_check(mi, "scene: the mitochondrion view fits the real Body frame")
	mv.next_button().pressed.emit()
	mv.next_button().pressed.emit()
	_check(mv.state == 2 and mv.energy_shown(), "scene: two presses of Next step reach After, with the energy released")
	body.go_back()
	await process_frame
	_check(body.nav.current() == "tissue_cell" and cv.visible and not mv.visible, "scene: Back returns to the cells")
	cv.inside_button("leg_muscle").pressed.emit()
	await process_frame
	_check(mv.state == 0 and _labels(mv).has("Inside the leg-muscle cell:"), "scene: another cell resets the view to Before and retitles it")
	var no_leak: bool = true
	for t: String in _labels(mv):
		no_leak = no_leak and not _names_condition(t)
	_check(no_leak, "leak: nothing in the mitochondrion view names a condition")
	var all_focus: bool = true
	for c4: Control in cv.focus_targets():
		all_focus = all_focus and c4.focus_mode == Control.FOCUS_ALL
	_check(cv.focus_targets().size() == 15 and all_focus, "scene: three About buttons, three Look inside buttons and nine switches take keyboard focus")
	main.queue_free()
