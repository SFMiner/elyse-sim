class_name TissueGateView
extends Control
## "What fits?" gates (GDD 4a): villus, alveolus, cell membrane. Pick a gate, pick which way a molecule is going,
## then press a molecule to try it. Click-based only. The answer comes from TissueRules; this view only shows it.
## The Elyse variant of the membrane (glucose locked out for want of insulin) is shown only when the caller says
## the patient view may show it (PatientProfile.can_show_membrane_view).

const WALL_COLOUR: Color = Color("#6E6259")
const LABEL_FONT: int = 14

var rules: TissueRules = TissueRules.load_from()
var gate_id: String = "villus"
var direction: String = "in"
var elyse_variant: bool = false
## A what-if view says so on the stage (set by BodyView; Elyse-bound views leave it off).
var hypothetical: bool = false:
	set(value):
		hypothetical = value
		if _stage != null:
			_stage.hypothetical = value
			_stage.queue_redraw()

var _gate_buttons: Dictionary = {}
var _molecule_buttons: Dictionary = {}
var _direction_button: Button = null
var _about: Label = null
var _result: Label = null
var _bottleneck: Dictionary = {}
var _ladder_label: Label = null
var _stage: _Stage = null
var _textures: Dictionary = {}
var _last: Dictionary = {}


func _init() -> void:
	for m: Dictionary in rules.molecules:
		_textures[String(m["id"])] = load("res://assets/molecules/%s.png" % String(m["image"])) as Texture2D
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var gates_row: HBoxContainer = HBoxContainer.new()
	for id: String in ["villus", "alveolus", "membrane"]:
		var b: Button = Button.new()
		b.text = String((rules.gates[id] as Dictionary)["name"])
		b.toggle_mode = true
		b.pressed.connect(set_gate.bind(id))
		gates_row.add_child(b)
		_gate_buttons[id] = b
	_direction_button = Button.new()
	_direction_button.pressed.connect(toggle_direction)
	gates_row.add_child(_direction_button)
	box.add_child(gates_row)
	_about = Label.new()
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_about)
	_stage = _Stage.new()
	_stage.custom_minimum_size = Vector2(0, 100)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.textures = _textures
	_stage.rules = rules
	box.add_child(_stage)
	var mol_row: HBoxContainer = HBoxContainer.new()
	for id: String in rules.ladder():
		var m: Dictionary = rules.molecule(id)
		var b2: Button = Button.new()
		b2.text = String(m["name"])
		b2.icon = _textures[id]
		b2.expand_icon = true
		b2.custom_minimum_size = Vector2(0, 40)
		b2.add_theme_constant_override("icon_max_width", 36)
		b2.pressed.connect(try_molecule.bind(id))
		mol_row.add_child(b2)
		_molecule_buttons[id] = b2
	box.add_child(mol_row)
	_ladder_label = Label.new()
	_ladder_label.text = "Smallest to largest: " + ", ".join(PackedStringArray(_names(rules.ladder())))
	box.add_child(_ladder_label)
	_result = Label.new()
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.text = "Press a molecule to see if it fits through the gate."
	box.add_child(_result)
	set_gate("villus")


func _names(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		out.append(String(rules.molecule(id)["name"]).to_lower())
	return out


## Marks this gate as the narrowest point of a what-if pathway (see BottleneckMap). Only a hypothetical view may
## show it; the Elyse-bound gate view ignores the call.
func set_bottleneck(info: Dictionary, hypothetical: bool) -> void:
	_bottleneck = {}
	if hypothetical and not info.is_empty() and String(info.get("view", "")) == "membrane":
		_bottleneck = info.duplicate(true)
	_stage.bottleneck = not _bottleneck.is_empty()
	_stage.queue_redraw()


func bottleneck() -> Dictionary:
	return _bottleneck.duplicate(true)


func caption_text() -> String:
	return _stage.caption_text()


## True when the stage caption is inside the stage and does not touch the wall.
func caption_clear() -> bool:
	return _stage.caption_clear()


func set_gate(id: String) -> void:
	if not rules.gates.has(id):
		return
	gate_id = id
	direction = "in"
	for k: String in _gate_buttons:
		(_gate_buttons[k] as Button).button_pressed = (k == id)
	var g: Dictionary = rules.gates[id]
	_about.text = String(g["about"])
	_last = {}
	_result.text = "Press a molecule to see if it fits through the gate."
	_refresh()


func toggle_direction() -> void:
	direction = "out" if direction == "in" else "in"
	_last = {}
	_refresh()


func _refresh() -> void:
	var g: Dictionary = rules.gates[gate_id]
	_direction_button.text = ("Moving into %s" % String(g["into"])) if direction == "in" else "Moving out"
	_stage.gate_name = String(g["name"])
	_stage.direction = direction
	_stage.last_molecule = String(_last.get("molecule", ""))
	_stage.last_passes = bool(_last.get("passes", false))
	_stage.queue_redraw()


func try_molecule(id: String) -> Dictionary:
	var variant: String = "insulin_low" if elyse_variant else ""
	var r: Dictionary = rules.try_pass(gate_id, id, direction, variant)
	r["molecule"] = id
	_last = r
	_result.text = String(r["text"]) + ("  (Passes)" if bool(r["passes"]) else "  (Does not pass)")
	_refresh()
	return r


func result_text() -> String:
	return _result.text


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in ["villus", "alveolus", "membrane"]:
		out.append(_gate_buttons[id] as Control)
	out.append(_direction_button)
	for id: String in rules.ladder():
		out.append(_molecule_buttons[id] as Control)
	return out


## The wall with its opening, and the molecule just tried (shown at the wall: through it if it passed, short of it if not).
class _Stage extends Control:
	var textures: Dictionary = {}
	var rules: TissueRules = null
	var gate_name: String = ""
	var direction: String = "in"
	var last_molecule: String = ""
	var last_passes: bool = false
	var bottleneck: bool = false
	var hypothetical: bool = false
	const CAPTION_STRIP: float = 22.0

	## True when the bottom caption sits inside the stage and clear of both wall pieces.
	func caption_text() -> String:
		return gate_name + " opening" + (": narrowest point" if bottleneck else "")

	func caption_clear() -> bool:
		var w: float = size.x
		var h: float = size.y
		var font: Font = ThemeDB.fallback_font
		var cap_w: float = font.get_string_size(caption_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT).x
		var wall_x: float = w * 0.5 - 14.0
		var box: Rect2 = Rect2(wall_x + 14.0 - cap_w * 0.5, h - CAPTION_STRIP, cap_w, CAPTION_STRIP)
		var wall_h: float = h - CAPTION_STRIP
		var gap: float = minf(wall_h - 20.0, float(rules.opening_limit) * 2.2)
		var gap_top: float = (wall_h - gap) * 0.5
		var lower: Rect2 = Rect2(wall_x, gap_top + gap, 28.0, wall_h - gap_top - gap)
		return Rect2(Vector2.ZERO, size).encloses(box) and not box.intersects(lower)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color("#FBF7EF"))
		var wall_x: float = w * 0.5 - 14.0
		var wall_h: float = h - CAPTION_STRIP
		var gap: float = minf(wall_h - 20.0, float(rules.opening_limit) * 2.2)
		var gap_top: float = (wall_h - gap) * 0.5
		draw_rect(Rect2(wall_x, 0, 28, gap_top), TissueGateView.WALL_COLOUR)
		draw_rect(Rect2(wall_x, gap_top + gap, 28, wall_h - gap_top - gap), TissueGateView.WALL_COLOUR)
		var font: Font = ThemeDB.fallback_font
		if hypothetical:
			draw_string(font, Vector2(6.0, 16.0), "Hypothetical: a what-if run, not Elyse.", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, Color("#1B1B1B"))
		draw_string(font, Vector2(wall_x - 130.0, 16.0), "Outside", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, Color("#1B1B1B"))
		draw_string(font, Vector2(wall_x + 60.0, 16.0), "Inside" if gate_name == "Cell membrane" else "Other side", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, Color("#1B1B1B"))
		var cap: String = caption_text()
		var cap_w: float = font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT).x
		draw_string(font, Vector2(wall_x + 14.0 - cap_w * 0.5, h - 5.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, Color("#1B1B1B"))
		draw_line(Vector2(wall_x - 12.0, gap_top), Vector2(wall_x - 12.0, gap_top + gap), Color("#2B2B2B"), 2.0)
		if last_molecule != "":
			var tex: Texture2D = textures[last_molecule]
			var scale_f: float = 0.6
			var tsize: Vector2 = tex.get_size() * scale_f
			var cy: float = wall_h * 0.5
			var x: float
			if last_passes:
				x = wall_x + 28.0 + 30.0 if direction == "in" else wall_x - 30.0 - tsize.x
			else:
				x = wall_x - 44.0 - tsize.x if direction == "in" else wall_x + 28.0 + 44.0
			draw_texture_rect(tex, Rect2(x, cy - tsize.y * 0.5, tsize.x, tsize.y), false)
			if not last_passes:
				var tx: float = wall_x - 14.0 if direction == "in" else wall_x + 42.0
				draw_line(Vector2(tx - 8.0, cy - 16.0), Vector2(tx + 8.0, cy + 16.0), Color("#2B2B2B"), 3.0)
				draw_line(Vector2(tx - 8.0, cy + 16.0), Vector2(tx + 8.0, cy - 16.0), Color("#2B2B2B"), 3.0)
