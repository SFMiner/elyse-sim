extends SceneTree
## Boots Main.tscn and drives the 1.3 evidence sort by keyboard-reachable buttons only.

const EXPECTED_CHECKS: int = 19
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _buttons(node: Node, text: String) -> Array[Button]:
	var out: Array[Button] = []
	for n: Node in node.find_children("*", "Button", true, false):
		var b: Button = n as Button
		if b.text == text:
			out.append(b)
	return out


func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")  # keep tests out of the real user://progress.json
	var scene: PackedScene = load("res://Main.tscn")
	var main: Node = scene.instantiate()
	root.size = Vector2i(1180, 500)
	root.add_child(main)
	await process_frame
	await process_frame
	_check(_buttons(main, "Higher").is_empty(), "no sort cards at 1.2")
	var body12: Node = main.find_child("Body", true, false)
	_check(body12 != null and body12.get_child_count() == 1 and (body12.get_child(0) as Label).text == "Body views are not yet available in this lesson.", "the Body tab at 1.2 says exactly: Body views are not yet available in this lesson.")
	gs.set_lesson("1_3")
	await process_frame
	await process_frame
	var body13: Node = main.find_child("Body", true, false)
	_check(body13 != null and body13.get_child_count() == 1 and (body13.get_child(0) as Label).text == "Body views are not yet available in this lesson.", "the Body tab at 1.3 says exactly: Body views are not yet available in this lesson.")
	var ups: Array[Button] = _buttons(main, "Higher")
	var downs: Array[Button] = _buttons(main, "Lower")
	_check(ups.size() == 5 and downs.size() == 5, "five Higher and five Lower buttons")
	var reachable: bool = true
	for b: Button in ups + downs:
		reachable = reachable and b.focus_mode == Control.FOCUS_ALL
	_check(reachable, "all sort buttons take keyboard focus")
	var rule: Array[Button] = _buttons(main, "Rule out")
	_check(rule.size() == 2 and rule[0].disabled, "rule out disabled before sort")
	var guard: int = 0
	while not gs.board.is_sort_correct() and guard < 30:
		guard += 1
		# find a Higher button that is enabled on a card with more data than the one above
		var done: bool = false
		for i: int in range(gs.board.order.size() - 1, 0, -1):
			var id_hi: String = gs.board.order[i]
			var id_lo: String = gs.board.order[i - 1]
			if _days(gs, id_hi) > _days(gs, id_lo):
				var key: String = "up_" + id_hi
				for b: Button in _buttons(main, "Higher"):
					if b.get_meta("key") == key and not b.disabled:
						b.grab_focus()
						b.pressed.emit()
						done = true
				break
		await process_frame
		await process_frame
		if not done:
			break
	_check(gs.board.is_sort_correct(), "sort done through the buttons")
	await process_frame
	var focus: Control = root.gui_get_focus_owner()
	_check(focus is Button, "focus kept on a button after a move")
	rule = _buttons(main, "Rule out")
	_check(not rule[0].disabled and not rule[1].disabled, "rule out enabled after sort")
	rule[0].pressed.emit()
	await process_frame
	await process_frame
	_check(gs.board.status_of("sleep") == EvidenceBoard.Status.RULED_OUT, "sleep ruled out via button")
	# journal shows tiles at 1.3
	var jv: Node = main.find_child("Journal", true, false)
	_check(jv != null and jv.get_child_count() >= 6, "journal view built")
	# lab report locked before 2.7
	var lab: Node = main.find_child("Lab Report", true, false)
	_check(lab != null and (lab.get_child(0) as Label).text == "The Lab Report is not yet available in this lesson.", "lab report locked at 1.3")
	var leave_before: int = SkHost.leave_count
	var ev: InputEventAction = InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	_check(SkHost.leave_count == leave_before + 1, "Escape calls leave_game")
	gs.set_lesson("2_6")
	await process_frame
	await process_frame
	_check(_all_text(main).find("Glucose") == -1 and (lab.get_child(0) as Label).text == "The Lab Report is not yet available in this lesson.", "no lab values shown at 2.6")
	gs.set_lesson("2_2")
	await process_frame
	await process_frame
	_check(_all_text(main).find("Dr. Walker") >= 0 or _all_text(main).find("From: Dr. Walker") >= 0, "2.2 doctor message shown")
	var opens: Array[Button] = _buttons(main, "Open")
	_check(opens.size() == 4, "four Open buttons on the condition cards at 2.2")
	for ob: Button in opens:
		ob.pressed.emit()
	await process_frame
	await process_frame
	_check(gs.progress.conditions_opened.size() == 4, "Open buttons record progress")
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	var lab_text: String = (lab.get_child(0) as Label).text
	_check(lab_text.contains("released by your teacher") and not lab_text.to_lower().contains("diabetes"), "lab report locked at 2.7 without a release code")
	var fixture: String = "UiFixtureCode123456"
	gs.release = {"algo": "sha256", "prefix": "x|", "hash": ("x|" + fixture).sha256_text()}
	gs.lesson.release_code = fixture
	gs.lesson.projection = true
	gs.set_lesson("2_7")
	await process_frame
	await process_frame
	_check((lab.get_child(0) as Label).text.contains("Lab Report is open"), "lab report opens with the code plus projection mode")
	print("ui tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _days(gs: Node, id: String) -> int:
	for it: Variant in gs.patient.evidence_items():
		if String((it as Dictionary)["id"]) == id:
			return int((it as Dictionary)["days"])
	return -1


## All label and button text under `node`, except the Body tab: it names molecules for everyone (the tissue gates),
## and its neutrality for Elyse is checked in test_gates.gd and test_adapters.gd.
func _all_text(node: Node) -> String:
	var s: String = ""
	for n: Node in node.find_children("*", "Label", true, false):
		if not _in_body_tab(n):
			s += (n as Label).text + "
"
	for n: Node in node.find_children("*", "Button", true, false):
		if not _in_body_tab(n):
			s += (n as Button).text + "
"
	return s


func _in_body_tab(n: Node) -> bool:
	var p: Node = n.get_parent()
	while p != null:
		if p.name == "Body":
			return true
		p = p.get_parent()
	return false
