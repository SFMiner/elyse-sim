class_name GuessPanel
extends VBoxContainer
## Lesson 2.6 "Guess the profile". An unlabelled what-if case (never Elyse) shows its lab numbers; the player picks
## a profile and presses Check. The only run-style button is Check; profiles are choice toggles in one ButtonGroup.

const NAME_FONT: int = 16

var model: GuessModel = null

var _pick_buttons: Dictionary = {}
var _group: ButtonGroup = ButtonGroup.new()
var _selected: String = ""
var _title: Label = null
var _rows: GridContainer = null
var _hints: Label = null
var _choices: HBoxContainer = null
var _check_button: Button = null
var _result: Label = null
var _labels: Array[Label] = []


func _init(p_model: GuessModel = null) -> void:
	model = p_model if p_model != null else GuessModel.new()


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	_title = _make_label("")
	add_child(_title)
	_rows = GridContainer.new()
	_rows.columns = 4
	_rows.add_theme_constant_override("h_separation", 12)
	_rows.add_theme_constant_override("v_separation", 0)
	add_child(_rows)
	_hints = _make_label("")
	add_child(_hints)
	_choices = HBoxContainer.new()
	var pl: Label = Label.new()
	pl.text = "This looks like:"
	_choices.add_child(pl)
	for id: String in model.candidates():
		var pb: Button = Button.new()
		pb.toggle_mode = true
		pb.button_group = _group
		pb.custom_minimum_size = Vector2(96, 44)
		pb.set_meta("key", "pick_" + id)
		pb.pressed.connect(_on_pick.bind(id))
		_choices.add_child(pb)
		_pick_buttons[id] = pb
	_check_button = Button.new()
	_check_button.text = "Check"
	_check_button.custom_minimum_size = Vector2(110, 44)
	_check_button.pressed.connect(_on_check)
	_choices.add_child(_check_button)
	add_child(_choices)
	_result = _make_label("")
	add_child(_result)
	_show_pick()
	_show_case()


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in model.candidates():
		out.append(_pick_buttons[id] as Control)
	out.append(_check_button)
	return out


func pick_button(id: String) -> Button:
	return _pick_buttons[id] as Button


func check_button() -> Button:
	return _check_button


func result_text() -> String:
	return _result.text


func text_labels() -> Array[Label]:
	return _labels


# === PRIVATE ===
func _make_label(text: String) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", NAME_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _on_pick(id: String) -> void:
	_selected = id
	_show_pick()


func _show_pick() -> void:
	for id: String in _pick_buttons:
		var pb: Button = _pick_buttons[id] as Button
		pb.button_pressed = (id == _selected)
		pb.text = _label_of(id) + (" (selected)" if id == _selected else "")


func _label_of(id: String) -> String:
	return String(CompareModel.runner().profile(id).label)


func _on_check() -> void:
	var r: Dictionary = model.check(_selected)
	if bool(r["correct"]):
		_selected = ""
		_show_pick()
		_show_case()
		_result.text = String(r["text"])
	else:
		_result.text = String(r["text"])


func _show_case() -> void:
	_labels.clear()
	_title.text = "Mystery case %d: a what-if profile, not Elyse. Hint level: %s. Which profile does this look like?" % [model.solved + 1, model.tier]
	for c: Node in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for row: Dictionary in model.evidence_rows():
		var n: Label = _make_label(String(row["name"]))
		n.custom_minimum_size = Vector2(300, 0)
		_rows.add_child(n)
		var v: Label = _make_label(str(row["value"]))
		v.custom_minimum_size = Vector2(50, 0)
		_rows.add_child(v)
		var rg: Label = _make_label(String(row["range"]))
		rg.custom_minimum_size = Vector2(190, 0)
		_rows.add_child(rg)
		var t: Label = _make_label(String(row["tag"]))
		t.custom_minimum_size = Vector2(190, 0)
		_rows.add_child(t)
		_labels.append(n)
		_labels.append(v)
		_labels.append(rg)
		_labels.append(t)
	_hints.text = "\n".join(PackedStringArray(model.hint_lines()))
	_labels.append(_title)
	_labels.append(_hints)
