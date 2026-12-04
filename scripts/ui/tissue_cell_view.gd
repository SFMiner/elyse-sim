class_name TissueCellView
extends Control
## The three tissue cells (GDD 4b) side by side: what each one needs (labelled bars, never colour alone) and what is
## made inside it. Carbon dioxide and water are drawn only inside the cell, never as something coming in.

const LABEL_FONT: int = 14
const MOLECULES: Array[String] = ["glucose", "oxygen", "amino_acid"]
const MOLECULE_NAMES: Dictionary = {"glucose": "Glucose", "oxygen": "Oxygen", "amino_acid": "Amino acids"}

var rules: TissueRules = TissueRules.load_from()
var _textures: Dictionary = {}
var _panels: Array[_CellPanel] = []
var _note: Label = null
var _detail: Label = null
var _buttons: Array[Button] = []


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
	return out


## One cell: a rounded body, the three demand bars with words, and the molecules made inside.
class _CellPanel extends Control:
	var cell: Dictionary = {}
	var rules: TissueRules = null
	var textures: Dictionary = {}

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#F3EEC8"))
		draw_rect(Rect2(2, 2, w - 4, h - 4), Color("#2B2B2B"), false, 2.5)
		draw_string(font, Vector2(10, 22), String(cell["name"]), HORIZONTAL_ALIGNMENT_LEFT, w - 16, 16, Color("#1B1B1B"))
		var y: float = 44.0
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
			y += 26.0
		draw_string(font, Vector2(10, y + 18.0), "Made inside:", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueCellView.LABEL_FONT, Color("#1B1B1B"))
		var x: float = 10.0
		for mid2: String in ["carbon_dioxide", "water"]:
			var tex: Texture2D = textures[mid2]
			var ts: Vector2 = tex.get_size() * 0.5
			draw_texture_rect(tex, Rect2(x, y + 26.0, ts.x, ts.y), false)
			x += ts.x + 10.0
