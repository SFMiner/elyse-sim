extends SceneTree
## Lesson 3.5 (Phase 4 step 5): "Find the limiting factor", plus the 3.4 athlete profile and the neutral "Case closed" line.
## Model: every card's designed answer against EnergyBalance on every seed, the 15% margin, change H (the answer can be read
## off the numbers a card shows), change I (no cell entry, delivery, diabetes or slow-circulation card), flow, wording.
## Panel and scene: the controls, layout, tab gates, and the athlete in Rest / Jog and Compare from Lesson 3.4.

const EXPECTED_CHECKS: int = 40
const BANNED_WORDS: Array[String] = ["atp", "ribosome", "ribosomes", "glycolysis", "energy transfer", "energy stored", "energy storage"]
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma", "athlete", "healthy", "circulation"]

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


func _find_key(node: Node, key: String) -> Button:
	for n: Node in node.find_children("*", "Button", true, false):
		if n.has_meta("key") and String(n.get_meta("key")) == key:
			return n as Button
	return null


func _all_text(node: Node) -> String:
	var out: String = ""
	for n: Node in node.find_children("*", "Label", true, false):
		out += (n as Label).text + "\n"
	for n: Node in node.find_children("*", "Button", true, false):
		out += (n as Button).text + "\n"
	return out


func _init() -> void:
	await process_frame
	_model_checks()
	await _panel_checks()
	await _scene_checks()
	print("limiting tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _model_checks() -> void:
	var all: LimitingModel = LimitingModel.new(true)
	var plain: LimitingModel = LimitingModel.new(false)
	_check(all.count() == 6 and plain.count() == 5, "cards: six with the athlete, five without")
	var no_athlete: bool = true
	for c: Dictionary in plain.cards():
		no_athlete = no_athlete and String(c["profile"]) != "athlete"
	_check(no_athlete and plain.cards()[0]["id"] == "c1" and all.cards()[5]["id"] == "c6", "cards: athlete cards absent before Lesson 3.4, and the order is fixed")
	var answers_ok: bool = true
	var profiles_ok: bool = true
	var limiter_ok: bool = true
	var margin_ok: bool = true
	var worst: float = 9.0
	var decide_ok: bool = true
	var patterns: Dictionary = {}
	var pattern_ok: bool = true
	for c: Dictionary in all.cards():
		answers_ok = answers_ok and LimitingModel.ANSWERS.has(String(c["answer"])) and String(c["answer"]) != "cell_entry" and String(c["answer"]) != "delivery"
		profiles_ok = profiles_ok and not ["diabetes", "slow_circulation"].has(String(c["profile"]))
		for s: int in LimitingModel.SEEDS:
			var ev: Dictionary = EnergyBalance.evaluate(String(c["profile"]), s, String(c["activity"]), float(c["meal"]))
			limiter_ok = limiter_ok and String(ev["limiter"]) == String(c["answer"])
			var sep: float = LimitingModel.separation(ev)
			worst = minf(worst, sep)
			margin_ok = margin_ok and sep >= LimitingModel.MARGIN
			var shown: Dictionary = LimitingModel.shown(ev)
			decide_ok = decide_ok and LimitingModel.decide(shown) == String(c["answer"])
			var pat: String = LimitingModel.pattern(shown)
			if patterns.has(pat) and String(patterns[pat]) != String(c["answer"]):
				pattern_ok = false
			patterns[pat] = String(c["answer"])
	_check(answers_ok, "change I: every designed answer is one of the four answers, never cell entry or delivery")
	_check(profiles_ok, "change I: no diabetes or slow-circulation card")
	_check(limiter_ok, "every card's designed answer equals EnergyBalance's limiter on all %d seeds" % LimitingModel.SEEDS.size())
	_check(margin_ok, "every card keeps at least %d%% between the binding input and the next on every seed (worst %.2f)" % [roundi(LimitingModel.MARGIN * 100.0), worst])
	_check(decide_ok, "change H: the answer can be read off the numbers a card shows, on every seed")
	_check(pattern_ok, "change H: no two cards with the same visible pattern have different answers")
	var food_ev: Dictionary = all.evidence(all.cards()[2])
	var enz_ev: Dictionary = all.evidence(all.cards()[3])
	_check(float(food_ev["food_broken_down"]) >= float(food_ev["food_eaten"]) * 0.99 and float(enz_ev["food_broken_down"]) < float(enz_ev["food_eaten"]) * 0.8, "change H: Food is little eaten and all broken down; Enzymes is the usual meal with little broken down")
	var covers: Dictionary = {}
	for c: Dictionary in all.cards():
		covers[String(c["answer"])] = true
	_check(covers.size() == 4, "the cards cover all four answers")
	var names_ok: bool = true
	for c: Dictionary in all.cards():
		names_ok = names_ok and String(c["body"]).begins_with("Body ") and not _names_condition(String(c["body"]))
	_check(names_ok, "cards name a body only as Body A, B, ... (a condition name would give the answer away)")
	var a: Dictionary = all.evidence(all.cards()[1])
	var b: Dictionary = LimitingModel.new(true).evidence(LimitingModel.new(true).cards()[1])
	_check(JSON.stringify(a) == JSON.stringify(b), "determinism: the same card gives the same numbers every time")
	# flow
	var m: LimitingModel = LimitingModel.new(false)
	_check(m.index == 0 and not bool(m.check()["correct"]) and not m.solved, "flow: a fresh session starts at card 0, and Check with nothing picked does not solve it")
	m.pick("food")
	var wrong: Dictionary = m.check()
	_check(not bool(wrong["correct"]) and not m.solved and not m.next() and String(wrong["text"]).begins_with("Not this time."), "flow: a wrong answer only nudges, with no advance and no penalty")
	_check(not _has_banned(String(wrong["text"])) and not _names_condition(String(wrong["text"])), "wording: the nudge is neutral and names no condition")
	m.pick("activity")
	var right: Dictionary = m.check()
	_check(bool(right["correct"]) and m.solved and String(right["text"]).begins_with("Yes: Activity."), "flow: the designed answer solves the card")
	_check(not m.pick("food") and m.picked == "activity" and not m.pick("cell_entry"), "flow: a solved card keeps its answer, and only the four answers can be picked")
	_check(m.next() and m.index == 1 and m.picked == "" and not m.solved, "flow: Next card moves on once solved")
	var walked: bool = true
	while not m.is_last():
		m.pick(String(m.current()["answer"]))
		m.check()
		walked = walked and m.next()
	m.pick(String(m.current()["answer"]))
	m.check()
	_check(walked and m.finished() and not m.next() and m.index == 4, "flow: the list is walked in order and ends at the last card")
	m.restart()
	_check(m.index == 0 and not m.solved and m.picked == "", "flow: Start again returns to card 0")
	var texts: String = ""
	for id: String in LimitingModel.ANSWERS:
		texts += String(LimitingModel.NUDGES[id]) + " " + String(LimitingModel.EXPLAIN[id]) + " " + String(LimitingModel.ANSWER_NAMES[id]) + " "
	_check(not _has_banned(texts), "wording: no banned energy words in the answers, nudges or explanations")


func _panel_checks() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1180, 400)
	root.add_child(host)
	var panel: LimitingFactorPanel = LimitingFactorPanel.new(LimitingModel.new(true))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(panel)
	await process_frame
	await process_frame
	var keys: Array[String] = []
	var sliders: int = 0
	var small: bool = true
	for n: Node in panel.find_children("*", "Control", true, false):
		if n is Slider or n is SpinBox or n is OptionButton or n is LineEdit:
			sliders += 1
		if n is Button:
			keys.append(String(n.get_meta("key")))
			small = small and (n as Button).custom_minimum_size.y >= 44.0
	keys.sort()
	_check(sliders == 0 and keys == ["ans_activity", "ans_enzymes", "ans_food", "ans_oxygen", "check", "next_card", "start_again"], "controls: the four answers, Check, Next card and Start again, and no slider or text entry")
	_check(small and panel.focus_targets().size() == 7, "controls: every button is at least 44 px tall and keyboard reachable (7 targets)")
	var ev: Dictionary = panel.model.evidence(panel.model.current())
	var s: Dictionary = LimitingModel.shown(ev)
	_check(panel.value_text("fuel") == "Fuel available: %d" % int(s["fuel"]) and panel.value_text("eaten") == "Food eaten: %d" % int(s["eaten"]) and panel.value_text("in_blood") == "Fuel in the blood: %d" % int(s["in_blood"]), "panel: the card shows fuel, food eaten and fuel in the blood")
	_check(panel.title_label().text == "Card 1 of 6: Body A, Rest" and not _names_condition(_all_text(panel)), "panel: the card is titled by body and activity only, with no condition named")
	_check(panel.next_button().disabled, "panel: Next card is off until the card is solved")
	panel.answer_button("food").pressed.emit()
	panel.check_button().pressed.emit()
	_check(panel.feedback_label().text.begins_with("Not this time.") and panel.answer_button("food").text.ends_with("(selected)") and panel.next_button().disabled, "panel: a wrong answer shows the nudge and the chosen answer says (selected)")
	var all_ok: bool = true
	for i: int in 6:
		panel.answer_button(String(panel.model.current()["answer"])).pressed.emit()
		panel.check_button().pressed.emit()
		all_ok = all_ok and panel.model.solved and panel.feedback_label().text.begins_with("Yes:")
		if i < 5:
			all_ok = all_ok and not panel.next_button().disabled
			panel.next_button().pressed.emit()
	_check(all_ok and panel.model.finished() and panel.feedback_label().text.ends_with("That was the last card."), "panel: six right answers walk every card and end on the last one")
	panel.again_button().pressed.emit()
	_check(panel.model.index == 0 and panel.feedback_label().text == "", "panel: Start again clears the answer and goes back to card 1")
	var inside: bool = true
	for n: Node in panel.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if c.is_visible_in_tree() and c.get_global_rect().size.x > 0.0:
			inside = inside and host.get_global_rect().grow(0.5).encloses(c.get_global_rect())
	_check(inside and panel.get_combined_minimum_size().y <= 364.0, "layout: every control is inside a 1180 px frame, and the panel needs %.0f px of height (limit 364)" % panel.get_combined_minimum_size().y)
	host.queue_free()
	await process_frame


func _scene_checks() -> void:
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	var main: Node = load("res://Main.tscn").instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	gs.set_lesson("3_3")
	await process_frame
	await process_frame
	var tab: Node = main.find_child("Limiting", true, false)
	var tabs: TabContainer = tab.get_parent() as TabContainer
	_check(tab.panel == null and tabs.is_tab_hidden(tab.get_index()), "scene: no puzzle panel, and the Limiting factor tab is hidden, at Lesson 3.3")
	var lessons: LessonProfile = LessonProfile.load_from()
	var rule_ok: bool = true
	var counts: Dictionary = {}
	for lid: String in ["1_2", "2_7", "3_1", "3_3", "3_4", "3_5", "sandbox"]:
		gs.set_lesson(lid)
		await process_frame
		lessons.set_lesson(lid)
		rule_ok = rule_ok and (not tabs.is_tab_hidden(tab.get_index())) == lessons.has_feature("limiting_factor")
		counts[lid] = (tab.panel != null)
	_check(rule_ok and counts["3_4"] == false and counts["3_5"] == true and counts["sandbox"] == true and counts["1_2"] == false, "scene: the Limiting factor tab and panel exist from Lesson 3.5 and in the sandbox, and not before")
	_check(tabs.get_tab_title(tab.get_index()) == "Limiting factor" and tab.panel.model.count() == 6, "scene: Lesson 3.5 titles the tab and offers all six cards")
	_check(not _all_text(tab).contains("Elyse") and not _names_condition(_all_text(tab)), "leak: the puzzle shows no Elyse data and names no condition")
	_check(tabs.get_combined_minimum_size().x <= 1180.0, "scene: seven tabs fit 1180 px wide (%.0f)" % tabs.get_combined_minimum_size().x)
	# the Case closed line and the athlete: absent before 3.4, present from it, committed or not
	var board: Node = main.find_child("Evidence Board", true, false)
	var states: Dictionary = {}
	for lid: String in ["3_3", "3_4", "3_5"]:
		gs.set_lesson(lid)
		await process_frame
		await process_frame
		states[lid] = [_all_text(board).contains("Case closed: Elyse has started treatment."), _find_key(board, "open_athlete") != null]
	_check(states["3_3"] == [false, false] and states["3_4"] == [true, true] and states["3_5"] == [true, true], "scene: the Case closed line and the athlete button appear from Lesson 3.4, without a committed diagnosis")
	_check(not _names_condition("Case closed: Elyse has started treatment.".replace("Elyse", "")) and not _has_banned("Case closed: Elyse has started treatment."), "wording: the Case closed line is neutral and names no condition")
	gs.set_lesson("3_3")
	await process_frame
	await process_frame
	var act: Node = main.find_child("RestJog", true, false)
	_check(not act.panel.model.available_sources().has("athlete") and not main.find_child("Body", true, false).compare.available_profiles().has("athlete") and not act.panel.model.select_source("athlete"), "athlete: unreachable before Lesson 3.4 in Rest / Jog and in Compare")
	gs.set_lesson("3_4")
	await process_frame
	await process_frame
	act = main.find_child("RestJog", true, false)
	var body: Node = main.find_child("Body", true, false)
	_check(act.panel.model.available_sources().has("athlete") and body.compare.available_profiles().has("athlete") and body.compare_panel.pick_button("athlete") != null and body.compare.select("athlete"), "athlete: selectable in Rest / Jog and in Compare from Lesson 3.4")
	board = main.find_child("Evidence Board", true, false)
	_find_key(board, "open_athlete").pressed.emit()
	await process_frame
	await process_frame
	act = main.find_child("RestJog", true, false)
	_check(tabs.current_tab == act.get_index() and act.panel.model.source == "athlete" and act.panel.model.activity == "jog" and bool(act.panel.last["hypothetical"]) and act.panel.who_label().text.begins_with("Hypothetical:"), "athlete: the 3.4 assignment opens Rest / Jog on the athlete at Jog, labelled a what-if")
	main.queue_free()
