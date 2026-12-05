extends SceneTree
## The three anatomy-module adapters. Each reads a snapshot and draws it; none may change it, keep time,
## or draw a different frame for the same snapshot. Slices are added module by module.

const EXPECTED_CHECKS: int = 85
var _pass: int = 0
var _fail: int = 0
var _runner: TrialRunner = null


## Art loaded through ArtLib: the final art if it exists, else a recorded placeholder.
func _via_artlib(rel: String) -> bool:
	return ResourceLoader.exists(ArtLib.FINAL_DIR + rel) or ArtLib.placeholders_used.has(rel)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


## A snapshot of `profile_id` stopped at `tick` (the model is stepped, never faked).
func _snap(profile_id: String, seed_value: int, tick: int) -> Dictionary:
	var model: PhysiologyModel = PhysiologyModel.new()
	model.reset(_runner.config, _runner.profile(profile_id), seed_value)
	for i: int in tick:
		model.step()
	return model.snapshot()


func _count(items: Array, kind: String) -> int:
	var n: int = 0
	for d: Variant in items:
		if String((d as Dictionary)["kind"]) == kind:
			n += 1
	return n


func _digestive() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 470)
	root.add_child(host)
	var ad: DigestiveAdapter = DigestiveAdapter.new()
	ad.size = host.size
	host.add_child(ad)
	await process_frame
	var healthy_end: Dictionary = _snap("healthy", 11, 200)
	var before: Dictionary = healthy_end.duplicate(true)
	ad.bind_snapshot(healthy_end)
	_check(healthy_end == before, "digestive: binding a snapshot does not change it")
	var first: Dictionary = ad.draw_data()
	ad.bind_snapshot(healthy_end)
	_check(ad.draw_data() == first, "digestive: same snapshot twice gives the same frame")
	var other: DigestiveAdapter = DigestiveAdapter.new()
	other.size = host.size
	host.add_child(other)
	await process_frame
	other.bind_snapshot(healthy_end.duplicate(true))
	_check(other.draw_data() == first, "digestive: a fresh adapter draws the same frame from the same snapshot")
	var g_healthy: int = _count(first["dots"], "glucose")
	var a_healthy: int = _count(first["dots"], "amino_acid")
	_check(g_healthy >= 12 and a_healthy >= 12, "digestive: a healthy meal ends with nearly all nutrient dots (%d, %d)" % [g_healthy, a_healthy])
	_check((first["waste"] as Array).is_empty(), "digestive: healthy run leaves no waste at the colon")
	var pancreas_end: Dictionary = _snap("pancreas", 11, 200)
	ad.bind_snapshot(pancreas_end)
	var pd: Dictionary = ad.draw_data()
	_check(_count(pd["dots"], "glucose") < g_healthy, "digestive: pancreas profile has fewer glucose dots")
	_check(_count(pd["dots"], "amino_acid") < a_healthy, "digestive: pancreas profile has fewer amino acid dots")
	_check(_count(pd["waste"], "starch") > 0 and _count(pd["waste"], "protein") > 0, "digestive: pancreas profile shows starch and protein waste")
	var diabetes_end: Dictionary = _snap("diabetes", 11, 200)
	ad.bind_snapshot(diabetes_end)
	_check(_count(ad.draw_data()["dots"], "glucose") == g_healthy, "digestive: diabetes digests like healthy (the gate is later)")
	_check(ad.draw_data()["shape"] == 6, "digestive: finished meal is the last carrot picture")
	# dots follow the meal, the token follows the run
	ad.bind_snapshot(_snap("healthy", 11, 0))
	var d0: Dictionary = ad.draw_data()
	_check(int(d0["shape"]) == 1 and (d0["dots"] as Array).is_empty(), "digestive: at tick 0 the carrot is whole and there are no dots")
	ad.bind_snapshot(_snap("healthy", 11, 20))
	_check((ad.draw_data()["dots"] as Array).is_empty(), "digestive: no nutrient dots before the small intestine")
	var p_a: Vector2 = ad.draw_data()["token_pos"]
	ad.bind_snapshot(_snap("healthy", 11, 100))
	var p_b: Vector2 = ad.draw_data()["token_pos"]
	_check(p_a != p_b, "digestive: the carrot moves along the gut as the run goes on")
	_check(p_a.distance_to(ad.anchor("mouth")) < 200.0 and p_b.y > p_a.y, "digestive: the carrot starts near the mouth and goes down")
	# alpha moves the carrot within a tick, never changes the counts
	ad.bind_snapshot(_snap("healthy", 11, 100), 0.0)
	var pos_0: Vector2 = ad.draw_data()["token_pos"]
	var dots_0: int = (ad.draw_data()["dots"] as Array).size()
	ad.bind_snapshot(_snap("healthy", 11, 100), 0.8)
	_check(ad.draw_data()["token_pos"] != pos_0 and (ad.draw_data()["dots"] as Array).size() == dots_0, "digestive: alpha moves the carrot, not the counts")
	# the seed moves the dots but not how many there are
	var s1: Dictionary = _snap("healthy", 11, 200)
	var s2: Dictionary = s1.duplicate(true)
	s2["seed"] = 12345
	ad.bind_snapshot(s1)
	var da: Dictionary = ad.draw_data()
	ad.bind_snapshot(s2)
	var db: Dictionary = ad.draw_data()
	_check((da["dots"] as Array).size() == (db["dots"] as Array).size() and da["dots"] != db["dots"], "digestive: the seed changes where dots sit, not how many")
	# enzymes: a pancreas run is flagged slow, a healthy one is not
	ad.bind_snapshot(_snap("healthy", 11, 100))
	_check(ad.enzyme_factor().x >= 0.85 and ad.enzyme_factor().y >= 0.85, "digestive: healthy enzymes read as normal")
	var status: Label = ad.get_child(ad.get_child_count() - 2) as Label
	_check(status.text.contains("working normally"), "digestive: status text says enzymes work normally")
	ad.bind_snapshot(_snap("pancreas", 11, 100))
	_check(ad.enzyme_factor().x < 0.85 and ad.enzyme_factor().y < 0.85, "digestive: pancreas enzymes read as slower")
	_check(status.text.contains("slower than normal"), "digestive: status text says enzymes are slower")
	# options
	var hypo: Label = ad.get_child(ad.get_child_count() - 1) as Label
	ad.set_view_options({"hypothetical": true})
	_check(hypo.text.begins_with("Hypothetical"), "digestive: hypothetical option shows the label")
	ad.set_view_options({"hypothetical": false})
	_check(hypo.text == "", "digestive: no label when not hypothetical")
	var targets: Array[Control] = ad.focus_targets()
	_check(targets.size() == 12, "digestive: twelve organ buttons in the focus order")
	var all_focus: bool = true
	for t: Control in targets:
		all_focus = all_focus and t.focus_mode == Control.FOCUS_ALL
	_check(all_focus, "digestive: every organ button is keyboard reachable")
	ad.set_view_options({"labels": false})
	_check(not (ad.map_labels()[0] as Button).visible, "digestive: labels option hides the map labels")
	ad.set_view_options({"labels": true})
	# layout at 1180x470 and 1180x360: no label outside the frame, none on top of another, names fit
	var lay: Dictionary = await _labels_ok(ad, host)
	_check(lay["inside"], "digestive: every organ label sits inside the frame at 1180x470 and 1180x360")
	_check(lay["overlaps"] == 0, "digestive: no two organ labels overlap (%d pairs)" % lay["overlaps"])
	_check(lay["fits"], "digestive: every organ name fits its label at 1180x470 and 1180x360")
	_check(lay["list_ok"], "digestive: the keyboard list is inside the frame, 44 px tall, one line per name, no overlap")
	var zoomed: Array[String] = []
	ad.zoom_requested.connect(func(t: String) -> void: zoomed.append(t))
	(ad._buttons["small_intestine"] as Button).pressed.emit()
	_check(zoomed == ["villus"], "digestive: the small intestine asks for the villus view")
	_check(ad.path("gut").size() > 100 and ad.path("gut")[0] == Vector2(265.7, 138.2), "digestive: path gut runs from the mouth start")
	_check(ad.anchor("small_intestine") == Vector2(ad._system.station_pos(3)), "digestive: anchor small_intestine is the station")
	_check(_via_artlib("digestive/digestive_background.png"), "digestive: map art comes through ArtLib")
	host.queue_free()


func _scan_for(dir: String, needle: String) -> Array[String]:
	var hits: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd" and FileAccess.get_file_as_string(dir.path_join(f)).contains(needle):
			hits.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		hits.append_array(_scan_for(dir.path_join(d), needle))
	return hits


func _respiratory() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 470)
	root.add_child(host)
	var ad: RespiratoryAdapter = RespiratoryAdapter.new()
	ad.size = host.size
	host.add_child(ad)
	await process_frame
	var mid_in: Dictionary = _snap("healthy", 11, 3)
	var before: Dictionary = mid_in.duplicate(true)
	ad.bind_snapshot(mid_in)
	_check(mid_in == before, "respiratory: binding a snapshot does not change it")
	var first: Dictionary = ad.draw_data()
	ad.bind_snapshot(mid_in)
	_check(ad.draw_data() == first, "respiratory: same snapshot twice gives the same frame")
	var other: RespiratoryAdapter = RespiratoryAdapter.new()
	other.size = host.size
	host.add_child(other)
	await process_frame
	other.bind_snapshot(mid_in.duplicate(true))
	_check(other.draw_data() == first, "respiratory: a fresh adapter draws the same frame from the same snapshot")
	_check(bool(first["outline"]) and ad.outline_shown(), "respiratory: the dotted outline is drawn whenever the module is shown")
	ad.visible = false
	_check(not ad.outline_shown() and not bool(ad.draw_data()["outline"]), "respiratory: no outline while the module is hidden")
	ad.visible = true
	host.size = Vector2(1180, 360)
	ad.size = host.size
	await process_frame
	_check(ad.outline_shown() and ad.size.y == 360.0, "respiratory: the outline is also drawn at the 360 px frame")
	host.size = Vector2(1180, 470)
	ad.size = host.size
	await process_frame
	var dots: Array = first["dots"]
	_check(dots.size() > 5 and _count(dots, "oxygen") == dots.size(), "respiratory: breathing in shows oxygen dots only (%d)" % dots.size())
	ad.bind_snapshot(_snap("healthy", 11, 0))
	_check((ad.draw_data()["dots"] as Array).is_empty() and int(ad.draw_data()["breath"]) == 1 and int(ad.draw_data()["phase"]) == 0, "respiratory: tick 0 is the start of breath 1, no dots")
	var out_dots: Array = []
	for tk: int in range(8, 14):
		ad.bind_snapshot(_snap("healthy", 11, tk))
		if int(ad.draw_data()["phase"]) == 1 and not (ad.draw_data()["dots"] as Array).is_empty():
			out_dots = ad.draw_data()["dots"]
			break
	_check(not out_dots.is_empty() and _count(out_dots, "carbon_dioxide") == out_dots.size(), "respiratory: breathing out shows carbon dioxide dots only")
	ad.bind_snapshot(_snap("healthy", 11, 200))
	_check((ad.draw_data()["dots"] as Array).is_empty() and float(ad.draw_data()["amount"]) == 0.0, "respiratory: a finished run has no dots and relaxed lungs")
	ad.bind_snapshot(_snap("healthy", 11, 100))
	_check(int(ad.draw_data()["breath"]) == 8, "respiratory: tick 100 of 200 is breath 8 of 14")
	_check(_status_text(ad).contains("Breath 8 of 14"), "respiratory: status text names the breath")
	var asthma: Dictionary = _snap("asthma", 11, 3)
	ad.bind_snapshot(_snap("healthy", 11, 3))
	var h_count: int = int(ad.draw_data()["dot_count"])
	var h_amount: float = float(ad.draw_data()["amount"])
	ad.bind_snapshot(asthma)
	_check(int(ad.draw_data()["dot_count"]) < h_count, "respiratory: asthma profile brings fewer oxygen dots per breath")
	_check(float(ad.draw_data()["amount"]) < h_amount, "respiratory: asthma profile moves the lungs less")
	_check(_status_text(ad).contains("lungs move less"), "respiratory: status text explains the smaller breath")
	ad.bind_snapshot(_snap("anemia", 11, 3))
	_check(int(ad.draw_data()["dot_count"]) == h_count, "respiratory: anemia breathes like healthy (the blood differs later)")
	ad.bind_snapshot(_snap("healthy", 11, 3), 0.0)
	var a0: float = float(ad.draw_data()["amount"])
	ad.bind_snapshot(_snap("healthy", 11, 3), 0.9)
	_check(float(ad.draw_data()["amount"]) != a0, "respiratory: alpha moves the breath within a tick")
	_check(GasCloud.COL_OXYGEN == Color("#0072B2") and GasCloud.COL_CARBON_DIOXIDE == Color("#6B6B6B"), "respiratory: gas dots use the reserved oxygen and carbon dioxide colours")
	_check(_far_from_reserved(RespiratoryAdapter.SYSTEM_COLOUR, [Color("#0072B2"), Color("#6B6B6B")]) , "respiratory: overlay violet is not close to oxygen blue or carbon dioxide grey")
	var s1: Dictionary = _snap("healthy", 11, 3)
	var s2: Dictionary = s1.duplicate(true)
	s2["seed"] = 777
	ad.bind_snapshot(s1)
	var da: Dictionary = ad.draw_data()
	ad.bind_snapshot(s2)
	_check(da["dots"] != ad.draw_data()["dots"], "respiratory: the seed changes where the dots drift")
	var hypo: Label = ad.get_child(ad.get_child_count() - 1) as Label
	ad.set_view_options({"hypothetical": true})
	_check(hypo.text.begins_with("Hypothetical"), "respiratory: hypothetical option shows the label")
	var targets: Array[Control] = ad.focus_targets()
	var all_focus: bool = true
	for t: Control in targets:
		all_focus = all_focus and t.focus_mode == Control.FOCUS_ALL
	_check(targets.size() == 11 and all_focus, "respiratory: eleven organ buttons, all keyboard reachable")
	var lay: Dictionary = await _labels_ok(ad, host)
	_check(lay["inside"], "respiratory: every organ label sits inside the frame at 1180x470 and 1180x360")
	_check(lay["overlaps"] == 0, "respiratory: no two organ labels overlap (%d pairs)" % lay["overlaps"])
	_check(lay["fits"], "respiratory: every organ name fits its label at 1180x470 and 1180x360")
	_check(lay["list_ok"], "respiratory: the keyboard list is inside the frame, 44 px tall, one line per name, no overlap")
	var zoomed: Array[String] = []
	ad.zoom_requested.connect(func(t: String) -> void: zoomed.append(t))
	(ad._buttons["bronchioles"] as Button).pressed.emit()
	_check(zoomed == ["alveolus"], "respiratory: the bronchioles ask for the alveolus view")
	_check(ad.path("airway").size() > 100 and ad.anchor("bronchioles") == ad._system.station_pos(5), "respiratory: path airway and anchor bronchioles exist")
	_check(_via_artlib("respiratory/base.png"), "respiratory: map layers come through ArtLib")
	host.queue_free()


## The name wraps at the label's width and still fits its box (the same wrap the Label does).
func _text_fits(font: Font, text: String, box: Vector2, font_size: int = 13) -> bool:
	var wrapped: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, box.x - 6.0, font_size)
	return wrapped.x <= box.x - 6.0 + 0.5 and wrapped.y <= box.y - 4.0   # half a pixel for rounding in the wrap


func _circulatory() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 470)
	root.add_child(host)
	var ad: CirculatoryAdapter = CirculatoryAdapter.new()
	ad.size = host.size
	host.add_child(ad)
	await process_frame
	var healthy: Dictionary = _snap("healthy", 11, 100)
	var before: Dictionary = healthy.duplicate(true)
	ad.bind_snapshot(healthy)
	_check(healthy == before, "circulatory: binding a snapshot does not change it")
	var first: Dictionary = ad.draw_data()
	ad.bind_snapshot(healthy)
	_check(ad.draw_data() == first, "circulatory: same snapshot twice gives the same frame")
	var other: CirculatoryAdapter = CirculatoryAdapter.new()
	other.size = host.size
	host.add_child(other)
	await process_frame
	other.bind_snapshot(healthy.duplicate(true))
	_check(other.draw_data() == first, "circulatory: a fresh adapter draws the same frame from the same snapshot")
	# cell counts: anemia fewer than healthy = asthma fewer than athlete (review C2)
	var counts: Dictionary = {}
	var loads: Dictionary = {}
	var max_o2: Dictionary = {}
	for pid: String in ["healthy", "anemia", "asthma", "athlete"]:
		ad.bind_snapshot(_snap(pid, 11, 100))
		counts[pid] = int(ad.draw_data()["count"])
		loads[pid] = float(ad.draw_data()["loaded"])
		var best: float = 0.0
		for c: Dictionary in ad.draw_data()["cells"]:
			best = maxf(best, float(c["o2"]))
		max_o2[pid] = best
	_check(counts["anemia"] < counts["healthy"] and counts["healthy"] == counts["asthma"] and counts["asthma"] < counts["athlete"], "circulatory: cell count anemia < healthy = asthma < athlete (%s)" % str(counts))
	_check(absf(loads["anemia"] - loads["healthy"]) < 0.1, "circulatory: anemia cells are as loaded as healthy ones")
	_check(loads["asthma"] < loads["healthy"] - 0.2, "circulatory: asthma cells are less loaded (%.2f vs %.2f)" % [loads["asthma"], loads["healthy"]])
	_check(max_o2["asthma"] < max_o2["healthy"] - 0.15 and max_o2["healthy"] > 0.85, "circulatory: the brightest asthma cell is darker than the brightest healthy cell")
	# plasma: diabetes piles glucose, healthy does not; pancreas sends less in
	ad.bind_snapshot(_snap("healthy", 11, 150))
	var g_h: int = _count(ad.draw_data()["plasma"], "glucose")
	ad.bind_snapshot(_snap("diabetes", 11, 150))
	var g_d: int = _count(ad.draw_data()["plasma"], "glucose")
	_check(g_d > g_h + 3, "circulatory: diabetes piles up glucose dots in the blood (%d vs %d)" % [g_d, g_h])
	_check(_status_has(ad, "Glucose is collecting"), "circulatory: status text mentions glucose collecting")
	ad.bind_snapshot(_snap("pancreas", 11, 150))
	_check(_count(ad.draw_data()["plasma"], "glucose") <= g_h and _count(ad.draw_data()["plasma"], "amino_acid") == 0, "circulatory: pancreas profile does not pile glucose in the blood")
	# dots only add as the amount grows; they never move
	ad.bind_snapshot(_snap("diabetes", 11, 80))
	var early: Array = ad.draw_data()["plasma"]
	ad.bind_snapshot(_snap("diabetes", 11, 150))
	var late: Array = ad.draw_data()["plasma"]
	var same_prefix: bool = early.size() <= late.size()
	for i: int in mini(early.size(), late.size()):
		same_prefix = same_prefix and early[i] == late[i]
	_check(same_prefix, "circulatory: a growing pile adds dots without moving the old ones")
	# cells move with the run
	ad.bind_snapshot(_snap("healthy", 11, 10))
	var c10: Vector2 = ad.draw_data()["cells"][0]["pos"]
	ad.bind_snapshot(_snap("healthy", 11, 60))
	_check(ad.draw_data()["cells"][0]["pos"] != c10, "circulatory: cells travel round the loop as the run goes on")
	# blood colours (review): no blood draw colour near a reserved molecule colour or the respiratory violet
	var reserved: Array = [Color("#56B4E9"), Color("#0072B2"), Color("#6B6B6B"), Color("#E69F00"), Color("#CC79A7"), RespiratoryAdapter.SYSTEM_COLOUR]
	var clear: bool = true
	for k: int in 11:
		clear = clear and _far_from_reserved(CirculatoryData.o2_to_color(float(k) / 10.0), reserved)
	_check(clear, "circulatory: every step of the blood ramp is far from the reserved molecule colours and the respiratory violet")
	_check(_far_from_reserved(CirculatoryData.COLOR_OUTLINE, reserved) and _far_from_reserved(CirculatoryAdapter.SYSTEM_COLOUR, reserved), "circulatory: cell outline and label border are far from the reserved colours")
	var lo: Color = CirculatoryData.COLOR_LOW_O2
	var hi: Color = CirculatoryData.COLOR_HIGH_O2
	_check(lo.r > lo.b * 2.0 and hi.r > hi.b * 2.0 and hi.r > lo.r, "circulatory: both ends of the ramp are red (no blue or purple); rich is the brighter")
	var hypo: Label = ad._hypo
	var targets: Array[Control] = ad.focus_targets()
	var all_focus: bool = true
	for t: Control in targets:
		all_focus = all_focus and t.focus_mode == Control.FOCUS_ALL
	_check(targets.size() == 10 and all_focus, "circulatory: ten station buttons, all keyboard reachable")
	var lay: Dictionary = await _labels_ok(ad, host)
	_check(lay["list_ok"], "circulatory: the keyboard list is inside the frame, 44 px tall, one line per name, no overlap")
	_check(lay["inside"] and lay["overlaps"] == 0 and lay["fits"], "circulatory: station labels inside the frame, none overlapping, names fit at 1180x470 and 1180x360 (%d overlaps)" % lay["overlaps"])
	var zoomed: Array[String] = []
	ad.zoom_requested.connect(func(t: String) -> void: zoomed.append(t))
	(ad._buttons[CirculatoryData.BODY_CAPILLARIES] as Button).pressed.emit()
	(ad._buttons[CirculatoryData.LUNG_CAPILLARIES] as Button).pressed.emit()
	_check(zoomed == ["tissue_cell", "alveolus"], "circulatory: body capillaries open the tissue cells, lung capillaries the alveolus")
	ad.set_view_options({"hypothetical": true})
	_check(hypo.text.begins_with("Hypothetical"), "circulatory: hypothetical option shows the label")
	_check(ad.path("loop").size() > 200 and ad.anchor("right_atrium") == CirculatoryData.station_pos(0), "circulatory: path loop and anchor right_atrium exist")
	_check(_via_artlib("circulatory/circulatory_background.png"), "circulatory: map art comes through ArtLib")
	host.queue_free()


func _status_has(ad: ModuleAdapter, needle: String) -> bool:
	for c: Node in ad.get_children():
		if c is Label and (c as Label).text.contains(needle):
			return true
	return false


## Labels at two frame sizes (the tab's 470 px, and the 360 px the Body tab leaves under the header and its button row (measured: 364)): inside the frame, not overlapping, names fit at the adapter's own label font size.
func _labels_ok(ad: ModuleAdapter, host: Control) -> Dictionary:
	var out: Dictionary = {"inside": true, "overlaps": 0, "fits": true, "list_ok": true}
	var font: Font = ThemeDB.fallback_font
	for h: float in [470.0, 360.0]:
		host.size = Vector2(1180, h)
		ad.size = host.size
		await process_frame
		await process_frame
		var targets: Array[Control] = ad.map_labels()
		for i: int in targets.size():
			var r: Rect2 = Rect2(targets[i].position, targets[i].size)
			out["inside"] = bool(out["inside"]) and Rect2(Vector2.ZERO, ad.size).encloses(r)
			var nl: Label = targets[i].get_node("Name") as Label
			out["fits"] = bool(out["fits"]) and _text_fits(nl.get_theme_default_font(), nl.text, r.size, nl.get_theme_font_size("font_size"))
			for j: int in range(i + 1, targets.size()):
				if r.intersects(Rect2(targets[j].position, targets[j].size)):
					out["overlaps"] = int(out["overlaps"]) + 1
		# the keyboard list: inside the frame, 44 px tall, no overlap, each name on one line
		var lst: Array[Control] = ad.focus_targets()
		for i: int in lst.size():
			var lr: Rect2 = Rect2(ad._list.position + lst[i].position, lst[i].size)
			var one_line: float = (lst[i] as Button).get_theme_default_font().get_string_size((lst[i] as Button).text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			out["list_ok"] = bool(out["list_ok"]) and Rect2(Vector2.ZERO, ad.size).encloses(lr) and lr.size.y >= 44.0 and one_line <= lr.size.x - 16.0
			for j: int in range(i + 1, lst.size()):
				if lr.intersects(Rect2(ad._list.position + lst[j].position, lst[j].size)):
					out["list_ok"] = false
		# the list must not run into the status text or key below it
		out["list_ok"] = bool(out["list_ok"]) and ad._list.position.y + ad._list.size.y <= ad._caption.position.y
	host.size = Vector2(1180, 470)
	ad.size = host.size
	await process_frame
	return out


func _status_text(ad: ModuleAdapter) -> String:
	for c: Node in ad.get_children():
		if c is Label and (c as Label).text.begins_with("Breath"):
			return (c as Label).text
	return ""


## True when `c` is at least 60 (of 255, summed) from each reserved colour in RGB distance.
func _far_from_reserved(c: Color, reserved: Array) -> bool:
	for r: Color in reserved:
		var d: float = sqrt(pow((c.r - r.r) * 255.0, 2.0) + pow((c.g - r.g) * 255.0, 2.0) + pow((c.b - r.b) * 255.0, 2.0))
		if d < 60.0:
			return false
	return true


func _init() -> void:
	await process_frame
	var seeded_only: Array[String] = _scan_for("res://scripts/modules", "randomize(")
	_check(seeded_only.is_empty(), "modules: no unseeded randomize() in imported code: " + str(seeded_only))
	_runner = TrialRunner.new()
	root.size = Vector2i(1180, 500)
	await _digestive()
	await _respiratory()
	await _circulatory()
	print("adapter tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)
