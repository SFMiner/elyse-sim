class_name MitochondrionView
extends VBoxContainer
## Lesson 3.2, Scale 6: inside a cell's mitochondrion, 1 glucose and 6 oxygen regroup into 6 carbon dioxide and
## 6 water. Three steps (Before, Regrouping, After) are chosen with toggle buttons or "Next step"; the atom counter
## reads the same totals in every step. Energy is released only in After. Carbon dioxide's way out is drawn as a
## labelled schematic trail (cell, blood, lungs, out with the breath). Student text says "energy release" and
## never names ATP, ribosomes or glycolysis. Carbon dioxide and water only appear here, inside the cell.

const STEPS: Array[String] = ["Before", "Regrouping", "After"]
const CAPTIONS: Array[String] = [
	"Before: 1 glucose and 6 oxygen have entered the mitochondrion.",
	"Regrouping: the same atoms are moving into new groups.",
	"After: 6 carbon dioxide and 6 water. The same atoms, in new groups. Energy is released.",
]
const TRAIL: Array[String] = ["Cell", "Blood", "Lungs", "Out with the breath"]
const TRAIL_NOTE: String = "Carbon dioxide leaves the cell, travels in the blood to the lungs, and goes out with the breath. Air breathed out also holds oxygen that was not used, so it is not only carbon dioxide."
const TRAIL_WAIT: String = "Carbon dioxide is made when the atoms regroup."
const FONT: int = 15

var layout: AtomLayout = AtomLayout.new()
var state: int = 0

var _cell_name: String = "cell"
var _title: Label = null
var _step_buttons: Array[Button] = []
var _group: ButtonGroup = ButtonGroup.new()
var _next: Button = null
var _canvas: _Atoms = null
var _counter: Label = null
var _caption: Label = null
var _side: _Side = null
var _trail_note: Label = null


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var row: HFlowContainer = HFlowContainer.new()
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", FONT)
	row.add_child(_title)
	for i: int in STEPS.size():
		var b: Button = Button.new()
		b.toggle_mode = true
		b.button_group = _group
		b.custom_minimum_size = Vector2(130, 44)
		b.set_meta("key", "step_%d" % i)
		b.pressed.connect(set_state.bind(i))
		row.add_child(b)
		_step_buttons.append(b)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(120, 44)
	_next.set_meta("key", "step_next")
	_next.text = "Next step"
	_next.pressed.connect(next_step)
	row.add_child(_next)
	add_child(row)
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	add_child(body)
	_canvas = _Atoms.new()
	_canvas.layout = layout
	_canvas.custom_minimum_size = Vector2(300, 150)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_stretch_ratio = 1.1
	body.add_child(_canvas)
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 4)
	body.add_child(side)
	_counter = _label()
	side.add_child(_counter)
	_caption = _label()
	side.add_child(_caption)
	_side = _Side.new()
	_side.custom_minimum_size = Vector2(200, 78)
	side.add_child(_side)
	_trail_note = _label()
	side.add_child(_trail_note)
	_counter.text = counter_text()
	set_cell("cell")
	set_state(0)


func set_cell(cell_name: String) -> void:
	_cell_name = cell_name
	if _title != null:
		_title.text = "Inside the %s:" % cell_name.to_lower()


func set_state(i: int) -> void:
	state = clampi(i, 0, STEPS.size() - 1)
	print("elyse: mitochondrion step %d" % (state + 1))
	for k: int in _step_buttons.size():
		var b: Button = _step_buttons[k]
		b.button_pressed = (k == state)
		b.text = "%d %s%s" % [k + 1, STEPS[k], " (selected)" if k == state else ""]
	_next.disabled = (state == STEPS.size() - 1)
	_caption.text = CAPTIONS[state]
	_canvas.state = state
	_canvas.queue_redraw()
	_side.released = (state == 2)
	_side.trail_on = (state == 2)
	_side.queue_redraw()
	_trail_note.text = TRAIL_NOTE if state == 2 else TRAIL_WAIT


func next_step() -> void:
	set_state(state + 1)


## Constant text: the totals come from the layout itself, so the picture and the words cannot disagree.
func counter_text() -> String:
	var total: int = layout.atoms.size()
	return "Atoms before: %d. Atoms after: %d. Carbon %d, hydrogen %d, oxygen %d, in every step." % [total, total, layout.count("C"), layout.count("H"), layout.count("O")]


func step_button(i: int) -> Button:
	return _step_buttons[i]


func next_button() -> Button:
	return _next


func counter_label() -> Label:
	return _counter


func caption_label() -> Label:
	return _caption


func trail_note() -> Label:
	return _trail_note


func energy_shown() -> bool:
	return _side.released


func trail_shown() -> bool:
	return _side.trail_on


## Pixels per layout unit in the atom canvas (the smallest atom, hydrogen, is RADIUS.H of this).
func atom_scale() -> float:
	return minf(_canvas.size.x / AtomLayout.BOX.x, _canvas.size.y / (AtomLayout.BOX.y + 0.12))


func canvas() -> Control:
	return _canvas


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for b: Button in _step_buttons:
		out.append(b)
	out.append(_next)
	return out


func _label() -> Label:
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", FONT)
	return l


## The atoms: circles with their letter inside, so the element never depends on colour alone.
class _Atoms extends Control:
	var layout: AtomLayout = null
	var state: int = 0

	func _draw() -> void:
		if layout == null:
			return
		var font: Font = ThemeDB.fallback_font
		var scale: float = minf(size.x / AtomLayout.BOX.x, size.y / (AtomLayout.BOX.y + 0.12))
		var origin: Vector2 = Vector2((size.x - AtomLayout.BOX.x * scale) * 0.5, 0.12 * scale)
		var heading: Array = [["Glucose: C6 H12 O6", Vector2(0.5, -0.02)], ["Oxygen: 6 x O2", Vector2(1.75, -0.02)]] if state == 0 else ([["Carbon dioxide: 6 x CO2", Vector2(0.6, -0.02)], ["Water: 6 x H2O", Vector2(1.75, -0.02)]] if state == 2 else [["The same 36 atoms", Vector2(1.2, -0.02)]])
		for h: Array in heading:
			var p: Vector2 = origin + (h[1] as Vector2) * scale
			draw_string(font, p + Vector2(-60.0, 12.0), String(h[0]), HORIZONTAL_ALIGNMENT_LEFT, 180, 14, Color("#EDEDED"))
		if state != 1:
			# a faint box around each molecule, so the groups can be seen
			var groups: Dictionary = layout.members("before" if state == 0 else "after")
			for g: String in groups:
				var box: Rect2 = Rect2()
				var first: bool = true
				for idx: int in groups[g]:
					var el0: String = String(layout.atoms[idx]["element"])
					var rr: float = float(AtomLayout.RADIUS[el0])
					var pr: Rect2 = Rect2(layout.position_in(idx, state) - Vector2(rr, rr), Vector2(rr, rr) * 2.0)
					box = pr if first else box.merge(pr)
					first = false
				var px: Rect2 = Rect2(origin + box.position * scale, box.size * scale).grow(4.0)
				draw_rect(px, Color("#8A8A8A"), false, 1.0)
		for i: int in layout.atoms.size():
			var a: Dictionary = layout.atoms[i]
			var el: String = String(a["element"])
			var c: Vector2 = origin + layout.position_in(i, state) * scale
			var r: float = float(AtomLayout.RADIUS[el]) * scale
			var fill: Color = Color("#5A5A5A") if el == "C" else (Color("#D9D9D9") if el == "O" else Color("#FFFFFF"))
			var ink: Color = Color("#FFFFFF") if el == "C" else Color("#1B1B1B")
			draw_circle(c, r, fill)
			draw_arc(c, r, 0.0, TAU, 20, Color("#EDEDED") if el == "C" else Color("#2B2B2B"), 1.5)
			var fs: int = clampi(roundi(r * 1.15), 8, 18)
			draw_string(font, c + Vector2(-r, fs * 0.36), el, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, ink)


## The energy-release glow (After only, with its word) and the labelled carbon dioxide trail.
class _Side extends Control:
	var released: bool = false
	var trail_on: bool = false

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var ink: Color = Color("#EDEDED")
		var bar: Rect2 = Rect2(0.0, 4.0, 90.0, 20.0)
		draw_rect(bar, ink, false, 2.0)
		if released:
			draw_rect(bar.grow(-3.0), ink)
		draw_string(font, Vector2(bar.end.x + 10.0, 20.0), "Energy released" if released else "No energy released yet", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
		if not trail_on:
			return
		var labels: Array[String] = MitochondrionView.TRAIL
		var w: float = (size.x - 3.0 * 18.0) / 4.0
		for i: int in labels.size():
			var x: float = float(i) * (w + 18.0)
			var r: Rect2 = Rect2(x, 36.0, w, 38.0)
			draw_rect(r, ink, false, 2.0)
			if font.get_string_size(labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x <= w - 8.0:
				draw_string(font, Vector2(x + 4.0, 60.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, w - 8.0, 13, ink)
			else:
				draw_multiline_string(font, Vector2(x + 4.0, 52.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, w - 8.0, 13, 2, ink)
			if i < labels.size() - 1:
				var y: float = 55.0
				draw_line(Vector2(r.end.x + 2.0, y), Vector2(r.end.x + 14.0, y), ink, 2.0)
				draw_line(Vector2(r.end.x + 14.0, y), Vector2(r.end.x + 8.0, y - 5.0), ink, 2.0)
				draw_line(Vector2(r.end.x + 14.0, y), Vector2(r.end.x + 8.0, y + 5.0), ink, 2.0)
