extends SceneTree
## Tabs that are not open yet in a lesson are hidden, not shown with a "not yet" message. The visible tab titles of every lesson
## match this table exactly (written here independently of the shell's own table); the sandbox shows all of them. A lesson change
## that hides the tab being looked at lands on the Evidence board; a jump request into a hidden tab does nothing; keyboard
## tab cycling never lands on a hidden tab.

const EXPECTED_CHECKS: int = 12
const ALL: Array[String] = ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog", "Repair", "Limiting factor"]
const SHOWN: Dictionary = {
	"1_2": ["Evidence Board"],
	"1_3": ["Evidence Board", "Journal"],
	"2_1": ["Evidence Board", "Journal", "Body"],
	"2_2": ["Evidence Board", "Journal", "Body"],
	"2_3": ["Evidence Board", "Journal", "Body"],
	"2_4": ["Evidence Board", "Journal", "Body"],
	"2_5": ["Evidence Board", "Journal", "Body"],
	"2_6": ["Evidence Board", "Journal", "Body"],
	"2_7": ["Evidence Board", "Journal", "Lab Report", "Body"],
	"3_1": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog"],
	"3_2": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog"],
	"3_3": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog", "Repair"],
	"3_4": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog", "Repair"],
	"3_5": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog", "Repair", "Limiting factor"],
	"sandbox": ["Evidence Board", "Journal", "Lab Report", "Body", "Rest / Jog", "Repair", "Limiting factor"],
}

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _visible(tabs: TabContainer) -> Array[String]:
	var out: Array[String] = []
	for i: int in tabs.get_tab_count():
		if not tabs.is_tab_hidden(i):
			out.append(tabs.get_tab_title(i))
	return out


func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	_check(tabs.get_tab_count() == 7, "the shell has seven tabs in all")
	var bad: Array[String] = []
	for lid: String in SHOWN:
		gs.set_lesson(lid)
		await process_frame
		if _visible(tabs) != (SHOWN[lid] as Array):
			bad.append("%s: %s" % [lid, str(_visible(tabs))])
	_check(bad.is_empty(), "every lesson shows exactly its tabs %s" % str(bad))
	_check(ALL.size() == 7 and (SHOWN["sandbox"] as Array) == ALL, "the sandbox shows every tab")
	# 1.2 shows one tab, and the tab bar is still there
	gs.set_lesson("1_2")
	await process_frame
	_check(_visible(tabs) == ["Evidence Board"] and tabs.tabs_visible, "Lesson 1.2: one tab, and the tab bar stays")
	# a lesson change that hides the current tab lands on the Evidence board
	gs.set_lesson("2_2")
	await process_frame
	tabs.current_tab = main.find_child("Body", true, false).get_index()
	await process_frame
	gs.set_lesson("1_2")
	await process_frame
	_check(tabs.get_tab_title(tabs.current_tab) == "Evidence Board", "2.2 on Body, then 1.2: lands on Evidence Board")
	gs.set_lesson("3_5")
	await process_frame
	tabs.current_tab = main.find_child("Limiting", true, false).get_index()
	await process_frame
	gs.set_lesson("2_2")
	await process_frame
	_check(tabs.get_tab_title(tabs.current_tab) == "Evidence Board", "3.5 on Limiting factor, then 2.2: lands on Evidence Board")
	# a jump into a hidden tab changes nothing
	gs.set_lesson("1_3")
	await process_frame
	tabs.current_tab = 1
	await process_frame
	var before: int = tabs.current_tab
	gs.view_requested.emit("activity")
	gs.view_requested.emit("activity_athlete")
	gs.view_requested.emit("membrane")
	gs.view_requested.emit("digestive")
	await process_frame
	_check(tabs.current_tab == before and tabs.get_tab_title(tabs.current_tab) == "Journal", "1.3: jump requests into Rest / Jog and Body change nothing")
	# the jump still works when the tab is open
	gs.set_lesson("3_1")
	await process_frame
	tabs.current_tab = 0
	gs.view_requested.emit("activity")
	await process_frame
	_check(tabs.get_tab_title(tabs.current_tab) == "Rest / Jog", "3.1: a jump into Rest / Jog works once it is open")
	gs.set_lesson("2_2")
	await process_frame
	tabs.current_tab = 0
	gs.view_requested.emit("membrane")
	await process_frame
	_check(tabs.get_tab_title(tabs.current_tab) == "Body", "2.2: a jump into Body works once it is open")
	# keyboard cycling (Ctrl+Tab / Ctrl+Shift+Tab) never lands on a hidden tab
	var landed_hidden: Array[String] = []
	var moved: int = 0
	for lid2: String in ["1_3", "2_2", "2_7", "3_1", "3_3", "sandbox"]:
		gs.set_lesson(lid2)
		await process_frame
		tabs.current_tab = 0
		tabs.get_tab_bar().grab_focus()
		for action: String in ["ui_right", "ui_left"]:
			for k: int in 9:
				var ev: InputEventAction = InputEventAction.new()
				ev.action = action
				ev.pressed = true
				var was: int = tabs.current_tab
				root.push_input(ev, false)
				await process_frame
				if tabs.current_tab != was:
					moved += 1
				if tabs.is_tab_hidden(tabs.current_tab):
					landed_hidden.append("%s/%s" % [lid2, action])
		# Ctrl+Tab and Ctrl+Shift+Tab, when the engine delivers them to the tab container
		for shift: bool in [false, true]:
			for k3: int in 9:
				var kev: InputEventKey = InputEventKey.new()
				kev.keycode = KEY_TAB
				kev.physical_keycode = KEY_TAB
				kev.ctrl_pressed = true
				kev.shift_pressed = shift
				kev.pressed = true
				Input.parse_input_event(kev)
				await process_frame
				await process_frame
				if tabs.is_tab_hidden(tabs.current_tab):
					landed_hidden.append("%s/ctrl-tab" % lid2)
	_check(landed_hidden.is_empty() and moved > 10, "keyboard tab cycling (arrows on the tab bar, Ctrl+Tab) never lands on a hidden tab (%d arrow moves made) %s" % [moved, str(landed_hidden)])
	# select_next_available / previous_available agree
	gs.set_lesson("2_2")
	await process_frame
	tabs.current_tab = 0
	var path: Array[String] = []
	for k2: int in 4:
		tabs.select_next_available()
		path.append(tabs.get_tab_title(tabs.current_tab))
	_check(path == ["Journal", "Body", "Body", "Body"], "select_next_available steps over hidden tabs and stops at the last visible one (%s)" % str(path))
	# no visible tab says it is not available
	var msgs: Array[String] = []
	for lid3: String in SHOWN:
		gs.set_lesson(lid3)
		await process_frame
		for i2: int in tabs.get_tab_count():
			if tabs.is_tab_hidden(i2):
				continue
			tabs.current_tab = i2
			await process_frame
			for n: Node in tabs.get_child(i2).find_children("*", "Label", true, false):
				if (n as Label).is_visible_in_tree() and (n as Label).text.contains("not yet available"):
					msgs.append("%s/%s" % [lid3, tabs.get_tab_title(i2)])
	_check(msgs.is_empty(), "no visible tab shows a 'not yet available' message %s" % str(msgs))
	print("tab tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)
