class_name DigestiveAdapter
extends ModuleAdapter
## The digestive module for the case file: the Journey map with one meal travelling the gut.
## Reads stages.glucose.digestion, stages.aa.digestion, waste_starch, waste_protein, tick, ticks_total.
## Draws the food along path("gut"), nutrient dots at the small intestine in proportion to what the
## enzymes broke down, and waste at the colon once the run is done. No time, no random draws except a
## generator seeded from the snapshot, so the same snapshot always gives the same frame.

const SEED_MODULE: int = 0x0D16E57
const SYSTEM_COLOUR: Color = Color("#1B6B4A")   # digestive: solid dark green border (pattern: solid outline)
const MAX_DOTS: int = 14        # dots for a fully digested meal (a display cap, not a model value)
const MAX_WASTE: int = 6
const DOT_SPREAD: Vector2 = Vector2(46.0, 30.0)
const SHAPE_AFTER_STATION: Array[int] = [3, 3, 4, 5, 6, 6]   # carrot picture once station i is behind it
const ENZYME_SLOW_BELOW: float = 0.85    # enzyme factor under this reads as "slower than normal"

var _system: DigestiveSystem = DigestiveSystem.new()
var _view: DigestiveMapView = null
var _token: FoodToken = null
var _buttons: Dictionary = {}           # organ id -> Button
var _gut: PackedVector2Array = PackedVector2Array()
var _full_starch: float = 1.0
var _full_protein: float = 1.0
var _draw_cache: Dictionary = {}
var _overlay: _Overlay = null
var _digest_ticks: float = 150.0


func _init() -> void:
	var base: Dictionary = ConditionProfile.load_config()["base"]
	_full_starch = float(base["starch"])
	_full_protein = float(base["protein"])
	_digest_ticks = float(base["digest_ticks"])
	clip_contents = true
	_view = DigestiveMapView.new()
	_view.setup(_system)
	add_child(_view)
	_token = FoodToken.new()
	_view.add_child(_token)
	_overlay = _Overlay.new()
	_view.add_child(_overlay)
	_build_paths()
	_build_buttons()
	_caption = _make_label("Choose an organ to read what it does.")
	_status = _make_label("")
	_hypo = _make_label("")
	resized.connect(_layout)


func _ready() -> void:
	_layout()


func _build_paths() -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(_system.start_pos)
	for seg: PackedVector2Array in _system.segments:
		for i: int in range(1, seg.size()):
			pts.append(seg[i])
	_gut = pts
	_paths["gut"] = pts
	for i: int in _system.station_count():
		_anchors[String(_system.station_name(i)).to_lower().replace(" ", "_")] = _system.station_pos(i)
	for oid: String in _system.organ_order:
		var box: Rect2 = _system.organs[oid]["box"]
		_anchors["organ_" + oid] = box.get_center()


func _build_buttons() -> void:
	for oid: String in _system.organ_order:
		var b: Button = _add_region(String(_system.organs[oid]["name"]), Color("#F3EEC8"), SYSTEM_COLOUR, _organ_pressed.bind(oid), _organ_focused.bind(oid))
		_buttons[oid] = b


func _organ_focused(oid: String) -> void:
	_view.set_highlight(_station_of_organ(oid))


func _organ_pressed(oid: String) -> void:
	var info: Dictionary = _system.organs[oid]
	_caption.text = "%s: %s." % [info["name"], String(info["function"]).trim_suffix(".")]
	if oid == "small_intestine":
		zoom_requested.emit("villus")


func _station_of_organ(oid: String) -> int:
	for i: int in _system.station_count():
		var st: Dictionary = _system.stations[i]
		if (st["boxes"] as Array).has(oid) or (st["helpers"] as Array).has(oid):
			return i
	return -1


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_view.position = _origin
	var side_x: float = _fit_map(_system.map_size)
	_view.position = _origin
	_view.scale = Vector2(_scale, _scale)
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
	_update_status()


func _on_snapshot() -> void:
	_compute()
	_apply_token()
	_update_status()


## Fractions of the meal's starch and protein the enzymes had broken down by now (0..1).
func digestion_fractions() -> Vector2:
	if _snap.is_empty():
		return Vector2.ZERO
	var st: Dictionary = _snap["stages"]
	var g: float = float((st["glucose"] as Dictionary)["digestion"]) / maxf(_full_starch, 0.001)
	var a: float = float((st["aa"] as Dictionary)["digestion"]) / maxf(_full_protein, 0.001)
	return Vector2(clampf(g, 0.0, 1.0), clampf(a, 0.0, 1.0))


## How well the enzymes are keeping up compared with a healthy run at the same moment (1 = normal).
func enzyme_factor() -> Vector2:
	var f: Vector2 = digestion_fractions()
	var tick: float = float(int(_snap.get("tick", 0)))
	var expected: float = minf(tick / _digest_ticks, 1.0)
	if expected <= 0.0:
		return Vector2.ONE
	return Vector2(clampf(f.x / expected, 0.0, 1.5), clampf(f.y / expected, 0.0, 1.5))


func _progress_point() -> Dictionary:
	# each leg of the route gets an equal share of the run, so the carrot visits every station
	var n: int = _system.station_count()
	var f: float = run_fraction() * float(n)
	var seg: int = clampi(int(floor(f)), 0, n - 1)
	var t: float = clampf(f - float(seg), 0.0, 1.0)
	if run_fraction() >= 1.0:
		seg = n - 1
		t = 1.0
	return {"seg": seg, "t": t, "pos": _system.point_on_segment(seg, t)}


func _last_station_behind(seg: int, t: float) -> int:
	return seg if t >= 1.0 else seg - 1


func _compute() -> void:
	if _snap.is_empty():
		_draw_cache = {}
		return
	var pp: Dictionary = _progress_point()
	var behind: int = _last_station_behind(int(pp["seg"]), float(pp["t"]))
	var shape: int = 1 if behind < 0 else SHAPE_AFTER_STATION[mini(behind, SHAPE_AFTER_STATION.size() - 1)]
	var frac: Vector2 = digestion_fractions()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(_snap["seed"]) ^ SEED_MODULE
	var dots: Array[Dictionary] = []
	# positions are drawn for the full set, so a bigger count only adds dots, never moves them
	var si_pos: Vector2 = _system.station_pos(DigestiveSystem.SMALL_INTESTINE)
	var g_pos: Array[Vector2] = []
	var a_pos: Array[Vector2] = []
	for i: int in MAX_DOTS:
		g_pos.append(si_pos + Vector2(rng.randf_range(-1.0, 1.0) * DOT_SPREAD.x, rng.randf_range(-1.0, 1.0) * DOT_SPREAD.y))
		a_pos.append(si_pos + Vector2(rng.randf_range(-1.0, 1.0) * DOT_SPREAD.x, rng.randf_range(-1.0, 1.0) * DOT_SPREAD.y))
	var reached_si: bool = behind >= DigestiveSystem.SMALL_INTESTINE
	if reached_si:
		for i: int in roundi(frac.x * MAX_DOTS):
			dots.append({"kind": "glucose", "pos": g_pos[i]})
		for i: int in roundi(frac.y * MAX_DOTS):
			dots.append({"kind": "amino_acid", "pos": a_pos[i]})
	var waste: Array[Dictionary] = []
	var colon: Vector2 = _system.station_pos(DigestiveSystem.LARGE_INTESTINE)
	if bool(_snap["done"]):
		var ws: int = roundi(clampf(float(_snap["waste_starch"]) / maxf(_full_starch, 0.001), 0.0, 1.0) * MAX_WASTE)
		var wp: int = roundi(clampf(float(_snap["waste_protein"]) / maxf(_full_protein, 0.001), 0.0, 1.0) * MAX_WASTE)
		for i: int in ws:
			waste.append({"kind": "starch", "pos": colon + Vector2(-44.0 + 44.0 * float(i % 2), -16.0 + 15.0 * float(floori(float(i) / 2.0)))})
		for i: int in wp:
			waste.append({"kind": "protein", "pos": colon + Vector2(52.0 + 44.0 * float(i % 2), -16.0 + 15.0 * float(floori(float(i) / 2.0)))})
	_draw_cache = {"token_pos": pp["pos"], "shape": shape, "dots": dots, "waste": waste, "seg": pp["seg"]}


func _apply_token() -> void:
	if _draw_cache.is_empty():
		_token.visible = false
		_overlay.data = {}
		_overlay.queue_redraw()
		return
	_token.visible = true
	_token.seed_rng(int(_snap["seed"]) ^ SEED_MODULE)
	_overlay.data = _draw_cache
	_overlay.queue_redraw()
	_token.position = _draw_cache["token_pos"]
	_token.set_shape_index(int(_draw_cache["shape"]))
	_view.queue_redraw()


func _view_id() -> String:
	return "digestive"


func _region_buttons() -> Dictionary:
	return _buttons


func draw_data() -> Dictionary:
	return _common_draw_data(_draw_cache.duplicate(true))


func _update_status() -> void:
	if _snap.is_empty():
		_status.text = ""
		return
	var ef: Vector2 = enzyme_factor()
	var parts: Array[String] = []
	var tick: int = int(_snap["tick"])
	parts.append("Meal at %d%% of the way through the gut." % roundi(run_fraction() * 100.0))
	var slow: bool = minf(ef.x, ef.y) < ENZYME_SLOW_BELOW
	parts.append("Enzymes: " + ("working slower than normal." if slow else "working normally."))
	if bool(_snap["done"]) and not (_draw_cache.get("waste", []) as Array).is_empty():
		parts.append("Starch or protein that was not broken down leaves as waste.")
	_status.text = "\n".join(PackedStringArray(parts))
	var p: Button = _buttons.get("pancreas") as Button
	if p != null:
		p.modulate = Color(1, 1, 1, 0.55) if slow and tick > 20 and not (_bottleneck.get("regions", []) as Array).has("pancreas") else Color.WHITE


## Draws the nutrient dots and waste molecules in map space, above the map and the carrot.
class _Overlay extends Node2D:
	var data: Dictionary = {}
	var _tex: Dictionary = {}

	# Textures are fetched here, not inside _draw: a texture first loaded during a draw call rendered white.
	func _init() -> void:
		for k: String in ["starch", "protein"]:
			_tex[k] = DigestiveAdapter.molecule_texture(k)

	func _draw() -> void:
		if data.is_empty():
			return
		for d: Dictionary in data["dots"]:
			var c: Vector2 = d["pos"]
			if String(d["kind"]) == "glucose":
				draw_circle(c, 5.0, Color("#E69F00"))
				draw_arc(c, 5.0, 0.0, TAU, 16, Color(0.2, 0.2, 0.2), 1.5, true)
			else:
				draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color("#CC79A7"))
				draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color(0.2, 0.2, 0.2), false, 1.5)
		for w: Dictionary in data["waste"]:
			var wc: Vector2 = w["pos"]
			var tex: Texture2D = _tex[String(w["kind"])]
			if tex != null:
				var w_size: Vector2 = Vector2(40.0, 40.0 * tex.get_size().y / tex.get_size().x)
				draw_texture_rect(tex, Rect2(wc - w_size * 0.5, w_size), false)


static func molecule_texture(kind: String) -> Texture2D:
	return load("res://assets/molecules/%s.png" % kind) as Texture2D
