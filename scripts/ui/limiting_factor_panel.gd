class_name LimitingFactorPanel
extends VBoxContainer
## Lesson 3.5 "Find the limiting factor": one scenario card at a time, with the numbers to read, four answer buttons
## (Food, Oxygen, Enzymes, Activity), Check and Next card. No score, no timer, no dragging; a wrong answer only nudges.
## The bodies are named "Body A", "Body B" and so on, and no Elyse data is read, so this panel needs no resolver.

const ROW_HEIGHT: float = 44.0
const FONT: int = 15
const NOTE: String = "Fuel and oxygen are counted in the same units, so they can be compared."

var model: LimitingModel

var _title: Label = null
var _meal: Label = null
var _grid: GridContainer = null
var _values: Dictionary = {}
var _answer_buttons: Dictionary = {}
var _answer_group: ButtonGroup = ButtonGroup.new()
var _check: Button = null
var _next: Button = null
var _again: Button = null
var _feedback: Label = null
var last_check: Dictionary = {}


func _init(p_model: LimitingModel = null) -> void:
	model = p_model if p_model != null else LimitingModel.new()


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	_title = _label()
	_title.add_theme_font_size_override("font_size", 18)
	add_child(_title)
	_meal = _label()
	add_child(_meal)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 2)
	for pair: Array in [["need", "Energy needed"], ["fuel", "Fuel available"], ["oxygen", "Oxygen available"], ["release", "Energy released"], ["eaten", "Food eaten"], ["broken_down", "Food broken down"], ["in_blood", "Fuel in the blood"]]:
		var l: Label = _label()
		l.custom_minimum_size = Vector2(250, 0)
		_grid.add_child(l)
		_values[String(pair[0])] = [l, String(pair[1])]
	add_child(_grid)
	var ask: Label = _label()
	ask.text = "What limits the energy released?"
	add_child(ask)
	var row: HFlowContainer = HFlowContainer.new()
	for id: String in LimitingModel.ANSWERS:
		var b: Button = _button(String(LimitingModel.ANSWER_NAMES[id]), "ans_" + id, Vector2(110, ROW_HEIGHT))
		b.toggle_mode = true
		b.button_group = _answer_group
		b.pressed.connect(_on_answer.bind(id))
		row.add_child(b)
		_answer_buttons[id] = b
	_check = _button("Check", "check", Vector2(110, ROW_HEIGHT))
	_check.pressed.connect(_on_check)
	row.add_child(_check)
	_next = _button("Next card", "next_card", Vector2(120, ROW_HEIGHT))
	_next.pressed.connect(_on_next)
	row.add_child(_next)
	_again = _button("Start again", "start_again", Vector2(120, ROW_HEIGHT))
	_again.pressed.connect(_on_again)
	row.add_child(_again)
	add_child(row)
	_feedback = _label()
	add_child(_feedback)
	var note: Label = _label()
	note.text = NOTE
	add_child(note)
	refresh()


func answer_button(id: String) -> Button:
	return _answer_buttons[id] as Button


func check_button() -> Button:
	return _check


func next_button() -> Button:
	return _next


func again_button() -> Button:
	return _again


func title_label() -> Label:
	return _title


func feedback_label() -> Label:
	return _feedback


## The text of one evidence line, e.g. "Fuel available: 108".
func value_text(key: String) -> String:
	return ((_values[key] as Array)[0] as Label).text


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in LimitingModel.ANSWERS:
		out.append(_answer_buttons[id] as Control)
	out.append(_check)
	out.append(_next)
	out.append(_again)
	return out


func refresh() -> void:
	if _title == null:
		return
	var card: Dictionary = model.current()
	var ev: Dictionary = model.evidence(card)
	var s: Dictionary = LimitingModel.shown(ev)
	_title.text = "Card %d of %d: %s, %s" % [model.index + 1, model.count(), String(card["body"]), String(LimitingModel.ACTIVITY_NAMES[String(card["activity"])])]
	_meal.text = "Meal: %s" % ("small" if float(card["meal"]) < 1.0 else "usual")
	for key: String in _values:
		var pair: Array = _values[key] as Array
		(pair[0] as Label).text = "%s: %d" % [String(pair[1]), int(s[key])]
	for id: String in _answer_buttons:
		var b: Button = _answer_buttons[id] as Button
		b.button_pressed = (id == model.picked)
		b.text = String(LimitingModel.ANSWER_NAMES[id]) + (" (selected)" if id == model.picked else "")
	_next.disabled = not model.solved or model.is_last()


func _on_answer(id: String) -> void:
	model.pick(id)
	refresh()


func _on_check() -> void:
	last_check = model.check()
	_feedback.text = String(last_check["text"])
	if model.finished():
		_feedback.text += " That was the last card."
	refresh()


func _on_next() -> void:
	if model.next():
		_feedback.text = ""
		last_check = {}
	refresh()


func _on_again() -> void:
	model.restart()
	_feedback.text = ""
	last_check = {}
	refresh()


func _button(text: String, key: String, min_size: Vector2) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.set_meta("key", key)
	return b


func _label() -> Label:
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", FONT)
	return l
