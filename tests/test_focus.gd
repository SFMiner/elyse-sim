extends SceneTree
## Phase 5 step 3 (keyboard): for every lesson, and for every visible tab of it, each control that can take focus is
## reached by walking Tab from the first one (Godot's focus order), the walk gets to the "Leave game" button and does not
## loop inside a tab (no keyboard trap), every such control has a name (its text, or accessibility_name), and Tab on the
## "Leave game" button leaves the game. The focus ring is checked against the theme the game really runs with.
## Lessons 2.7 and 3.5 are also run with the Lab Report open (a fixture release hash and injected progress, never a code).

const EXPECTED_CHECKS: int = 30
const LESSONS: Array[String] = ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]
const FIXTURE_CODE: String = "GateFixtureCode7890"

var _pass: int = 0
var _fail: int = 0
var _controls_seen: int = 0
var _classes: Dictionary = {}
var _ring_fail: Array[String] = []
var _ring_worst: float = 99.0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	await _focus_checks()
	print("INFO focusable controls checked: %d, classes: %s, worst live ring contrast %.1f:1" % [_controls_seen, str(_classes), _ring_worst])
	print("focus tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _focus_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	var exit_button: Button = null
	for b: Node in main.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("Leave game"):
			exit_button = b as Button
	_check(exit_button != null and exit_button.focus_mode == Control.FOCUS_ALL, "the Leave game button exists and takes focus")
	for id: String in LESSONS:
		gs.set_lesson(id)
		await process_frame
		var report: Dictionary = await _walk_lesson(tabs, exit_button)
		_check(bool(report["ok"]), "lesson %s: %s" % [id, String(report["why"])])
	_check(_ring_fail.is_empty(), "focus ring: every focusable control in every lesson and tab shows a ring at least 3:1 against its own fill and the panel behind it (worst %.1f:1) %s" % [_ring_worst, str(_ring_fail.slice(0, 4))])
	# the Lab Report open, through the same seam the gate tests use
	gs.release = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + FIXTURE_CODE).sha256_text()}
	gs.lesson.release_code = FIXTURE_CODE
	var full: ProgressStore = ProgressStore.new("")
	full.mark_sort_done()
	for cid: String in ProgressStore.CONDITIONS:
		full.mark_condition_opened(cid)
		full.mark_compare_run(cid)
	gs.progress = full
	for id: String in ["2_7", "3_5"]:
		gs.set_lesson(id)
		await process_frame
		(main.find_child("Lab Report", true, false) as Control).call("rebuild")
		await process_frame
		var report: Dictionary = await _walk_lesson(tabs, exit_button)
		_check(bool(report["ok"]) and bool(report["lab_controls"]), "lesson %s with the Lab Report open: %s (the grid's controls are in the walk)" % [id, String(report["why"])])
	# the detector itself: an unnamed button, and a button whose Tab goes back to itself (a trap), are both caught
	gs.set_lesson("sandbox")
	await process_frame
	tabs.current_tab = 0
	await process_frame
	var plant: Button = Button.new()
	var unnamed: Dictionary = await _walk_lesson(tabs, exit_button, plant)
	_check(not bool(unnamed["ok"]) and String(unnamed["why"]).contains("has no name"), "detector: an unnamed focusable button is caught (%s)" % String(unnamed["why"]).left(60))
	plant.text = "Planted"
	plant.focus_next = NodePath(".")
	var trapped: Dictionary = await _walk_lesson(tabs, exit_button, plant)
	_check(not bool(trapped["ok"]) and String(trapped["why"]).contains("trap"), "detector: a button that traps the Tab key is caught (%s)" % String(trapped["why"]).left(60))
	plant.free()
	_ring_checks(tabs)
	# the live ring check itself: a button with a light fill, drawn with the theme's yellow ring, is caught (about 1.4:1 on white)
	var before_fail: int = _ring_fail.size()
	var worst_before: float = _ring_worst
	var pale: Button = Button.new()
	pale.text = "Pale"
	var pale_fill: StyleBoxFlat = StyleBoxFlat.new()
	pale_fill.bg_color = Color.WHITE
	pale.add_theme_stylebox_override("normal", pale_fill)
	tabs.get_child(0).add_child(pale)
	await process_frame
	_live_ring(pale, "planted")
	_check(_ring_fail.size() == before_fail + 1, "detector: a light button with the yellow ring is caught by the live ring check (%s)" % (str(_ring_fail.back()) if _ring_fail.size() > before_fail else "not caught"))
	_ring_fail.resize(before_fail)
	_ring_worst = worst_before
	pale.queue_free()
	# Tab on the last control leaves the game; Tab on any other does not
	SkHost.leave_count = 0
	exit_button.grab_focus()
	var ev: InputEventAction = InputEventAction.new()
	ev.action = "ui_focus_next"
	ev.pressed = true
	root.push_input(ev, false)
	await process_frame
	_check(SkHost.leave_count == 1, "Tab on the Leave game button leaves the game once")
	SkHost.leave_count = 0
	tabs.get_tab_bar().grab_focus()
	root.push_input(ev, false)
	await process_frame
	_check(SkHost.leave_count == 0, "Tab on the tab bar does not leave the game")
	SkHost.leave_count = 0
	var esc: InputEventAction = InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc, false)
	await process_frame
	_check(SkHost.leave_count == 1, "Escape leaves the game once")
	_check(_controls_seen > 150, "the walk was not vacuous (%d focusable controls checked)" % _controls_seen)
	main.queue_free()


## Walks every visible tab of the current lesson. Returns {ok, why, lab_controls}.
func _walk_lesson(tabs: TabContainer, exit_button: Button, plant: Control = null) -> Dictionary:
	var problems: Array[String] = []
	var lab_controls: bool = false
	var total: int = 0
	for i: int in tabs.get_tab_count():
		if tabs.is_tab_hidden(i):
			continue
		if plant != null and plant.get_parent() != null:   # a tab can free its children when it is hidden, so take the plant out first
			plant.get_parent().remove_child(plant)
		tabs.current_tab = i
		await process_frame
		await process_frame
		if plant != null:   # a test plant is moved into each tab in turn
			if plant.get_parent() != null:
				plant.get_parent().remove_child(plant)
			var holder: Node = tabs.get_child(i)
			(holder.get_child(0) if holder is ScrollContainer else holder).add_child(plant)
			await process_frame
		var title: String = tabs.get_tab_title(i)
		var cands: Array[Control] = []
		for n: Node in tabs.get_child(i).find_children("*", "Control", true, false):
			var c: Control = n as Control
			if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and (c as BaseButton).disabled):
				cands.append(c)
		total += cands.size()
		for c: Control in cands:
			_live_ring(c, title)
		_controls_seen += cands.size()
		if title == "Lab Report" and not cands.is_empty():
			lab_controls = true
		for c: Control in cands:
			_classes[c.get_class()] = int(_classes.get(c.get_class(), 0)) + 1
			if _name_of(c) == "":
				problems.append("%s: a %s has no name" % [title, c.get_class()])
		# the walk: from the tab bar (where Tab arrives from the head) to the Leave game button
		var seen: Dictionary = {}
		var cur: Control = tabs.get_tab_bar()
		var steps: int = 0
		while cur != null and steps < 400 and not seen.has(cur):
			seen[cur] = true
			if cur == exit_button:
				break
			cur = cur.find_next_valid_focus()
			steps += 1
		if not seen.has(exit_button):
			problems.append("%s: the walk never reaches Leave game (a keyboard trap after %d steps)" % [title, steps])
		for c: Control in cands:
			if not seen.has(c):
				problems.append("%s: '%s' (%s) is not reached by Tab" % [title, _name_of(c), c.get_class()])
	if plant != null and plant.get_parent() != null:
		plant.get_parent().remove_child(plant)
	return {"ok": problems.is_empty(), "why": ("every focusable control in %d is named and reached by Tab, and the walk ends at Leave game" % total) if problems.is_empty() else "; ".join(problems.slice(0, 4)), "lab_controls": lab_controls}


func _name_of(c: Control) -> String:
	if c.accessibility_name != "":
		return c.accessibility_name
	if c is Button:
		return (c as Button).text
	if c is TabBar:
		return "tabs"
	if c is ScrollContainer or c is ScrollBar:
		return "scroll"
	return c.tooltip_text


## The focus ring: every focusable class drawn has a "focus" style that is not empty, at least 2 px wide, and its colour is
## at least 3:1 against the control's own background (WCAG 1.4.11).
func _ring_checks(tabs: TabContainer) -> void:
	var worst: float = 99.0
	var worst_panel: float = 99.0
	var empty: Array[String] = []
	for cls: String in ["Button", "CheckBox", "CheckButton"]:
		var probe: Control = ClassDB.instantiate(cls) as Control
		root.add_child(probe)
		var focus: StyleBox = probe.get_theme_stylebox("focus")
		var normal: StyleBox = probe.get_theme_stylebox("normal")
		if focus == null or focus is StyleBoxEmpty or not (focus is StyleBoxFlat) or (focus as StyleBoxFlat).border_width_left < 3:
			empty.append(cls)
		elif normal is StyleBoxFlat:
			var bg: Color = (normal as StyleBoxFlat).bg_color
			var under: Color = RenderingServer.get_default_clear_color()
			var shown: Color = Color(under.r * (1.0 - bg.a) + bg.r * bg.a, under.g * (1.0 - bg.a) + bg.g * bg.a, under.b * (1.0 - bg.a) + bg.b * bg.a)
			worst = minf(worst, _contrast((focus as StyleBoxFlat).border_color, shown))
			worst_panel = minf(worst_panel, _contrast((focus as StyleBoxFlat).border_color, under))
		probe.queue_free()
	_check(empty.is_empty(), "focus ring: Button, CheckBox and CheckButton each have a focus outline at least 3 px wide %s" % str(empty))
	_check(worst >= 3.0, "focus ring: the outline is at least 3:1 against the control's own background (worst %.1f:1)" % worst)
	_check(worst_panel >= 3.0, "focus ring: the outline is at least 3:1 against the panel behind the control (worst %.1f:1)" % worst_panel)
	var tab_focus: StyleBox = tabs.get_theme_stylebox("tab_focus")
	_check(tab_focus != null and not (tab_focus is StyleBoxEmpty), "focus ring: the tab bar draws a focus style")


## The live check: the ring this control really draws (theme and overrides), against the colour of its own fill and of the
## nearest painted thing behind it (an ancestor Panel / PanelContainer, else the clear colour). A two-tone ring (a dark halo
## round a light line) passes if either tone reaches 3:1 on each.
func _live_ring(c: Control, title: String) -> void:
	var focus: StyleBox = c.get_theme_stylebox("tab_focus" if c is TabBar else "focus")
	if focus == null or focus is StyleBoxEmpty:
		if not (c is ScrollContainer or c is ScrollBar or c is TabBar or c is Slider):
			_ring_fail.append("%s: a %s draws no ring" % [title, c.get_class()])
		return
	if not (focus is StyleBoxFlat):
		return
	var f: StyleBoxFlat = focus as StyleBoxFlat
	var tones: Array[Color] = [f.border_color]
	if f.shadow_size > 0 and f.shadow_color.a >= 0.9:
		tones.append(f.shadow_color)
	var behind: Color = RenderingServer.get_default_clear_color()
	var n: Node = c.get_parent()
	while n != null:
		if n is Panel or n is PanelContainer:
			var sb: StyleBox = (n as Control).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a >= 0.99:
				behind = (sb as StyleBoxFlat).bg_color
				break
		n = n.get_parent()
	var fill: Color = behind
	var normal: StyleBox = c.get_theme_stylebox("normal") if c is BaseButton else null
	if normal is StyleBoxFlat and (normal as StyleBoxFlat).bg_color.a >= 0.99:
		fill = (normal as StyleBoxFlat).bg_color
	for bg: Color in [fill, behind]:
		var best: float = 0.0
		for t: Color in tones:
			best = maxf(best, _contrast(t, bg))
		_ring_worst = minf(_ring_worst, best)
		if best < 3.0:
			_ring_fail.append("%s: '%s' (%s) ring %.1f:1" % [title, _name_of(c), c.get_class(), best])
			return
	if f.border_width_left < 3 and not (f.shadow_size > 0):
		_ring_fail.append("%s: '%s' (%s) ring is %d px" % [title, _name_of(c), c.get_class(), f.border_width_left])


static func _luminance(c: Color) -> float:
	var f: Callable = func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
