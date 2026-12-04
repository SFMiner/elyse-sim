class_name CirculatoryAdapter
extends ModuleAdapter
## The circulatory module for the case file: red blood cells on the loop, plasma carrying what was absorbed.
## Reads rbc_factor, o2_per_cell, plasma_glucose, plasma_aa, tick, ticks_total (and stages.o2.carried for the
## text). Cell count follows rbc_factor; each cell's colour follows how loaded it is (bright red to dark red,
## with stripes when low, so never hue alone). No random draws except dots placed by a generator seeded from
## the snapshot, so the same snapshot always gives the same frame.

const SEED_MODULE: int = 0x0C1C0A
const BASE_RBC: int = 12             # cells drawn for a healthy run (a display count, not a model value)
const MAX_CELLS: int = 18
const LAPS: float = 3.0              # trips round the loop drawn over one standard test (display constant)
const CELL_RADIUS: float = 10.0
const GLUCOSE_PER_DOT: float = 2.0
const AA_PER_DOT: float = 2.0
const MAX_GLUCOSE_DOTS: int = 24
const MAX_AA_DOTS: int = 12
const SIDE_OFFSET: float = 7.0
const SYSTEM_COLOUR: Color = Color("#7A1B1B")   # border of the station labels (dark red, patterned by the box itself)

var _loop: PackedVector2Array = PackedVector2Array()
var _loop_o2: PackedFloat32Array = PackedFloat32Array()
var _loop_len: float = 1.0
var _map: CirculatoryMapView = null
var _cells: Array[BloodCell] = []
var _plasma: _Plasma = null
var _buttons: Dictionary = {}
var _capacity: float = 270.0
var _draw_cache: Dictionary = {}


func _init() -> void:
	_capacity = float(ConditionProfile.load_config()["base"]["o2_capacity"])
	clip_contents = true
	_build_loop()
	_map = CirculatoryMapView.new()
	_map.show_names = false
	add_child(_map)
	_plasma = _Plasma.new()
	_map.add_child(_plasma)
	for i: int in MAX_CELLS:
		var c: BloodCell = BloodCell.new()
		c.radius = CELL_RADIUS
		c.visible = false
		_map.add_child(c)
		_cells.append(c)
	_paths["loop"] = _loop
	for i: int in CirculatoryData.STATION_COUNT:
		var key: String = String(CirculatoryData.station_name(i)).to_lower().replace(" ", "_")
		_anchors[key] = CirculatoryData.station_pos(i)
		var box: Rect2 = CirculatoryData.LABEL_BOXES[i]
		_buttons[i] = _add_region(CirculatoryData.station_name(i), Color("#F6E4E4"), SYSTEM_COLOUR, _station_pressed.bind(i), _station_focused.bind(i))
		_anchors["box_" + key] = box.get_center()
	_caption = _make_label("Choose a part of the loop to read what it does.")
	_status = _make_label("")
	_hypo = _make_label("")
	_key_low = _make_key("Oxygen-poor blood: dark red with stripes")
	_key_high = _make_key("Oxygen-rich blood: bright red, solid")
	_key_cell_high = BloodCell.new()
	_key_cell_high.radius = 9.0
	_key_cell_high.oxygen = 1.0
	add_child(_key_cell_high)
	_key_cell_low = BloodCell.new()
	_key_cell_low.radius = 9.0
	_key_cell_low.oxygen = 0.0
	add_child(_key_cell_low)
	resized.connect(_layout)


var _key_low: Label = null
var _key_high: Label = null
var _key_cell_low: BloodCell = null
var _key_cell_high: BloodCell = null


func _ready() -> void:
	_layout()


func _make_key(text: String) -> Label:
	return _make_label(text)


## Joins the ten segments into one closed loop and records the oxygen profile (0 poor .. 1 rich) along it.
func _build_loop() -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var o2: PackedFloat32Array = PackedFloat32Array()
	for seg: int in CirculatoryData.STATION_COUNT:
		var n: int = 24
		for k: int in n:
			var t: float = float(k) / float(n)
			pts.append(CirculatoryData.point_on_segment(seg, t))
			o2.append(CirculatoryData.o2_on_segment(seg, t))
	_loop = pts
	_loop_o2 = o2
	var total: float = 0.0
	for i: int in pts.size():
		total += pts[i].distance_to(pts[(i + 1) % pts.size()])
	_loop_len = maxf(total, 1.0)


func _loop_at(frac: float) -> Dictionary:
	var f: float = frac - floorf(frac)
	var idx: float = f * float(_loop.size())
	var i0: int = int(floor(idx)) % _loop.size()
	var i1: int = (i0 + 1) % _loop.size()
	var u: float = idx - floor(idx)
	return {"pos": _loop[i0].lerp(_loop[i1], u), "o2": lerpf(_loop_o2[i0], _loop_o2[i1], u), "i": i0}


func _station_focused(i: int) -> void:
	_map.set_highlight(i)


func _station_pressed(i: int) -> void:
	_caption.text = "%s: %s" % [CirculatoryData.station_name(i), String(CirculatoryData.STATIONS[i]["info"])]
	if i == CirculatoryData.LUNG_CAPILLARIES:
		zoom_requested.emit("alveolus")
	elif i == CirculatoryData.BODY_CAPILLARIES:
		zoom_requested.emit("tissue_cell")


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var side_x: float = _fit_map(CirculatoryData.MAP_SIZE)
	_map.position = _origin
	_map.scale = Vector2(_scale, _scale)
	for i: int in CirculatoryData.STATION_COUNT:
		var b: Button = _buttons[i] as Button
		_place(b, CirculatoryData.LABEL_BOXES[i])
		b.clip_text = true
		_fit_name(b, CirculatoryData.station_name(i))
	_layout_side(side_x)
	var side_w: float = maxf(size.x - side_x - MAP_MARGIN, 40.0)
	_key_cell_high.position = Vector2(side_x + 12.0, size.y - 60.0)
	_key_cell_low.position = Vector2(side_x + 12.0, size.y - 30.0)
	_key_high.position = Vector2(side_x + 32.0, size.y - 70.0)
	_key_high.size = Vector2(side_w - 32.0, 20.0)
	_key_low.position = Vector2(side_x + 32.0, size.y - 40.0)
	_key_low.size = Vector2(side_w - 32.0, 20.0)


func _on_options() -> void:
	var labels: bool = bool(_options.get("labels", true))
	for i: int in _buttons:
		(_buttons[i] as Button).visible = labels
	_hypo.text = "Hypothetical: a what-if run, not Elyse." if bool(_options.get("hypothetical", false)) else ""


## How loaded each red blood cell is compared with a full load (0..1). At tick 0 nothing is known: full.
func loaded_fraction() -> float:
	if _snap.is_empty():
		return 1.0
	var tick: int = int(_snap["tick"])
	if tick <= 0:
		return 1.0
	var expected: float = _capacity * float(tick) / float(maxi(int(_snap["ticks_total"]), 1))
	return clampf(float(_snap["o2_per_cell"]) / maxf(expected, 0.001), 0.0, 1.0)


func cell_count() -> int:
	if _snap.is_empty():
		return 0
	return clampi(roundi(float(BASE_RBC) * float(_snap["rbc_factor"])), 0, MAX_CELLS)


func _on_snapshot() -> void:
	_compute()
	_apply()


func _compute() -> void:
	if _snap.is_empty():
		_draw_cache = {}
		return
	var n: int = cell_count()
	var load: float = loaded_fraction()
	var cells: Array[Dictionary] = []
	for i: int in n:
		var at: Dictionary = _loop_at((float(i) + 0.5) / float(n) + run_fraction() * LAPS)
		cells.append({"pos": at["pos"], "o2": clampf(float(at["o2"]) * load, 0.0, 1.0)})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(_snap["seed"]) ^ SEED_MODULE
	var g_spots: Array[Vector2] = []
	var a_spots: Array[Vector2] = []
	for i: int in MAX_GLUCOSE_DOTS:
		g_spots.append(_dot_spot(rng))
	for i: int in MAX_AA_DOTS:
		a_spots.append(_dot_spot(rng))
	var plasma: Array[Dictionary] = []
	var g_n: int = clampi(roundi(float(_snap["plasma_glucose"]) / GLUCOSE_PER_DOT), 0, MAX_GLUCOSE_DOTS)
	var a_n: int = clampi(roundi(float(_snap["plasma_aa"]) / AA_PER_DOT), 0, MAX_AA_DOTS)
	for i: int in g_n:
		plasma.append({"kind": "glucose", "pos": g_spots[i]})
	for i: int in a_n:
		plasma.append({"kind": "amino_acid", "pos": a_spots[i]})
	_draw_cache = {"cells": cells, "plasma": plasma, "count": n, "loaded": load}


func _dot_spot(rng: RandomNumberGenerator) -> Vector2:
	var at: Dictionary = _loop_at(rng.randf())
	var side: float = rng.randf_range(-SIDE_OFFSET, SIDE_OFFSET)
	return (at["pos"] as Vector2) + Vector2(side, rng.randf_range(-3.0, 3.0))


func _apply() -> void:
	if _draw_cache.is_empty():
		for c: BloodCell in _cells:
			c.visible = false
		_plasma.data = {}
		_plasma.queue_redraw()
		_status.text = ""
		return
	var cells: Array = _draw_cache["cells"]
	for i: int in _cells.size():
		var c: BloodCell = _cells[i]
		c.visible = i < cells.size()
		if c.visible:
			c.position = (cells[i] as Dictionary)["pos"]
			c.oxygen = float((cells[i] as Dictionary)["o2"])
	_plasma.data = _draw_cache
	_plasma.queue_redraw()
	var lines: Array[String] = []
	lines.append("Red blood cells on the loop: %d (a healthy run shows %d)." % [int(_draw_cache["count"]), BASE_RBC])
	lines.append("Each cell is %d%% loaded with oxygen." % roundi(float(_draw_cache["loaded"]) * 100.0))
	var piled: int = _count_kind("glucose")
	if piled > 0:
		lines.append("Glucose is collecting in the blood (%d dots)." % piled)
	_status.text = "\n".join(PackedStringArray(lines))


func _count_kind(kind: String) -> int:
	var n: int = 0
	for d: Dictionary in _draw_cache.get("plasma", []):
		if String(d["kind"]) == kind:
			n += 1
	return n


func _view_id() -> String:
	return "circulatory"


func draw_data() -> Dictionary:
	return _common_draw_data(_draw_cache.duplicate(true))


## Plasma dots (glucose circles, amino acid squares) over the vessels, in map space.
class _Plasma extends Node2D:
	var data: Dictionary = {}

	func _draw() -> void:
		if data.is_empty():
			return
		for d: Dictionary in data["plasma"]:
			var c: Vector2 = d["pos"]
			if String(d["kind"]) == "glucose":
				draw_circle(c, 4.5, Color("#E69F00"))
				draw_arc(c, 4.5, 0.0, TAU, 14, Color(0.15, 0.15, 0.15), 1.5, true)
			else:
				draw_rect(Rect2(c - Vector2(4.5, 4.5), Vector2(9, 9)), Color("#CC79A7"))
				draw_rect(Rect2(c - Vector2(4.5, 4.5), Vector2(9, 9)), Color(0.15, 0.15, 0.15), false, 1.5)
