class_name EvidenceBoardView
extends ScrollContainer
## Claims, the 1.3 evidence sort (buttons, no dragging needed), and Dr. Walker's messages.

const STATUS_TEXT: Dictionary = {
	EvidenceBoard.Status.OPEN: "Still open",
	EvidenceBoard.Status.SUPPORTED: "Supported",
	EvidenceBoard.Status.RULED_OUT: "Ruled out",
}

## Neutral on purpose: it appears from Lesson 3.4 on whether or not the diagnosis was committed, and names no condition.
const CASE_CLOSED: String = "Case closed: Elyse has started treatment."

var _root: VBoxContainer
var _focus_key: String = ""


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root = VBoxContainer.new()
	_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.add_theme_constant_override("separation", 8)
	add_child(_root)
	GameState.lesson_changed.connect(rebuild)
	GameState.diagnosis_changed.connect(rebuild)
	visibility_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in _root.get_children():
		_root.remove_child(c)
		c.queue_free()
	var lesson: LessonProfile = GameState.lesson
	var board: EvidenceBoard = GameState.board
	_add_heading("What could explain why Elyse is tired?")
	for id: String in board.visible_claims(lesson):
		_add_claim_row(id, lesson, board)
	if lesson.has_feature("evidence_sort"):
		_add_heading("Sort the evidence: most data at the top")
		_add_sort_rows(board)
		if not board.is_sort_correct():
			_add_note("Move cards with Higher and Lower. Evidence from more days of data is better quality.")
		else:
			_add_note("Sorted. A month of daily records is stronger than one night or one meal.")
	for m: Variant in GameState.messages.unlocked(lesson, GameState.gate()):
		_add_message(m)
	if lesson.has_feature("doctor_message_3_4"):
		_add_note(CASE_CLOSED)
	if lesson.has_feature("rest_jog"):
		_add_activity_button()
	if lesson.has_feature("athlete_profile"):
		_add_athlete_button()
	_restore_focus()


func _add_heading(text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	_root.add_child(l)


## The Patient side's entry to Rest / Jog (GDD Scale 1): jumps to the Rest / Jog tab.
func _add_activity_button() -> void:
	var b: Button = Button.new()
	b.text = "Rest / Jog: see Elyse's heart and breath"
	b.custom_minimum_size = Vector2(0, 44)
	b.set_meta("key", "open_activity")
	b.pressed.connect(func() -> void: GameState.view_requested.emit("activity"))
	_root.add_child(b)


## Dr. Walker's 3.4 assignment: opens Rest / Jog on the athlete's body at Jog (a labelled what-if, not Elyse).
func _add_athlete_button() -> void:
	var b: Button = Button.new()
	b.text = "Athlete: see how an athlete's body does at Jog"
	b.custom_minimum_size = Vector2(0, 44)
	b.set_meta("key", "open_athlete")
	b.pressed.connect(func() -> void: GameState.view_requested.emit("activity_athlete"))
	_root.add_child(b)


func _add_note(text: String) -> void:
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(l)


func _add_claim_row(id: String, lesson: LessonProfile, board: EvidenceBoard) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = Label.new()
	l.text = "%s  [%s]" % [board.claim_label(id), STATUS_TEXT[board.status_of(id)]]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	if (id == "sleep" or id == "diet") and board.status_of(id) == EvidenceBoard.Status.OPEN \
			and lesson.has_feature("rule_out_sleep_diet"):
		var b: Button = Button.new()
		b.text = "Rule out"
		b.disabled = not board.can_rule_out(id, lesson)
		b.set_meta("key", "rule_" + id)
		b.pressed.connect(_on_rule_out.bind(id))
		row.add_child(b)
	if board.CONDITION_IDS.has(id) and lesson.has_feature("claims_conditions"):
		var opened: bool = GameState.progress.conditions_opened.has(id)
		var ob: Button = Button.new()
		ob.text = "Card opened" if opened else "Open"
		ob.set_meta("key", "open_" + id)
		ob.pressed.connect(_on_open_card.bind(id))
		row.add_child(ob)
	_root.add_child(row)
	if board.CONDITION_IDS.has(id) and GameState.progress.conditions_opened.has(id):
		_add_note("This card is open. Its detail pages arrive with the comparison view in a later build.")


func _add_sort_rows(board: EvidenceBoard) -> void:
	var items: Dictionary = {}
	for it: Variant in GameState.patient.evidence_items():
		items[String((it as Dictionary)["id"])] = it
	for i: int in range(board.order.size()):
		var id: String = board.order[i]
		var d: Dictionary = items[id]
		var row: HBoxContainer = HBoxContainer.new()
		var days: int = int(d["days"])
		var badge: Label = Label.new()
		badge.text = "%d day%s" % [days, "" if days == 1 else "s"]
		badge.custom_minimum_size.x = 70
		row.add_child(badge)
		var l: Label = Label.new()
		l.text = "%d. %s: %s" % [i + 1, String(d["label"]), String(d["detail"])]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var up: Button = Button.new()
		up.text = "Higher"
		up.disabled = i == 0
		up.set_meta("key", "up_" + id)
		up.pressed.connect(_on_move.bind(id, true))
		row.add_child(up)
		var down: Button = Button.new()
		down.text = "Lower"
		down.disabled = i == board.order.size() - 1
		down.set_meta("key", "down_" + id)
		down.pressed.connect(_on_move.bind(id, false))
		row.add_child(down)
		_root.add_child(row)


func _add_message(m: Dictionary) -> void:
	var p: PanelContainer = PanelContainer.new()
	var l: Label = Label.new()
	l.text = "To: %s\nFrom: %s\n%s" % [m["to"], m["from"], m["text"]]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	_root.add_child(p)


func _on_move(id: String, higher: bool) -> void:
	_focus_key = ("up_" if higher else "down_") + id
	if higher:
		GameState.board.move_higher(id)
	else:
		GameState.board.move_lower(id)
	if GameState.board.is_sort_correct():
		GameState.progress.mark_sort_done()
	rebuild()


func _on_open_card(id: String) -> void:
	_focus_key = "open_" + id
	GameState.progress.mark_condition_opened(id)
	rebuild()


func _on_rule_out(id: String) -> void:
	_focus_key = "rule_" + id
	GameState.board.rule_out(id, GameState.lesson)
	rebuild()


func _restore_focus() -> void:
	if _focus_key == "":
		return
	var key: String = _focus_key
	_focus_key = ""
	_focus_by_key.call_deferred(key)


func _focus_by_key(key: String) -> void:
	for n: Node in find_children("*", "Button", true, false):
		if n.has_meta("key") and n.get_meta("key") == key and not (n as Button).disabled:
			(n as Button).grab_focus()
			return
