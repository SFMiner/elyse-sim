extends SceneTree
## Phase 5 step 4 (motion): what moves by itself. For every lesson and every visible tab, the tab is opened, every enabled
## button in it is pressed once in turn (this reaches Look inside, Rest / Jog at Jog, Repair after Next step and the rest),
## and after each press the game runs 8 simulated seconds with no input (Engine.time_scale is raised so it takes well under
## a second). At the end of those 8 s nothing may still be moving: no node processing every frame outside the allow list,
## no running Tween, no playing AnimationPlayer or AnimatedSprite2D, no running Timer.
## Anything that loops (a heartbeat, a breathing gauge) counts as moving, even if it never ends.

const EXPECTED_CHECKS: int = 29
const LESSONS: Array[String] = ["1_2", "1_3", "2_1", "2_2", "2_3", "2_4", "2_5", "2_6", "2_7", "3_1", "3_2", "3_3", "3_4", "3_5", "sandbox"]
const SETTLE_SECONDS: float = 8.0
const TIME_SCALE: float = 40.0
## Engine nodes and the page frame that process every frame without drawing anything that moves.
const ALLOWED_PROCESSORS: Array[String] = ["FrameFit"]

var _pass: int = 0
var _fail: int = 0
var _pressed: int = 0
var _tabs_seen: int = 0
var _found: Dictionary = {}


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	await _motion_checks()
	print("INFO tabs visited: %d, buttons pressed: %d" % [_tabs_seen, _pressed])
	print("motion tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _motion_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	for id: String in LESSONS:
		gs.set_lesson(id)
		await process_frame
		var problems: Array[String] = await _visit_lesson(tabs)
		_check(problems.is_empty(), "lesson %s: nothing moves by itself 8 s after any tab or button press (%s)" % [id, "; ".join(problems.slice(0, 4))])
	_check(_tabs_seen > 60, "the visit was not vacuous (%d tabs)" % _tabs_seen)
	_check(_pressed > 100, "the visit was not vacuous (%d buttons pressed)" % _pressed)
	await _detector_checks()
	await _reduced_motion_checks()
	for k: String in _found:
		print("INFO still moving after 8 s: %s x%d" % [k, int(_found[k])])
	main.queue_free()


## The detector itself: a node that processes every frame, a running Tween and a running Timer are each caught.
func _detector_checks() -> void:
	var holder: Node = Node.new()
	root.add_child(holder)
	var looper: Node2D = Node2D.new()
	looper.set_process(true)
	holder.add_child(looper)
	var tw: Tween = looper.create_tween().set_loops()
	tw.tween_property(looper, "rotation", 1.0, 0.5)
	var timer: Timer = Timer.new()
	root.add_child(timer)
	timer.start(100.0)
	await process_frame
	var found: Array[String] = _moving_now()
	var text: String = ", ".join(found)
	_check(text.contains("Node2D processing every frame"), "detector: a node processing every frame is caught (%s)" % text.left(80))
	_check(text.contains("running Tween"), "detector: a looping Tween is caught")
	_check(text.contains("Timer running"), "detector: a running Timer is caught")
	tw.kill()
	holder.queue_free()
	timer.queue_free()
	await process_frame


## Reduced motion: end states, nothing taken away.
func _reduced_motion_checks() -> void:
	var views: Dictionary = {"circulatory": CirculatoryMapView, "digestive": DigestiveMapView, "respiratory": RespiratoryMapView}
	for k: String in views:
		for reduced: bool in [false, true]:
			Motion.override = reduced
			var v: Node = (views[k] as GDScript).new() as Node
			root.add_child(v)
			await process_frame
			if k == "digestive":
				v.call("setup", DigestiveSystem.new())
			elif k == "respiratory":
				v.call("setup", RespiratorySystem.new())
			v.call("set_highlight", 1)
			var still: bool = not v.is_processing()
			var marked: bool = int(v.get("_highlight")) == 1
			if reduced:
				_check(still and marked and is_equal_approx(float(v.get("_pulse")), float(v.get("PULSE_SECONDS"))), "reduced motion: the %s map's highlight is a still ring, and the item is still marked" % k)
			else:
				_check(v.is_processing() and marked, "control: with motion on, the %s map's highlight pulses" % k)
			v.queue_free()
			await process_frame
	var waits: Array[float] = []
	var labels: Array[bool] = []
	for reduced: bool in [false, true]:
		Motion.override = reduced
		var t: FoodToken = FoodToken.new()
		root.add_child(t)
		await process_frame
		waits.append(t.on_arrive(DigestiveSystem.SMALL_INTESTINE))
		await process_frame
		if reduced:
			_check(get_processed_tweens().is_empty(), "reduced motion: the food token runs no Tween after arriving at the small intestine")
		labels.append(bool(t.get("_label").visible))
		t.queue_free()
		await process_frame
	_check(is_equal_approx(waits[0], waits[1]), "reduced motion: the pacing of the digestion steps does not change (%.1f s both)" % waits[0])
	_check(labels[1], "reduced motion: the nutrient label stays up instead of fading out unread")
	Motion.override = null


func _visit_lesson(tabs: TabContainer) -> Array[String]:
	var problems: Array[String] = []
	for i: int in tabs.get_tab_count():
		if tabs.is_tab_hidden(i):
			continue
		tabs.current_tab = i
		await process_frame
		await process_frame
		_tabs_seen += 1
		var title: String = tabs.get_tab_title(i)
		problems.append_array(await _settle("%s (just opened)" % title))
		var buttons: Array[BaseButton] = []
		for n: Node in tabs.get_child(i).find_children("*", "BaseButton", true, false):
			var b: BaseButton = n as BaseButton
			if b.is_visible_in_tree() and not b.disabled and not (b is Button and (b as Button).text.begins_with("Leave game")):
				buttons.append(b)
		for b: BaseButton in buttons:
			if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
				continue
			var label: String = (b as Button).text if b is Button else b.name
			b.pressed.emit()
			_pressed += 1
			await process_frame
			problems.append_array(await _settle("%s / %s" % [title, label.left(24)]))
	return problems


## Runs 8 simulated seconds, then lists what is still moving.
func _settle(where: String) -> Array[String]:
	Engine.time_scale = TIME_SCALE
	var start: int = Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - start) / 1000000.0 * TIME_SCALE < SETTLE_SECONDS:
		await process_frame
	Engine.time_scale = 1.0
	var moving: Array[String] = _moving_now()
	var out: Array[String] = []
	for m: String in moving:
		_found[m] = int(_found.get(m, 0)) + 1
		out.append("%s: %s" % [where, m])
	return out


func _moving_now() -> Array[String]:
	var out: Array[String] = []
	var tweens: int = get_processed_tweens().size()
	if tweens > 0:
		out.append("%d running Tween(s)" % tweens)
	_scan(root, out)
	return out


func _scan(n: Node, out: Array[String]) -> void:
	for c: Node in n.get_children():
		if c is Window:
			continue
		var cname: String = String(c.get_script().get_global_name()) if c.get_script() != null else c.get_class()
		if cname == "":
			cname = c.get_class()
		if c.is_processing() and not ALLOWED_PROCESSORS.has(cname) and c.get_parent() != root:
			out.append("%s processing every frame" % cname)
		if c is AnimationPlayer and (c as AnimationPlayer).is_playing():
			out.append("%s playing" % cname)
		if c is AnimatedSprite2D and (c as AnimatedSprite2D).is_playing():
			out.append("%s playing" % cname)
		if c is Timer and not (c as Timer).is_stopped():
			out.append("Timer running")
		_scan(c, out)
