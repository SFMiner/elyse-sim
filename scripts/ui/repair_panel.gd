class_name RepairPanel
extends VBoxContainer
## Lesson 3.3 "Protein repair": the injured arm-muscle cell is drawn as eight blocks that fill as protein is built.
## Controls: whose body (Elyse or a labelled what-if profile), the three cell input switches, Next step and Start over.
## The `resolver` turns a ZoomNav entry into {profile, hypothetical}, so this panel never touches the case itself.

const ROW_HEIGHT: float = 44.0
const FONT: int = 15
const NOTE: String = "Protein is built only while respiration is happening. Repair is shown for a typical meal."

var model: RepairModel
var resolver: Callable

var _source_buttons: Dictionary = {}
var _source_group: ButtonGroup = ButtonGroup.new()
var _input_buttons: Dictionary = {}
var _next: Button = null
var _again: Button = null
var _tissue: _Tissue = null
var _repair: Label = null
var _reason: Label = null
var _energy: Label = null
var _who: Label = null
var last: Dictionary = {}


func _init(p_model: RepairModel = null, p_resolver: Callable = Callable()) -> void:
	model = p_model if p_model != null else RepairModel.new()
	resolver = p_resolver


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var who_row: HFlowContainer = HFlowContainer.new()
	var who_label: Label = Label.new()
	who_label.text = "Whose body:"
	who_row.add_child(who_label)
	for id: String in model.available_sources():
		var b: Button = _button(String(ActivityModel.SOURCE_NAMES[id]), "pick_" + id, Vector2(88, ROW_HEIGHT))
		b.toggle_mode = true
		b.button_group = _source_group
		b.pressed.connect(_on_source.bind(id))
		who_row.add_child(b)
		_source_buttons[id] = b
	add_child(who_row)
	var act_row: HFlowContainer = HFlowContainer.new()
	for id: String in CellInputs.INPUTS:
		var ib: Button = _button("", "in_" + id, Vector2(150, ROW_HEIGHT))
		ib.toggle_mode = true
		ib.pressed.connect(_on_input.bind(id))
		act_row.add_child(ib)
		_input_buttons[id] = ib
	_next = _button("Next step", "step_next", Vector2(120, ROW_HEIGHT))
	_next.pressed.connect(_on_next)
	act_row.add_child(_next)
	_again = _button("Start over", "step_again", Vector2(120, ROW_HEIGHT))
	_again.pressed.connect(_on_again)
	act_row.add_child(_again)
	add_child(act_row)
	_tissue = _Tissue.new()
	_tissue.custom_minimum_size = Vector2(300, 52)
	_tissue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_tissue)
	_repair = _label()
	add_child(_repair)
	_reason = _label()
	add_child(_reason)
	_energy = _label()
	add_child(_energy)
	_who = _label()
	add_child(_who)
	var note: Label = _label()
	note.text = NOTE
	add_child(note)
	visibility_changed.connect(refresh)
	refresh()


func pick_button(id: String) -> Button:
	return _source_buttons[id] as Button


func input_button(id: String) -> Button:
	return _input_buttons[id] as Button


func next_button() -> Button:
	return _next


func again_button() -> Button:
	return _again


func tissue() -> Control:
	return _tissue


func repair_label() -> Label:
	return _repair


func reason_label() -> Label:
	return _reason


func energy_label() -> Label:
	return _energy


func who_label() -> Label:
	return _who


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in _source_buttons:
		out.append(_source_buttons[id] as Control)
	for id: String in _input_buttons:
		out.append(_input_buttons[id] as Control)
	out.append(_next)
	out.append(_again)
	return out


func refresh() -> void:
	if _repair == null:
		return
	last = model.evaluate(_resolved())
	_repair.text = model.repair_text() + " (" + String(RepairModel.STATE_WORDS[model.state()]).to_lower() + ")"
	_reason.text = RepairModel.reason_text(last)
	_energy.text = RepairModel.energy_text(last)
	_who.text = String(last["who"])
	_tissue.done = model.done()
	_tissue.total = RepairModel.total_steps()
	_tissue.state = model.state()
	_tissue.queue_redraw()
	_next.disabled = model.done() >= RepairModel.total_steps()
	for id: String in _source_buttons:
		var sb: Button = _source_buttons[id] as Button
		sb.button_pressed = (id == model.source)
		sb.text = String(ActivityModel.SOURCE_NAMES[id]) + (" (selected)" if id == model.source else "")
	for id: String in _input_buttons:
		var ib: Button = _input_buttons[id] as Button
		var on: bool = bool(model.inputs[id])
		ib.button_pressed = on
		ib.text = "%s: %s" % [String(CellInputs.NAMES[id]), "on" if on else "off"]


# === PRIVATE ===
func _resolved() -> Dictionary:
	if resolver.is_valid():
		return resolver.call(model.entry())
	return {"profile": "healthy", "hypothetical": false}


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


func _on_source(id: String) -> void:
	model.select_source(id)
	refresh()


func _on_input(id: String) -> void:
	model.set_input(id, not bool(model.inputs[id]))
	refresh()


func _on_next() -> void:
	model.next_step(_resolved())
	refresh()
	print("elyse: repair step %d of %d" % [model.done(), RepairModel.total_steps()])


func _on_again() -> void:
	model.start_over()
	refresh()


## Eight blocks that fill from the left; the state word is drawn too, so colour is never the only cue.
class _Tissue extends Control:
	var done: int = 0
	var total: int = 8
	var state: String = "injured"

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var ink: Color = Color("#EDEDED")
		var width: float = clampf((size.x - 150.0) / float(total), 24.0, 52.0)
		for i: int in total:
			var r: Rect2 = Rect2(8.0 + (width + 4.0) * float(i), 4.0, width, 38.0)
			draw_rect(r, ink, false, 2.0)
			if i < done:
				draw_rect(r.grow(-4.0), ink)
			elif state == "injured":
				draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), ink, 1.5)
				draw_line(Vector2(r.position.x + 4.0, r.end.y - 4.0), Vector2(r.end.x - 4.0, r.position.y + 4.0), ink, 1.5)
		var label: String = String(RepairModel.STATE_WORDS[state])
		draw_string(font, Vector2(8.0 + (width + 4.0) * float(total) + 8.0, 28.0), label, HORIZONTAL_ALIGNMENT_LEFT, 120, 17, ink)
