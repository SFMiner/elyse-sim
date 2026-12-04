class_name TissueCellView
extends Control
## The three tissue cells (GDD 4b) side by side: what each one needs (labelled bars, never colour alone) and what is
## made inside it. Carbon dioxide and water are drawn only inside the cell, never as something coming in.

signal inside_requested(cell_id: String)

const LABEL_FONT: int = 14
const SWITCH_HEIGHT: float = 44.0
const MOLECULES: Array[String] = ["glucose", "oxygen", "amino_acid"]
const MOLECULE_NAMES: Dictionary = {"glucose": "Glucose", "oxygen": "Oxygen", "amino_acid": "Amino acids"}

var rules: TissueRules = TissueRules.load_from()
var _textures: Dictionary = {}
var _panels: Array[_CellPanel] = []
var _note: Label = null
var _detail: Label = null
var _buttons: Array[Button] = []
var _columns: Dictionary = {}
var _panel_by_id: Dictionary = {}
var _switches: Dictionary = {}
var _switch_status: Dictionary = {}
var _inputs: Dictionary = {}
var switches_enabled: bool = false
var inside_enabled: bool = false
var _inside_buttons: Dictionary = {}


func _init() -> void:
	for m: Dictionary in rules.molecules:
		_textures[String(m["id"])] = load("res://assets/molecules/%s.png" % String(m["image"])) as Texture2D
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for c: Dictionary in rules.cells:
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p: _CellPanel = _CellPanel.new()
		p.cell = c
		p.rules = rules
		p.textures = _textures
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(200, 200)
		col.add_child(p)
		var b: Button = Button.new()
		b.text = "About the " + String(c["name"]).to_lower()
		b.pressed.connect(show_detail.bind(String(c["id"])))
		col.add_child(b)
		row.add_child(col)
		_columns[String(c["id"])] = col
		_panel_by_id[String(c["id"])] = p
		_panels.append(p)
		_buttons.append(b)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.text = "All cells need glucose, oxygen and amino acids, in different amounts."
	box.add_child(_detail)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = rules.made_inside_text
	box.add_child(_note)


func show_detail(cell_id: String) -> void:
	for c: Dictionary in rules.cells:
		if String(c["id"]) == cell_id:
			_detail.text = "%s: %s" % [c["name"], c["about"]]


func detail_text() -> String:
	return _detail.text


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for b: Button in _buttons:
		out.append(b)
	for cell_id: String in _inside_buttons:
		out.append(_inside_buttons[cell_id] as Control)
	for cell_id: String in _switches:
		for input_id: String in CellInputs.INPUTS:
			out.append((_switches[cell_id] as Dictionary)[input_id] as Control)
	return out


## Lesson 3.1: one on/off switch per input on every cell. Glucose or oxygen off stops energy release (and so the
## carbon dioxide and water it makes); amino acids off changes nothing about energy release. Built once.
func enable_switches() -> void:
	if switches_enabled:
		return
	switches_enabled = true
	for c: Dictionary in rules.cells:
		var cid: String = String(c["id"])
		_inputs[cid] = CellInputs.all_on()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var group: Dictionary = {}
		for input_id: String in CellInputs.INPUTS:
			var b: Button = Button.new()
			b.toggle_mode = true
			b.button_pressed = true
			b.custom_minimum_size = Vector2(60, SWITCH_HEIGHT)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.set_meta("key", "switch_%s_%s" % [cid, input_id])
			b.pressed.connect(_on_switch.bind(cid, input_id))
			row.add_child(b)
			group[input_id] = b
		_switches[cid] = group
		(_columns[cid] as VBoxContainer).add_child(row)
		var st: Label = Label.new()
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.add_theme_font_size_override("font_size", 13)
		st.custom_minimum_size = Vector2(0, 34)
		(_columns[cid] as VBoxContainer).add_child(st)
		_switch_status[cid] = st
		_refresh_switches(cid)
		(_panel_by_id[cid] as Control).custom_minimum_size = Vector2(200, 166)


## Lesson 3.2: a "Look inside" button beside each cell's About button, opening the mitochondrion. Built once.
func enable_inside() -> void:
	if inside_enabled:
		return
	inside_enabled = true
	for i: int in rules.cells.size():
		var cid: String = String(rules.cells[i]["id"])
		var about: Button = _buttons[i]
		var col: VBoxContainer = _columns[cid] as VBoxContainer
		var at: int = about.get_index()
		col.remove_child(about)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.custom_minimum_size = Vector2(0, 44)
		row.add_child(about)
		var inside: Button = Button.new()
		inside.text = "Look inside"
		inside.custom_minimum_size = Vector2(110, 44)
		inside.set_meta("key", "inside_" + cid)
		inside.pressed.connect(_on_inside_pressed.bind(cid))
		row.add_child(inside)
		_inside_buttons[cid] = inside
		col.add_child(row)
		col.move_child(row, at)


func _on_inside_pressed(cell_id: String) -> void:
	inside_requested.emit(cell_id)


func cell_name(cell_id: String) -> String:
	for c: Dictionary in rules.cells:
		if String(c["id"]) == cell_id:
			return String(c["name"])
	return "cell"


func inside_button(cell_id: String) -> Button:
	return _inside_buttons[cell_id] as Button


func switch_button(cell_id: String, input_id: String) -> Button:
	return (_switches[cell_id] as Dictionary)[input_id] as Button


func switch_status(cell_id: String) -> Label:
	return _switch_status[cell_id] as Label


func inputs_of(cell_id: String) -> Dictionary:
	return (_inputs[cell_id] as Dictionary).duplicate()


func _on_switch(cell_id: String, input_id: String) -> void:
	var inputs: Dictionary = _inputs[cell_id]
	inputs[input_id] = (switch_button(cell_id, input_id)).button_pressed
	print("elyse: cell switch %s %s %s" % [cell_id, input_id, "on" if bool(inputs[input_id]) else "off"])
	_refresh_switches(cell_id)


func _refresh_switches(cell_id: String) -> void:
	var inputs: Dictionary = _inputs[cell_id]
	for input_id: String in CellInputs.INPUTS:
		var b: Button = switch_button(cell_id, input_id)
		b.button_pressed = bool(inputs[input_id])
		b.text = "%s: %s" % [CellInputs.NAMES[input_id], "on" if bool(inputs[input_id]) else "off"]
	(_switch_status[cell_id] as Label).text = CellInputs.energy_text(inputs)
	var p: _CellPanel = _panel_by_id[cell_id] as _CellPanel
	p.inputs = inputs.duplicate()
	p.queue_redraw()


## One cell: a rounded body, the three demand bars with words, and the molecules made inside.
class _CellPanel extends Control:
	var cell: Dictionary = {}
	var rules: TissueRules = null
	var textures: Dictionary = {}
	var inputs: Dictionary = {}   # empty until the Lesson 3.1 switches are on

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#F3EEC8"))
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#2B2B2B"), false, 2.5)
		draw_string(font, Vector2(10, 22), String(cell["name"]), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 16, Color("#1B1B1B"))
		var y: float = 44.0
		var step: float = 26.0 if inputs.is_empty() else 24.0   # a little tighter when the switches add a row
		var demand: Dictionary = cell["demand"]
		for mid: String in TissueCellView.MOLECULES:
			var level: int = int(demand[mid])
			draw_string(font, Vector2(10, y + 12.0), String(TissueCellView.MOLECULE_NAMES[mid]), HORIZONTAL_ALIGNMENT_LEFT, 90, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
			for k: int in 3:
				var r: Rect2 = Rect2(104.0 + 22.0 * float(k), y, 18, 14)
				if k < level:
					draw_rect(r, Color("#2B2B2B"))
				else:
					draw_rect(r, Color("#2B2B2B"), false, 1.5)
			draw_string(font, Vector2(104.0 + 22.0 * 3.0 + 6.0, y + 12.0), String(rules.demand_words[level]), HORIZONTAL_ALIGNMENT_LEFT, -1, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
			y += step
		var releasing: bool = inputs.is_empty() or CellInputs.energy_release(inputs)
		if not inputs.is_empty():
			# energy release: a glow bar that is full or empty, and the word, so colour is never the only cue
			draw_string(font, Vector2(10, y + 14.0), "Energy release", HORIZONTAL_ALIGNMENT_LEFT, 100, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
			var glow: Rect2 = Rect2(116.0, y + 2.0, 60.0, 14.0)
			draw_rect(glow, Color("#2B2B2B"), false, 1.5)
			if releasing:
				draw_rect(glow.grow(-2.0), Color("#2B2B2B"))
			draw_string(font, Vector2(glow.end.x + 6.0, y + 14.0), "yes" if releasing else "none", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
			y += 20.0
		if releasing:
			var one_line: bool = not inputs.is_empty()   # with the switches the label and icons share a line
			draw_string(font, Vector2(10, y + 18.0), "Made inside:", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
			var x: float = 104.0 if one_line else 10.0
			for mid2: String in ["carbon_dioxide", "water"]:
				var tex: Texture2D = textures[mid2]
				var ts: Vector2 = tex.get_size() * 0.5
				draw_texture_rect(tex, Rect2(x, y + (2.0 if one_line else 26.0), ts.x, ts.y), false)
				x += ts.x + 10.0
		else:
			draw_string(font, Vector2(10, y + 18.0), "Nothing is made inside.", HORIZONTAL_ALIGNMENT_LEFT, w - 16, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
