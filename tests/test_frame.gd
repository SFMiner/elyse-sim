extends SceneTree
## Phase 5 step 2: small frames. FrameFit keeps the UI at least 0.85 CSS px per base px and the view at least 440 base px
## wide; in a small frame a tab that is wider or taller than the view scrolls. Here: the scale maths, and for several view
## sizes (what FrameFit gives a 1180x500, 900x500, 700x420, 560x360 frame and a 360x640 phone at DPR 2) every visible tab
## of the sandbox lesson: the shell itself fits the view, and no visible Label is cut off by its own box in either
## direction (width and height). Wide content is allowed only inside the tab scroller, which is checked to exist.

const EXPECTED_CHECKS: int = 37
const WINDOWS: Array[Array] = [[1180, 500, 1.0], [900, 500, 1.0], [700, 420, 1.0], [560, 360, 1.0], [360, 640, 2.0]]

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
	_math_checks()
	await _layout_checks()
	print("frame tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _math_checks() -> void:
	var base: Vector2 = Vector2(1180, 500)
	_check(FrameFit.view_scale(base, 1.0) == 1.0 and FrameFit.view_size(base, 1.0) == base, "math: the base frame is unchanged (scale 1, view 1180x500)")
	var big: Vector2 = Vector2(2360, 1000)
	_check(FrameFit.view_scale(big, 1.0) == 2.0 and FrameFit.view_size(big, 1.0) == base, "math: a bigger frame of the same shape just scales up")
	var wide: Vector2 = Vector2(1920, 1080)
	_check(is_equal_approx(FrameFit.view_scale(wide, 1.0), 1920.0 / 1180.0), "math: a wide window scales by the fit (what stretch expand did)")
	for w: Array in WINDOWS:
		var win: Vector2 = Vector2(float(w[0]), float(w[1])) * float(w[2])
		var dpr: float = float(w[2])
		var s_css: float = FrameFit.view_scale(win, dpr) / dpr
		_check(s_css >= 0.85 - 0.001 or FrameFit.view_size(win, dpr).x <= FrameFit.MIN_VIEW_WIDTH + 1.0, "math: %dx%d at DPR %s keeps the UI at %.2f CSS px per base px (at least 0.85)" % [w[0], w[1], str(w[2]), s_css])
		_check(FrameFit.view_size(win, dpr).x >= FrameFit.MIN_VIEW_WIDTH - 1.0 or FrameFit.view_size(win, dpr).x >= float(w[0]) / 0.85 - 1.0, "math: %dx%d view is %s base px" % [w[0], w[1], str(FrameFit.view_size(win, dpr))])


func _layout_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	gs.set_lesson("sandbox")
	var shell: Control = main.find_child("TabScroller", true, false).get_parent() as Control
	_check(main.find_child("TabScroller", true, false) is ScrollContainer, "layout: the tabs sit inside a scroller")
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	await _fit_pass(tabs, shell, "sandbox", 40)
	# Lesson 2.7 with the Lab Report open: the densest view after 3.5. Opened through the same seam the gate tests use (a
	# fixture release hash and its fixture code, full injected progress), never the real code.
	var fixture_code: String = "GateFixtureCode7890"
	gs.release = {"algo": "sha256", "prefix": "elyse-release|", "hash": ("elyse-release|" + fixture_code).sha256_text()}
	gs.lesson.release_code = fixture_code
	var full: ProgressStore = ProgressStore.new("")
	full.mark_sort_done()
	for id: String in ProgressStore.CONDITIONS:
		full.mark_condition_opened(id)
		full.mark_compare_run(id)
	gs.progress = full
	gs.set_lesson("2_7")
	await process_frame
	var lab: Control = main.find_child("Lab Report", true, false) as Control   # not typed: naming the class would compile it before the autoload exists
	lab.rebuild()
	await process_frame
	_check(bool(gs.gate()["open"]) and lab.get("grid_view") != null, "layout 2.7: the Lab Report is open and its rule-out grid is built")
	await _fit_pass(tabs, shell, "2.7 open", 30, lab)
	# the detector itself: a Label outside a scroller that cannot scroll sideways is caught; one in a scrolling one is not
	var frame_box: ScrollContainer = ScrollContainer.new()
	frame_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame_box.custom_minimum_size = Vector2(100, 60)
	var inner: Control = Control.new()
	inner.custom_minimum_size = Vector2(600, 20)
	var probe: Label = Label.new()
	probe.text = "far to the right"
	probe.position = Vector2(500, 0)
	inner.add_child(probe)
	frame_box.add_child(inner)
	main.add_child(frame_box)
	await process_frame
	await process_frame
	_check(_cut_off(probe) != "", "detector: a Label past the edge of a scroller that cannot scroll sideways is caught (%s)" % _cut_off(probe))
	frame_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	await process_frame
	await process_frame
	_check(_cut_off(probe) == "", "detector: the same Label in a scroller that can scroll sideways is reachable")
	frame_box.queue_free()
	main.queue_free()

## Every visible tab at every window size: the shell fits and no Label is cut off. `only` limits it to one tab.
func _fit_pass(tabs: TabContainer, shell: Control, tag: String, min_labels: int, only: Control = null) -> void:
	for w: Array in WINDOWS:
		var view: Vector2 = FrameFit.view_size(Vector2(float(w[0]), float(w[1])) * float(w[2]), float(w[2]))
		root.size = Vector2i(view)
		await process_frame
		await process_frame
		var shell_ok: bool = true
		var clipped: Array[String] = []
		var labels_seen: int = 0
		for i: int in tabs.get_tab_count():
			if tabs.is_tab_hidden(i) or (only != null and tabs.get_child(i) != only):
				continue
			tabs.current_tab = i
			await process_frame
			await process_frame
			print("INFO %s view %s tab %s: content needs %s" % [tag, str(view), tabs.get_tab_title(i), str(tabs.get_child(i).get_combined_minimum_size())])
			shell_ok = shell_ok and shell.get_combined_minimum_size().x <= view.x + 0.5 and shell.get_combined_minimum_size().y <= view.y + 0.5
			for n: Node in tabs.get_child(i).find_children("*", "Label", true, false):
				var l: Label = n as Label
				if not l.is_visible_in_tree() or l.text == "":
					continue
				labels_seen += 1
				var why: String = _cut_off(l)
				if why != "":
					clipped.append("%s: '%s' %s" % [tabs.get_tab_title(i), l.text.left(30), why])
		for c: String in clipped:
			print("CLIP at ", view, ": ", c)
		_check(shell_ok, "layout %s %s: the head, scroller and exit button fit the view (the shell never overflows)" % [tag, str(view)])
		_check(clipped.is_empty() and labels_seen > min_labels, "layout %s %s: no visible Label is cut off, width or height (%d labels)" % [tag, str(view), labels_seen])


## Why a Label cannot be read in full, or "" when it can. Controls are never sized below their own minimum, so the only
## way text is cut off is a clipping ancestor: a ScrollContainer that cannot scroll in that direction, or clip_contents.
## The first ancestor that clips a direction decides it: if it scrolls that way the text is reachable, if not the Label
## must sit inside its box.
func _cut_off(l: Label) -> String:
	var r: Rect2 = l.get_global_rect()
	# an autowrap Label can be given a box much taller than its text: only the lines drawn count
	var fs: int = l.get_theme_font_size("font_size")
	var line_h: float = l.get_theme_font("font").get_height(fs) + float(l.get_theme_constant("line_spacing"))
	r.size.y = minf(r.size.y, maxf(1, l.get_line_count()) * line_h)
	var done_x: bool = false
	var done_y: bool = false
	var p: Node = l.get_parent()
	while p != null and p is Control and not (done_x and done_y):
		var c: Control = p as Control
		var box: Rect2 = c.get_global_rect()
		if c is ScrollContainer:
			var sc: ScrollContainer = c as ScrollContainer
			if not done_x:
				done_x = true
				if sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and (r.position.x < box.position.x - 0.5 or r.end.x > box.end.x + 0.5):
					return "cut off sideways by %s (label %s..%s, box %s..%s)" % [c.name, str(r.position.x), str(r.end.x), str(box.position.x), str(box.end.x)]
			if not done_y:
				done_y = true
				if sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and (r.position.y < box.position.y - 0.5 or r.end.y > box.end.y + 0.5):
					return "cut off vertically by %s" % c.name
		elif c.clip_contents:
			if r.position.x < box.position.x - 0.5 or r.end.x > box.end.x + 0.5 or r.position.y < box.position.y - 0.5 or r.end.y > box.end.y + 0.5:
				return "cut off by %s (clip_contents) label %s box %s" % [c.name, str(r), str(box)]
		p = p.get_parent()
	return ""
