class_name RespiratoryAdapter
extends ModuleAdapter
## The respiratory module for the case file: the Journey of a Breath map, breathing as the model run goes on.
## Reads measures.o2_breath, stages.o2.airway, tick, ticks_total. The breath phase comes from the run
## position (DISPLAY_BREATHS breaths per standard test, a display constant, not a model value). The gas
## dots are replayed from the start of the current half-breath with a generator seeded from the snapshot,
## so the same snapshot always gives the same frame. Fewer oxygen taken in means fewer dots and a
## smaller lung movement.

const SEED_MODULE: int = 0x0B2EA7
const DISPLAY_BREATHS: int = 14
const REPLAY_STEP: float = 0.05          # seconds of drawn time per replay step
const LUNG_SHOWN_MIN: float = 0.35       # a very weak breath still moves the lungs a little
const SYSTEM_COLOUR: Color = Color("#4B2E83")   # respiratory overlay violet (docs/STYLE.md)
const PHASE_TEXT: Array[String] = ["Breathing in", "Breathing out"]
const INHALE_TIME: float = 4.5           # drawn seconds for the replay, from the Journey sim
const EXHALE_TIME: float = 5.0

var _system: RespiratorySystem = RespiratorySystem.new()
var _below: RespiratoryMapView = null
var _above: RespiratoryMapView = null
var _gas: GasCloud = null
var _buttons: Dictionary = {}
var _healthy_o2: float = 25.0
var _draw_cache: Dictionary = {}
var _outline: _Outline = null


func _init() -> void:
	_healthy_o2 = float(ConditionProfile.load_config()["base"]["o2_per_breath"])
	clip_contents = true
	_below = RespiratoryMapView.new()
	_below.setup(_system, false)
	add_child(_below)
	_gas = GasCloud.new()
	_gas.setup(_system)
	_below.add_child(_gas)
	_above = RespiratoryMapView.new()
	_above.setup(_system, true)
	_below.add_child(_above)
	_paths["airway"] = PackedVector2Array(RespiratorySystem.AIRFLOW)
	for i: int in _system.station_count():
		_anchors[String(_system.station_name(i)).to_lower().replace(" & ", "_").replace(" ", "_")] = _system.station_pos(i)
	for oid: String in _system.organ_order:
		var box: Rect2 = _system.organs[oid]["box"]
		_anchors["organ_" + oid] = box.get_center()
		_buttons[oid] = _add_region(String(_system.organs[oid]["name"]), Color("#E9E6F2"), SYSTEM_COLOUR, _organ_pressed.bind(oid), _organ_focused.bind(oid))
	_outline = _Outline.new()
	_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_outline)
	_caption = _make_label("Choose an organ to read what it does.")
	_status = _make_label("")
	_hypo = _make_label("")
	resized.connect(_layout)


func _ready() -> void:
	_layout()


func _organ_focused(oid: String) -> void:
	_below.set_highlight(_station_of_organ(oid))


func _organ_pressed(oid: String) -> void:
	var info: Dictionary = _system.organs[oid]
	_caption.text = "%s: %s." % [info["name"], String(info["function"]).trim_suffix(".")]
	if oid == "bronchioles" or oid == "left_lung" or oid == "right_lung":
		zoom_requested.emit("alveolus")


func _station_of_organ(oid: String) -> int:
	for i: int in _system.station_count():
		var st: Dictionary = _system.stations[i]
		if (st["boxes"] as Array).has(oid) or (st["helpers"] as Array).has(oid):
			return i
	return -1


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var side_x: float = _fit_map(_system.map_size)
	_below.position = _origin
	_below.scale = Vector2(_scale, _scale)
	_outline.rect = Rect2(_origin, _system.map_size * _scale)
	_outline.queue_redraw()
	for oid: String in _system.organ_order:
		var b: Button = _buttons[oid] as Button
		_place(b, _system.organs[oid]["box"])
		b.clip_text = true
		_fit_name(b, String((_system.organs[oid] as Dictionary)["name"]))
	_layout_side(side_x)


func _on_options() -> void:
	var labels: bool = bool(_options.get("labels", true))
	for oid: String in _buttons:
		(_buttons[oid] as Button).visible = labels
	_hypo.text = "Hypothetical: a what-if run, not Elyse." if bool(_options.get("hypothetical", false)) else ""


## Oxygen taken in per breath, compared with a healthy breath (1 = normal).
func intake_ratio() -> float:
	if _snap.is_empty():
		return 1.0
	return clampf(float((_snap["measures"] as Dictionary)["o2_breath"]) / maxf(_healthy_o2, 0.001), 0.0, 1.5)


func _on_snapshot() -> void:
	_compute()
	_apply()


func _eased(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _compute() -> void:
	if _snap.is_empty():
		_draw_cache = {}
		return
	var pos: float = run_fraction() * float(DISPLAY_BREATHS)
	var index: int = clampi(int(floor(pos)), 0, DISPLAY_BREATHS - 1)
	var frac: float = pos - float(index)
	if run_fraction() >= 1.0:
		frac = 1.0
	var inhale: bool = frac < 0.5
	var t: float = frac * 2.0 if inhale else (frac - 0.5) * 2.0
	var raw_amount: float = _eased(t) if inhale else 1.0 - _eased(t)
	var ratio: float = intake_ratio()
	var shown: float = raw_amount * clampf(ratio, LUNG_SHOWN_MIN, 1.0)
	var count: int = roundi(float(GasCloud.DOT_COUNT) * minf(ratio, 1.0))
	# replay this half-breath from its start with a seeded generator
	_gas.seed_rng((int(_snap["seed"]) ^ SEED_MODULE) + index * 7919 + (0 if inhale else 104729))
	_gas.dot_count = count
	_gas.clear()
	var duration: float = INHALE_TIME if inhale else EXHALE_TIME
	var total: float = t * duration
	var done: bool = bool(_snap["done"])
	if not done and count > 0:
		if inhale:
			_gas.start_inhale(duration)
		else:
			_gas.start_exhale(duration)
		var elapsed: float = 0.0
		while elapsed < total - 0.0001:
			var step: float = minf(REPLAY_STEP, total - elapsed)
			_gas.advance(step, shown)
			elapsed += step
	_gas.advance(0.0, shown)
	var dots: Array[Dictionary] = []
	for d: Dictionary in _gas.draw_list():
		dots.append({"kind": "oxygen" if bool(d["oxygen"]) else "carbon_dioxide", "pos": d["pos"], "radius": snappedf(float(d["radius"]), 0.001)})
	_draw_cache = {"breath": index + 1, "phase": 0 if inhale else 1, "amount": shown, "dots": dots, "dot_count": count}


func _apply() -> void:
	_below.set_breath(float(_draw_cache.get("amount", 0.0)))
	_above.set_breath(float(_draw_cache.get("amount", 0.0)))
	if _draw_cache.is_empty():
		_status.text = ""
		return
	var ratio: float = intake_ratio()
	var lines: Array[String] = []
	lines.append("Breath %d of %d: %s." % [int(_draw_cache["breath"]), DISPLAY_BREATHS, PHASE_TEXT[int(_draw_cache["phase"])].to_lower()])
	var taken: int = roundi(float((_snap["measures"] as Dictionary)["o2_breath"]))
	lines.append("Each breath brings in %d oxygen (a healthy breath brings in %d)." % [taken, roundi(_healthy_o2)])
	if ratio < 0.85:
		lines.append("Less air reaches the lungs than normal, so the lungs move less.")
	_status.text = "\n".join(PackedStringArray(lines))


func _view_id() -> String:
	return "respiratory"


func _region_buttons() -> Dictionary:
	return _buttons


func draw_data() -> Dictionary:
	var d: Dictionary = _common_draw_data(_draw_cache.duplicate(true))
	d["outline"] = outline_shown()
	return d


## The dotted outline (docs/STYLE.md: respiratory = dotted outline) is the non-colour cue for this system.
## It is drawn whenever the module is shown.
func outline_shown() -> bool:
	return is_visible_in_tree() and _outline != null and _outline.rect.size.x > 0.0 and _outline.rect.size.y > 0.0


## Dotted rectangle around the map.
class _Outline extends Control:
	const DASH: float = 3.0
	const GAP: float = 5.0
	const WIDTH: float = 2.5
	var rect: Rect2 = Rect2()

	func _draw() -> void:
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return
		var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]
		for i: int in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[i + 1]
			var length: float = a.distance_to(b)
			var dir: Vector2 = (b - a) / maxf(length, 0.001)
			var at: float = 0.0
			while at < length:
				var to: float = minf(at + DASH, length)
				draw_line(a + dir * at, a + dir * to, RespiratoryAdapter.SYSTEM_COLOUR, WIDTH)
				at += DASH + GAP
