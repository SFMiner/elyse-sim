class_name TissueGateView
extends Control
## "What fits?" gates (GDD 4a): villus, alveolus, cell membrane. Pick a gate, then press a molecule to try it. Size decides
## whether it fits; a gas or water then spreads from the side with more of it to the side with less (an arrow shows the way). Click-based only. The answer comes from TissueRules; this view only shows it.
## The Elyse variant of the membrane (glucose locked out for want of insulin) is shown only when the caller says
## the patient view may show it (PatientProfile.can_show_membrane_view).

const WALL_COLOUR: Color = Color("#6E6259")
const LABEL_FONT: int = 14

var rules: TissueRules = TissueRules.load_from()
var gate_id: String = "villus"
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
	var mol_row: HFlowContainer = HFlowContainer.new()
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
	_ladder_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	for k: String in _gate_buttons:
		(_gate_buttons[k] as Button).button_pressed = (k == id)
	var g: Dictionary = rules.gates[id]
	_about.text = String(g["about"])
	_last = {}
	_result.text = "Press a molecule to see if it fits through the gate."
	_refresh()


func _refresh() -> void:
	var g: Dictionary = rules.gates[gate_id]
	_stage.gate_name = String(g["name"])
	_stage.sides = (g["sides"] as Array).duplicate()
	_stage.result = _last.duplicate()
	_stage.play()
	_stage.queue_redraw()


func try_molecule(id: String) -> Dictionary:
	var variant: String = "insulin_low" if elyse_variant else ""
	var r: Dictionary = rules.try_pass(gate_id, id, variant)
	r["molecule"] = id
	_last = r
	var tag: String = "  (Passes)" if String(r["reason"]) == "ok" else ("  (Fits)" if String(r["reason"]) == "no_move" else "  (Does not pass)")
	_result.text = String(r["text"]) + tag
	_refresh()
	return r


func result_text() -> String:
	return _result.text


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in ["villus", "alveolus", "membrane"]:
		out.append(_gate_buttons[id] as Control)
	for id: String in rules.ladder():
		out.append(_molecule_buttons[id] as Control)
	return out


## The wall with its opening, and the molecule just tried. One that fits and moves across gets an arrow through the wall
## (an arrowhead, so it does not rest on colour) and slides along it; with reduced motion the arrow stays and the molecule
## simply rests at its end. A gas or water also shows more dots on the side it spreads from than on the side it spreads to.
## One that is too big (or locked) sits short of the wall with a cross.
class _Stage extends Control:
	var textures: Dictionary = {}
	var rules: TissueRules = null
	var gate_name: String = ""
	var sides: Array = ["", ""]
	var result: Dictionary = {}
	var bottleneck: bool = false
	var hypothetical: bool = false
	var slide: float = 1.0
	var _tween: Tween = null
	const CAPTION_STRIP: float = 22.0
	const ARROW_COLOUR: Color = Color("#1F5F8B")
	const DOT_COLOUR: Color = Color("#6C7A89")

	## The molecule slides along its arrow over one second, once. Reduced motion: it rests at the end at once.
	func play() -> void:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_tween = null
		slide = 1.0
		if result.is_empty() or int(result.get("to", -1)) < 0 or Motion.reduced():
			return
		slide = 0.0
		_tween = create_tween()
		_tween.tween_method(_set_slide, 0.0, 1.0, 1.0)

	func _set_slide(v: float) -> void:
		slide = v
		queue_redraw()

	func _wall_x() -> float:
		return size.x * 0.5 - 14.0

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

	const LABEL_MARGIN: float = 8.0
	## 13 base px is 11 screen px at the smallest UI scale (0.85), the least that stays readable.
	const LABEL_MIN_FONT: int = 13

	## Room for each side name: [left width, right width], measured from the stage edge to LABEL_MARGIN short of the wall.
	func label_room() -> Array[float]:
		var wall_x: float = _wall_x()
		return [wall_x - LABEL_MARGIN - 6.0, size.x - (wall_x + 28.0 + LABEL_MARGIN) - 6.0]

	## How one side name is drawn in the room it has: {lines, size, width}. It keeps the normal size when it fits on one line,
	## then shrinks toward LABEL_MIN_FONT, and only then wraps at a space onto two lines.
	func label_layout(text: String, room: float) -> Dictionary:
		var font: Font = ThemeDB.fallback_font
		var fs: int = TissueGateView.LABEL_FONT
		while fs >= LABEL_MIN_FONT:
			var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if w <= room:
				return {"lines": [text], "size": fs, "width": w}
			fs -= 1
		fs = LABEL_MIN_FONT
		var words: PackedStringArray = text.split(" ")
		var best: Array[String] = [text]
		var best_w: float = INF
		for i: int in range(1, words.size()):
			var l1: String = " ".join(words.slice(0, i))
			var l2: String = " ".join(words.slice(i))
			var w2: float = maxf(font.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if w2 < best_w:
				best_w = w2
				best = [l1, l2]
		return {"lines": best, "size": fs, "width": best_w if best.size() > 1 else font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x}

	func _label_layouts() -> Array[Dictionary]:
		var room: Array[float] = label_room()
		return [label_layout(String(sides[0]), room[0]), label_layout(String(sides[1]), room[1])]

	## The two side names, where they are drawn: [left rect, right rect]. The left one is left-aligned at the stage's left edge and
	## the right one right-aligned at its right edge, so each sits at the far end of its own side and cannot meet the wall.
	## Each rect holds every line (18 px a line).
	func label_rects() -> Array[Rect2]:
		var wall_x: float = _wall_x()
		var y: float = 34.0 if hypothetical else 16.0
		var lay: Array[Dictionary] = _label_layouts()
		var lh: float = 18.0 * float((lay[0]["lines"] as Array).size())
		var rh: float = 18.0 * float((lay[1]["lines"] as Array).size())
		var lw: float = float(lay[0]["width"])
		var rw: float = float(lay[1]["width"])
		return [Rect2(6.0, y - 14.0, lw, lh), Rect2(size.x - 6.0 - rw, y - 14.0, rw, rh)]

	## True when both side names are inside the stage, at least LABEL_MARGIN clear of the wall block on their own side, and do not touch each other.
	func labels_clear() -> bool:
		var r: Array[Rect2] = label_rects()
		var wall_x: float = _wall_x()
		var inside: Rect2 = Rect2(Vector2.ZERO, size)
		return inside.encloses(r[0]) and inside.encloses(r[1]) and r[0].end.x <= wall_x - LABEL_MARGIN + 0.01 and r[1].position.x >= wall_x + 28.0 + LABEL_MARGIN - 0.01 and not r[0].intersects(r[1])

	## The arrow for the molecule just tried: {from: Vector2, to: Vector2} in stage space, or {} when it has none.
	func arrow() -> Dictionary:
		if result.is_empty() or int(result.get("to", -1)) < 0 or not bool(result.get("passes", false)) or String(result.get("reason", "")) != "ok":
			return {}
		var wall_x: float = _wall_x()
		var cy: float = (size.y - CAPTION_STRIP) * 0.5 + 14.0
		var left: Vector2 = Vector2(wall_x - 62.0, cy)
		var right: Vector2 = Vector2(wall_x + 28.0 + 62.0, cy)
		return {"from": left, "to": right} if int(result["to"]) == 1 else {"from": right, "to": left}

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color("#FBF7EF"))
		var wall_x: float = _wall_x()
		var wall_h: float = h - CAPTION_STRIP
		var gap: float = minf(wall_h - 20.0, float(rules.opening_limit) * 2.2)
		var gap_top: float = (wall_h - gap) * 0.5
		draw_rect(Rect2(wall_x, 0, 28, gap_top), TissueGateView.WALL_COLOUR)
		draw_rect(Rect2(wall_x, gap_top + gap, 28, wall_h - gap_top - gap), TissueGateView.WALL_COLOUR)
		var font: Font = ThemeDB.fallback_font
		var ink: Color = Color("#1B1B1B")
		if hypothetical:
			draw_string(font, Vector2(6.0, 16.0), "Hypothetical: a what-if run, not Elyse.", HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, ink)
		var lr: Array[Rect2] = label_rects()
		var lay: Array[Dictionary] = _label_layouts()
		for k: int in 2:
			var lines: Array = lay[k]["lines"]
			for li: int in lines.size():
				var line: String = String(lines[li])
				var lwid: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(lay[k]["size"])).x
				var lxp: float = lr[k].position.x if k == 0 else lr[k].end.x - lwid
				draw_string(font, Vector2(lxp, lr[k].position.y + 14.0 + 18.0 * float(li)), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(lay[k]["size"]), ink)
		var cap: String = caption_text()
		var cap_w: float = font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT).x
		draw_string(font, Vector2(wall_x + 14.0 - cap_w * 0.5, h - 5.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, TissueGateView.LABEL_FONT, ink)
		draw_line(Vector2(wall_x - 12.0, gap_top), Vector2(wall_x - 12.0, gap_top + gap), Color("#2B2B2B"), 2.0)
		if result.is_empty():
			return
		var molecule: String = String(result.get("molecule", ""))
		var tex: Texture2D = textures[molecule]
		var tsize: Vector2 = tex.get_size() * 0.6
		var cy: float = wall_h * 0.5
		var reason: String = String(result.get("reason", ""))
		var arr: Dictionary = arrow()
		if not arr.is_empty():
			var a: Vector2 = arr["from"]
			var b: Vector2 = arr["to"]
			var d: float = signf(b.x - a.x)
			draw_line(a, b - Vector2(d * 10.0, 0.0), ARROW_COLOUR, 4.0)
			draw_colored_polygon(PackedVector2Array([b, b - Vector2(d * 18.0, 11.0), b - Vector2(d * 18.0, -11.0)]), ARROW_COLOUR)
			if String(result.get("cause", "")) == "diffusion":
				_draw_dots(wall_x, cy, int(result["from"]), 6)
				_draw_dots(wall_x, cy, int(result["to"]), 2)
			var x: float = lerpf(a.x + d * 26.0, b.x - d * 34.0, slide)
			draw_texture_rect(tex, Rect2(x - tsize.x * 0.5, cy - 8.0 - tsize.y * 0.5, tsize.x, tsize.y), false)
			return
		var xm: float = wall_x - 44.0 - tsize.x
		draw_texture_rect(tex, Rect2(xm, cy - tsize.y * 0.5, tsize.x, tsize.y), false)
		if reason == "too_big" or reason == "locked":
			var tx: float = wall_x - 14.0
			draw_line(Vector2(tx - 8.0, cy - 16.0), Vector2(tx + 8.0, cy + 16.0), Color("#2B2B2B"), 3.0)
			draw_line(Vector2(tx - 8.0, cy + 16.0), Vector2(tx + 8.0, cy - 16.0), Color("#2B2B2B"), 3.0)

	## Small dots on one side of the wall: more on the side the molecule spreads from, fewer on the side it spreads to.
	func _draw_dots(wall_x: float, cy: float, side: int, count: int) -> void:
		var x0: float = wall_x - 140.0 if side == 0 else wall_x + 28.0 + 76.0
		for i: int in count:
			var col: int = i % 3
			var row: int = i / 3
			draw_circle(Vector2(x0 + float(col) * 22.0, cy + 6.0 + float(row) * 16.0), 4.0, DOT_COLOUR)
