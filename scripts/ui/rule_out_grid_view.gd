class_name RuleOutGridView
extends VBoxContainer
## The rule-out grid for Lesson 2.7. Rows are Elyse and the four conditions; columns are the four measures.
## Every cell shows its number and "matches healthy: yes/no" in words, with a drawn mark (filled = yes, ring = no).
## Each condition has a player-toggled "Rule out" button and a "This is the diagnosis" button. Nothing is eliminated
## by the grid itself, and a commit is only a request: the owner decides (signal commit_pressed).

signal commit_pressed(condition_id: String)

const ROW_HEIGHT: float = 44.0
const FONT: int = 12

var grid: RuleOutGrid = null

var _rule_buttons: Dictionary = {}
var _commit_buttons: Dictionary = {}
var _texts: Array[Label] = []
var _result: Label = null
var _table: GridContainer = null


func _init(p_grid: RuleOutGrid = null) -> void:
	grid = p_grid if p_grid != null else RuleOutGrid.new()


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	_table = GridContainer.new()
	_table.columns = 7
	_table.add_theme_constant_override("h_separation", 6)
	_table.add_theme_constant_override("v_separation", 2)
	add_child(_table)
	_build()
	_result = Label.new()
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.add_theme_font_size_override("font_size", 13)
	_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_result)


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in RuleOutGrid.CONDITIONS:
		out.append(_rule_buttons[id] as Control)
		out.append(_commit_buttons[id] as Control)
	return out


func rule_button(id: String) -> Button:
	return _rule_buttons[id] as Button


func commit_button(id: String) -> Button:
	return _commit_buttons[id] as Button


func text_labels() -> Array[Label]:
	return _texts


func result_label() -> Label:
	return _result


func show_result(text: String) -> void:
	_result.text = text


func _build() -> void:
	_add_text("Matches healthy?", 150.0, 52.0)
	for m: String in CompareModel.MEASURES:
		var b: RangeBand = CompareModel.band(m)
		_add_text("%s\nHealthy: %d to %d" % [CompareModel.MEASURE_NAMES[m], roundi(b.low), roundi(b.high)], 150.0, 52.0)
	_add_text("", 110.0, 52.0)
	_add_text("", 170.0, 52.0)
	for r: Dictionary in grid.rows():
		var id: String = String(r["id"])
		_add_text(String(r["label"]), 150.0, ROW_HEIGHT)
		for cell: Variant in r["cells"]:
			_table.add_child(_cell(cell as Dictionary))
		if id == "elyse":
			_add_text("", 110.0, ROW_HEIGHT)
			_add_text("", 170.0, ROW_HEIGHT)
			continue
		var rb: Button = Button.new()
		rb.custom_minimum_size = Vector2(110.0, ROW_HEIGHT)
		rb.toggle_mode = true
		rb.set_meta("key", "rule_" + id)
		rb.pressed.connect(_on_rule.bind(id))
		_table.add_child(rb)
		_rule_buttons[id] = rb
		var cb: Button = Button.new()
		cb.text = "This is the diagnosis"
		cb.custom_minimum_size = Vector2(170.0, ROW_HEIGHT)
		cb.set_meta("key", "commit_" + id)
		cb.pressed.connect(func() -> void: commit_pressed.emit(id))
		_table.add_child(cb)
		_commit_buttons[id] = cb
		_show_rule(id)


func _add_text(text: String, min_w: float, min_h: float) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", FONT if min_h > ROW_HEIGHT or text.contains("\n") else 13)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min_w, min_h)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_table.add_child(l)
	_texts.append(l)
	return l


func _cell(c: Dictionary) -> Control:
	var box: HBoxContainer = HBoxContainer.new()
	box.custom_minimum_size = Vector2(150.0, ROW_HEIGHT)
	box.add_theme_constant_override("separation", 4)
	var mark: _Mark = _Mark.new()
	mark.yes = String(c["word"]) == "yes"
	mark.custom_minimum_size = Vector2(16.0, 16.0)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	var l: Label = Label.new()
	l.text = "%d\nmatches healthy: %s" % [int(c["value"]), String(c["word"])]
	l.add_theme_font_size_override("font_size", FONT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(l)
	_texts.append(l)
	return box


func _on_rule(id: String) -> void:
	grid.toggle_ruled_out(id)
	_show_rule(id)


func _show_rule(id: String) -> void:
	var rb: Button = _rule_buttons[id] as Button
	var on: bool = grid.is_ruled_out(id)
	rb.button_pressed = on
	# the word carries the state (colour is never the only cue, and a screen reader reads the text)
	rb.text = "Ruled out" if on else "Rule out"


## Filled dot = yes, ring = no. The words beside it say the same thing.
class _Mark extends Control:
	var yes: bool = false

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if yes:
			draw_circle(c, 6.0, Color("#EDEDED"))
		else:
			draw_arc(c, 5.0, 0.0, TAU, 20, Color("#EDEDED"), 2.0, true)
