extends SceneTree
## Phase 5 step 4 (colour): colour-vision simulation, contrast and the reserved molecule colours.
##
## 1. The arithmetic (scripts/ui/colour_check.gd) is checked against known values first.
## 2. Colours that mean different things in the same view must stay at least 20 CIE76 delta E apart under normal
##    vision, protan, deutan, tritan and greyscale. A pair that cannot is allowed only when it names the non-colour cue
##    that separates it (shape, letter, label, pattern); the closest pair under each simulation is printed either way.
## 3. Text is at least 4.5:1 against its own fill; graphics that carry meaning (arrows, the gate wall, rings, grid marks)
##    are at least 3:1 against what is next to them (WCAG 1.4.11). Dark-panel drawing is checked on the dark and on the
##    high-contrast palettes of the shell.
## 4. The reserved molecule colours (docs/STYLE.md) appear on molecules only: no other colour in the views is within
##    delta E 5 of one. A scan of the colour literals in each file keeps the tables below from going stale.

const EXPECTED_CHECKS: int = 521
const MIN_DELTA_E: float = 20.0
const SAME_COLOUR_DELTA_E: float = 5.0
const MIN_TEXT: float = 4.5
const MIN_GRAPHIC: float = 3.0
const CREAM: Color = Color("#FBF7EF")
const CELL_FILL: Color = Color("#F3EEC8")
const INK: Color = Color("#2B2B2B")
## Molecule icon -> the reserved colour it is drawn in (docs/STYLE.md). Starch and protein are chains of glucose and
## amino acid, so they share a colour with their parts on purpose; their size and shape and their name separate them.
const MOLECULE_COLOURS: Dictionary = {
	"water": Color("#56B4E9"), "oxygen": Color("#0072B2"), "carbon_dioxide": Color("#6B6B6B"),
	"glucose": Color("#E69F00"), "amino_acid": Color("#CC79A7"), "starch": Color("#E69F00"), "protein": Color("#CC79A7"),
}
## Files that draw molecules themselves, and which: they may use those molecules' colours and no others.
const MOLECULE_DRAWERS: Dictionary = {"circulatory_adapter.gd": ["glucose", "amino_acid", "starch", "protein"]}
const FAMILIES: Array = [["glucose", "starch"], ["amino_acid", "protein"]]

var _pass: int = 0
var _fail: int = 0
var _texts: int = 0
var _graphics: int = 0
var _pairs: int = 0
var _notes: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	_arithmetic()
	_molecule_icons()
	_pair_tables()
	_contrast_tables()
	_reserved_colours()
	for n: String in _notes:
		print("INFO ", n)
	print("INFO text checks: %d, graphic checks: %d, pair views: %d" % [_texts, _graphics, _pairs])
	print("colour tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


# === 1. arithmetic ===

func _arithmetic() -> void:
	var white: Color = Color.WHITE
	var black: Color = Color.BLACK
	_check(is_equal_approx(ColourCheck.contrast(white, black), 21.0), "contrast: black on white is 21")
	_check(is_equal_approx(ColourCheck.contrast(white, white), 1.0), "contrast: a colour against itself is 1")
	_check(absf(ColourCheck.contrast(Color("#767676"), white) - 4.54) < 0.02, "contrast: #767676 on white is the well-known 4.54")
	_check(absf(ColourCheck.delta_e(white, black) - 100.0) < 0.1, "delta E: white to black is 100")
	_check(ColourCheck.delta_e(Color("#E69F00"), Color("#E69F00")) < 0.001, "delta E: a colour against itself is 0")
	_check(ColourCheck.simulate(Color("#E69F00"), "normal").is_equal_approx(Color("#E69F00")), "simulation: normal vision changes nothing")
	for mode: String in ["protan", "deutan", "tritan"]:
		var grey: Color = ColourCheck.simulate(Color("#808080"), mode)
		_check(absf(grey.r - 0.502) < 0.01 and absf(grey.g - 0.502) < 0.01 and absf(grey.b - 0.502) < 0.01, "simulation: a mid grey stays grey under %s" % mode)
	# pure red and pure green, the classic pair, collapse together for protan and deutan and stay apart for tritan
	var red: Color = Color("#FF0000")
	var green: Color = Color("#00C000")
	_check(ColourCheck.delta_e_under(red, green, "normal") > 80.0, "simulation: red and green are far apart for normal vision")
	_check(ColourCheck.delta_e_under(red, green, "deutan") < 45.0, "simulation: red and green are much closer under deutan")
	_check(ColourCheck.delta_e_under(red, green, "protan") < 45.0, "simulation: red and green are much closer under protan")
	var blue: Color = Color("#0000C0")
	var yellow: Color = Color("#E0E000")
	_check(ColourCheck.delta_e_under(blue, yellow, "tritan") < ColourCheck.delta_e_under(blue, yellow, "normal") * 0.6, "simulation: blue and yellow are much closer under tritan")
	var g: Color = ColourCheck.simulate(Color("#CC79A7"), "grey")
	_check(is_equal_approx(g.r, g.g) and is_equal_approx(g.g, g.b), "simulation: greyscale has equal channels")
	_check(ColourCheck.closest_pair({"a": red, "b": green, "c": Color("#FF0010")}, "normal")["a"] == "a", "closest pair: finds the near copy")


# === 2a. the molecule icons themselves ===

## The picker row shows all seven icons at once. Two of them closer than 20 under some simulation must differ in
## silhouette (opaque area by at least 25%, or width to height by at least 25%): the shape then carries it.
func _molecule_icons() -> void:
	var fills: Dictionary = {}
	var shapes: Dictionary = {}
	for id: String in MOLECULE_COLOURS:
		var img: Image = Image.load_from_file("res://assets/molecules/%s.png" % id)
		_check(img != null, "icon %s loads" % id)
		if img == null:
			continue
		var fill: Color = ColourCheck.fill_colour(img, INK)
		fills[id] = fill
		shapes[id] = _silhouette(img)
		var want: Color = MOLECULE_COLOURS[id]
		_check(ColourCheck.delta_e(fill, want) < SAME_COLOUR_DELTA_E, "icon %s: its flat fill %s is the reserved colour %s" % [id, fill.to_html(false), want.to_html(false)])
	var ids: Array = fills.keys()
	for mode: String in ColourCheck.MODES:
		var closest: Dictionary = {}
		var needs_shape: int = 0
		for i: int in ids.size():
			for j: int in range(i + 1, ids.size()):
				var a: String = String(ids[i])
				var b: String = String(ids[j])
				if _same_family(a, b):
					continue
				var de: float = ColourCheck.delta_e_under(fills[a] as Color, fills[b] as Color, mode)
				if closest.is_empty() or de < float(closest["de"]):
					closest = {"a": a, "b": b, "de": de}
				if de < MIN_DELTA_E:
					needs_shape += 1
				_check(de >= MIN_DELTA_E or _shapes_differ(shapes[a] as Dictionary, shapes[b] as Dictionary), "icons under %s: %s and %s are %.1f apart (under %.0f) and their silhouettes are not different enough" % [mode, a, b, de, MIN_DELTA_E])
		_notes.append("molecule icons, %s: closest pair %s / %s, delta E %.1f (%d pair(s) under 20 rest on shape)" % [mode, closest["a"], closest["b"], float(closest["de"]), needs_shape])
		_check(not closest.is_empty(), "icons under %s: there is a closest pair" % mode)
	# a family (starch and glucose, protein and amino acid) shares a colour on purpose; it must differ in size
	for fam: Array in FAMILIES:
		_check(_shapes_differ(shapes[fam[0]] as Dictionary, shapes[fam[1]] as Dictionary), "icons: %s and %s share a colour on purpose and differ in silhouette" % [fam[0], fam[1]])


func _same_family(a: String, b: String) -> bool:
	for fam: Array in FAMILIES:
		if fam.has(a) and fam.has(b):
			return true
	return false


## {area, aspect} of the pixels with alpha of at least 0.5.
func _silhouette(img: Image) -> Dictionary:
	var area: int = 0
	var x0: int = img.get_width()
	var y0: int = img.get_height()
	var x1: int = 0
	var y1: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a >= 0.5:
				area += 1
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	return {"area": float(area), "aspect": float(x1 - x0 + 1) / float(maxi(y1 - y0 + 1, 1))}


func _shapes_differ(a: Dictionary, b: Dictionary) -> bool:
	var area_ratio: float = maxf(float(a["area"]), float(b["area"])) / maxf(minf(float(a["area"]), float(b["area"])), 1.0)
	var aspect_ratio: float = maxf(float(a["aspect"]), float(b["aspect"])) / maxf(minf(float(a["aspect"]), float(b["aspect"])), 0.01)
	return area_ratio >= 1.25 or aspect_ratio >= 1.25


# === 2b. colours that mean different things in the same view ===

## Each view is {name, colours: {name: Color}, cues: {"a|b": the non-colour cue}}. The gate stage shows one molecule at a
## time, so it is checked once per molecule.
func _pair_tables() -> void:
	var gas: Dictionary = _consts("res://scripts/modules/respiratory/gas_cloud.gd")
	var circ_data: Dictionary = _consts("res://scripts/modules/circulatory/circulatory_data.gd")
	var circ_map: Dictionary = _consts("res://scripts/modules/circulatory/circulatory_map_view.gd")
	var dig_map: Dictionary = _consts("res://scripts/modules/digestive/digestive_map_view.gd")
	var resp_map: Dictionary = _consts("res://scripts/modules/respiratory/respiratory_map_view.gd")
	var gate: Dictionary = _inner_consts("res://scripts/ui/tissue_gate_view.gd", "_Stage")
	var gate_outer: Dictionary = _consts("res://scripts/ui/tissue_gate_view.gd")
	var views: Array[Dictionary] = []
	for id: String in ["water", "oxygen", "carbon_dioxide", "glucose", "amino_acid"]:
		views.append({
			"name": "gate stage with %s" % id,
			"colours": {"arrow": gate["ARROW_COLOUR"], "dots": gate["DOT_COLOUR"], "wall": gate_outer["WALL_COLOUR"], "icon": MOLECULE_COLOURS[id]},
			"cues": {
				"arrow|icon": "shape: an arrowhead on a line, and the icon is an outlined shape",
				"dots|icon": "shape and place: small plain dots beside the wall, the icon sits on the arrow",
				"wall|icon": "shape: a solid block with a gap, and the icon is an outlined shape",
				"arrow|wall": "shape: a line with a head against a solid block",
				"arrow|dots": "shape: a line with a head against small dots",
				"dots|wall": "shape: dots against a solid block",
			}})
	views.append({
		"name": "respiratory map",
		"colours": {"oxygen dot": gas["COL_OXYGEN"], "carbon dioxide dot": gas["COL_CARBON_DIOXIDE"], "overlay violet": Color("#4B2E83"), "highlight ring": resp_map["COL_HIGHLIGHT"]},
		"cues": {
			"oxygen dot|carbon dioxide dot": "shape: a carbon dioxide dot has a dark centre, an oxygen dot is plain (gas_cloud.gd CENTRE_FRACTION; the two are also never drawn together, inhale then exhale)",
			"oxygen dot|overlay violet": "label and pattern: the overlay is a labelled dotted border, the gas is a moving dot (docs/STYLE.md)",
			"carbon dioxide dot|overlay violet": "label and pattern: the overlay is a labelled dotted border, the gas is a moving dot",
			"oxygen dot|highlight ring": "shape: a pulsing ring on an organ, against a small dot",
			"carbon dioxide dot|highlight ring": "shape: a pulsing ring on an organ, against a small dot",
		}})
	views.append({
		"name": "circulatory map",
		"colours": {"oxygen-rich blood": circ_data["COLOR_HIGH_O2"], "oxygen-poor blood": circ_data["COLOR_LOW_O2"],
				"highlight ring": circ_map["COL_HIGHLIGHT"], "question mark": circ_map["COL_QUESTION"], "label border": Color("#7A1B1B")},
		"cues": {
			"oxygen-rich blood|oxygen-poor blood": "pattern: the poor blood carries a diagonal stripe",
			"oxygen-rich blood|question mark": "shape: a filled cell against a question-mark glyph",
			"oxygen-poor blood|question mark": "shape: a filled cell against a question-mark glyph",
			"oxygen-poor blood|label border": "label: the border belongs to a text box, the blood is a cell",
			"oxygen-rich blood|label border": "label: the border belongs to a text box, the blood is a cell",
			"question mark|label border": "shape: a question-mark glyph against a box border",
			"oxygen-poor blood|highlight ring": "shape: a pulsing ring on a station against a filled cell",
			"oxygen-rich blood|highlight ring": "shape: a pulsing ring on a station against a filled cell",
		}})
	views.append({
		"name": "digestive map",
		"colours": {"highlight ring": dig_map["COL_HIGHLIGHT"], "overlay green": Color("#1B6B4A"), "glucose dot": MOLECULE_COLOURS["glucose"], "amino acid dot": MOLECULE_COLOURS["amino_acid"]},
		"cues": {
			"highlight ring|overlay green": "shape and label: a pulsing ring on an organ, against a solid border around a labelled button",
			"highlight ring|glucose dot": "shape: a ring around an organ, against a small dot with an outline",
			"highlight ring|amino acid dot": "shape: a ring around an organ, against a small square with an outline",
			"glucose dot|amino acid dot": "shape: glucose is a circle and amino acid is a square (digestive_adapter.gd)",
			"overlay green|glucose dot": "shape and label: a border round a labelled button, against a small dot",
			"overlay green|amino acid dot": "shape and label: a border round a labelled button, against a small square",
		}})
	views.append({
		"name": "mitochondrion atoms",
		"colours": {"carbon": Color("#5A5A5A"), "oxygen": Color("#D9D9D9"), "hydrogen": Color("#FFFFFF")},
		"cues": {"oxygen|hydrogen": "letter: each atom has its element letter inside it (C, O, H), so the element never depends on colour"},
	})
	# controls: the cues are load-bearing. Oxygen and carbon dioxide really are one grey; the shape is what separates them.
	_check(ColourCheck.delta_e_under(MOLECULE_COLOURS["oxygen"] as Color, MOLECULE_COLOURS["carbon_dioxide"] as Color, "grey") < SAME_COLOUR_DELTA_E, "control: oxygen blue and carbon dioxide grey are the same lightness in greyscale")
	_check(float(gas["CENTRE_FRACTION"]) >= 0.25, "the carbon dioxide dot's dark centre is big enough to see (%.2f of its radius)" % float(gas["CENTRE_FRACTION"]))
	_check(ColourCheck.contrast(Color("#EDEDED"), Color.WHITE) < MIN_GRAPHIC, "control: light ink on white would fail the graphic check")
	for v: Dictionary in views:
		_pairs += 1
		var vname: String = String(v["name"])
		var colours: Dictionary = v["colours"]
		var cues: Dictionary = v["cues"]
		var keys: Array = colours.keys()
		for mode: String in ColourCheck.MODES:
			var worst: Dictionary = {}
			for i: int in keys.size():
				for j: int in range(i + 1, keys.size()):
					var a: String = String(keys[i])
					var b: String = String(keys[j])
					var de: float = ColourCheck.delta_e_under(colours[a] as Color, colours[b] as Color, mode)
					if worst.is_empty() or de < float(worst["de"]):
						worst = {"a": a, "b": b, "de": de}
					var cue: String = String(cues.get("%s|%s" % [a, b], cues.get("%s|%s" % [b, a], "")))
					_check(de >= MIN_DELTA_E or cue != "", "%s under %s: %s and %s are %.1f apart (under %.0f) and no other cue is named" % [vname, mode, a, b, de, MIN_DELTA_E])
			_check(not worst.is_empty(), "%s under %s: has a closest pair" % [vname, mode])
			_notes.append("%s, %s: closest pair %s / %s, delta E %.1f" % [vname, mode, worst["a"], worst["b"], float(worst["de"])])


# === 3. contrast ===

func _contrast_tables() -> void:
	var dark: Color = SkTheme.palette("dark")["panel"]
	var hc: Color = SkTheme.palette("high_contrast")["panel"]
	var gate: Dictionary = _inner_consts("res://scripts/ui/tissue_gate_view.gd", "_Stage")
	var gate_outer: Dictionary = _consts("res://scripts/ui/tissue_gate_view.gd")
	var gas: Dictionary = _consts("res://scripts/modules/respiratory/gas_cloud.gd")
	var circ_data: Dictionary = _consts("res://scripts/modules/circulatory/circulatory_data.gd")
	var circ_map: Dictionary = _consts("res://scripts/modules/circulatory/circulatory_map_view.gd")
	var dig_map: Dictionary = _consts("res://scripts/modules/digestive/digestive_map_view.gd")
	var resp_map: Dictionary = _consts("res://scripts/modules/respiratory/respiratory_map_view.gd")
	var ink_text: Color = Color("#1B1B1B")
	var light_ink: Color = Color("#EDEDED")
	# [what, foreground, background, minimum]
	var rows: Array = [
		["gate view: side names, caption and the what-if line on the cream backdrop", ink_text, CREAM, MIN_TEXT],
		["tissue cells: names, need words and the energy words on the cell fill", ink_text, CELL_FILL, MIN_TEXT],
		["station buttons (digestive): label on the region fill", ink_text, Color("#F3EEC8"), MIN_TEXT],
		["station buttons (circulatory): label on the region fill", ink_text, Color("#F6E4E4"), MIN_TEXT],
		["station buttons (respiratory): label on the region fill", ink_text, Color("#E9E6F2"), MIN_TEXT],
		["circulatory map: station name on the white map", circ_map["COL_TEXT"], Color.WHITE, MIN_TEXT],
		["circulatory map: station name on the highlight box fill", circ_map["COL_TEXT"], circ_map["COL_BOX_FILL"], MIN_TEXT],
		["circulatory map: the question mark on the white map", circ_map["COL_QUESTION"], Color.WHITE, MIN_TEXT],
		["panels, dark palette: light ink (Rest / Jog gauges, mitochondrion labels, repair words, grid marks)", light_ink, dark, MIN_TEXT],
		["panels, high-contrast palette: the same light ink", light_ink, hc, MIN_TEXT],
		["mitochondrion atoms: white letter on carbon", Color("#FFFFFF"), Color("#5A5A5A"), MIN_TEXT],
		["mitochondrion atoms: dark letter on oxygen", ink_text, Color("#D9D9D9"), MIN_TEXT],
		["mitochondrion atoms: dark letter on hydrogen", ink_text, Color("#FFFFFF"), MIN_TEXT],
		["journal tiles: number on a tile inside the healthy band", Color.BLACK, Color(0.82, 0.92, 0.82), MIN_TEXT],
		["journal tiles: number on a tile outside the healthy band", Color.BLACK, Color(0.95, 0.8, 0.6), MIN_TEXT],
		["food token: 'Nutrients to blood' label (white outline) on the white map", Color(0.12, 0.2, 0.12), Color.WHITE, MIN_TEXT],
	]
	for r: Array in rows:
		_texts += 1
		var c: float = ColourCheck.contrast(r[1] as Color, r[2] as Color)
		_check(c >= float(r[3]), "text %s: %.2f:1 (needs %.1f)" % [r[0], c, float(r[3])])
	# graphics that carry meaning
	var graphics: Array = [
		["gate view: the arrow on the cream backdrop", gate["ARROW_COLOUR"], CREAM],
		["gate view: the wall on the cream backdrop", gate_outer["WALL_COLOUR"], CREAM],
		["gate view: the diffusion dots on the cream backdrop", gate["DOT_COLOUR"], CREAM],
		["gate view: the opening marker and the cross on the cream backdrop", INK, CREAM],
		["gate view: a molecule icon's outline on the cream backdrop", INK, CREAM],
		["tissue cells: the outlines and the need bars on the cell fill", INK, CELL_FILL],
		["evidence bars: the value bar on the healthy-band track", INK, Color("#F1EFE8")],
		["evidence bars: the band outline on the track", INK, Color("#F1EFE8")],
		["journal tiles: a tile inside the band, against the dark panel", Color(0.82, 0.92, 0.82), dark],
		["journal tiles: a tile outside the band, against the dark panel", Color(0.95, 0.8, 0.6), dark],
		["panels, dark palette: blocks, rings, crosses and the filled or empty mark", light_ink, dark],
		["panels, high-contrast palette: the same strokes", light_ink, hc],
		["mitochondrion atoms: the carbon atom against the dark panel (it also has a light ring)", light_ink, dark],
		["mitochondrion atoms: the oxygen atom against the dark panel", Color("#D9D9D9"), dark],
		["mitochondrion atoms: the hydrogen atom against the dark panel", Color("#FFFFFF"), dark],
		["mitochondrion atoms: the oxygen atom against the high-contrast panel", Color("#D9D9D9"), hc],
		["mitochondrion view: the grid lines against the dark panel", Color("#8A8A8A"), dark],
		["respiratory map: oxygen dots on the white map", gas["COL_OXYGEN"], Color.WHITE],
		["respiratory map: carbon dioxide dots on the white map", gas["COL_CARBON_DIOXIDE"], Color.WHITE],
		["respiratory map: the highlight ring on the white map", resp_map["COL_HIGHLIGHT"], Color.WHITE],
		["respiratory map: the overlay violet border on its region fill", Color("#4B2E83"), Color("#E9E6F2")],
		["digestive map: the highlight ring on the white map", dig_map["COL_HIGHLIGHT"], Color.WHITE],
		["digestive map: the green border on its region fill", Color("#1B6B4A"), Color("#F3EEC8")],
		["circulatory map: the highlight ring on the white map", circ_map["COL_HIGHLIGHT"], Color.WHITE],
		["circulatory map: the box border on the box fill", circ_map["COL_BOX_BORDER"], circ_map["COL_BOX_FILL"]],
		["circulatory map: the label border on its region fill", Color("#7A1B1B"), Color("#F6E4E4")],
		["circulatory map: oxygen-rich blood on the white map", circ_data["COLOR_HIGH_O2"], Color.WHITE],
		["circulatory map: oxygen-poor blood on the white map", circ_data["COLOR_LOW_O2"], Color.WHITE],
		["station dots: the outline (0.2 grey) on the white map", Color(0.2, 0.2, 0.2), Color.WHITE],
		["the focus ring, dark palette: yellow on the dark panel", Color(1.0, 0.85, 0.29), dark],
	]
	for g: Array in graphics:
		_graphics += 1
		var c: float = ColourCheck.contrast(g[1] as Color, g[2] as Color)
		_check(c >= MIN_GRAPHIC, "graphic %s: %.2f:1 (needs %.1f)" % [g[0], c, MIN_GRAPHIC])


# === 4. the reserved molecule colours ===

func _reserved_colours() -> void:
	var reserved: Dictionary = MOLECULE_COLOURS
	# the check can tell: a near copy is caught, a clearly different colour is not
	_check(_nearest_reserved(Color("#E6A004"), reserved) == "glucose", "reserved: a near copy of glucose amber is caught")
	_check(_nearest_reserved(Color("#7FB069"), reserved) == "", "reserved: the sweater green is not close to any molecule colour")
	# every colour literal in these files is not a molecule colour (they draw no molecules; icons are textures)
	var files: Array[String] = [
		"res://scripts/ui/tissue_gate_view.gd", "res://scripts/ui/tissue_cell_view.gd", "res://scripts/ui/mitochondrion_view.gd",
		"res://scripts/ui/repair_panel.gd", "res://scripts/ui/rule_out_grid_view.gd", "res://scripts/ui/activity_panel.gd",
		"res://scripts/ui/evidence_panel.gd", "res://scripts/ui/journal_view.gd", "res://scripts/ui/limiting_factor_panel.gd",
		"res://scripts/ui/focus_theme.gd", "res://scripts/modules/module_adapter.gd",
		"res://scripts/modules/circulatory/circulatory_adapter.gd", "res://scripts/modules/circulatory/circulatory_data.gd",
		"res://scripts/modules/circulatory/circulatory_map_view.gd", "res://scripts/modules/digestive/digestive_map_view.gd",
		"res://scripts/modules/respiratory/respiratory_adapter.gd", "res://scripts/modules/respiratory/respiratory_map_view.gd",
		"res://scripts/modules/circulatory/blood_cell.gd",
	]
	var seen: int = 0
	for f: String in files:
		var found: Array[Color] = _literals(f)
		seen += found.size()
		var bad: Array[String] = []
		for c: Color in found:
			var hit: String = _nearest_reserved(c, reserved)
			if hit != "" and not (MOLECULE_DRAWERS.get(f.get_file(), []) as Array).has(hit):
				bad.append("%s is within %.0f of %s" % [c.to_html(false), SAME_COLOUR_DELTA_E, hit])
		_check(bad.is_empty(), "reserved: %s uses no molecule colour it does not draw (%s)" % [f.get_file(), "; ".join(bad)])
	_check(seen > 40, "reserved: the scan was not vacuous (%d colour literals read)" % seen)
	# the files that do draw molecules, and every colour they draw one in
	_notes.append("molecule drawers: digestive_adapter draws glucose and amino acid dots in the reserved colours; gas_cloud draws the two gases; food_token draws its own nutrient palette (see the report)")
	var food: Dictionary = _consts("res://scripts/modules/digestive/food_token.gd")
	for c: Color in food["NUTRIENT_COLORS"] as Array[Color]:
		_notes.append("food token nutrient colour %s: nearest reserved colour %s, delta E %.1f" % [c.to_html(false), _nearest_any(c), _nearest_de(c)])


## The molecule a colour is within SAME_COLOUR_DELTA_E of, or "".
func _nearest_reserved(c: Color, reserved: Dictionary) -> String:
	for id: String in reserved:
		if ColourCheck.delta_e(c, reserved[id] as Color) < SAME_COLOUR_DELTA_E:
			return id
	return ""


func _nearest_de(c: Color) -> float:
	var best: float = 1000.0
	for id: String in MOLECULE_COLOURS:
		best = minf(best, ColourCheck.delta_e(c, MOLECULE_COLOURS[id] as Color))
	return best


func _nearest_any(c: Color) -> String:
	var best: float = 1000.0
	var best_id: String = ""
	for id: String in MOLECULE_COLOURS:
		var d: float = ColourCheck.delta_e(c, MOLECULE_COLOURS[id] as Color)
		if d < best:
			best = d
			best_id = id
	return best_id


# === helpers ===

func _consts(path: String) -> Dictionary:
	return (load(path) as GDScript).get_script_constant_map()


func _inner_consts(path: String, inner: String) -> Dictionary:
	var outer: Dictionary = _consts(path)
	return (outer[inner] as GDScript).get_script_constant_map()


## Every Color("#rrggbb") and Color(r, g, b) literal in a script, as colours.
func _literals(path: String) -> Array[Color]:
	var out: Array[Color] = []
	var text: String = FileAccess.get_file_as_string(path)
	var hex: RegEx = RegEx.create_from_string("Color\\(\"(#[0-9A-Fa-f]{6})\"\\)")
	for m: RegExMatch in hex.search_all(text):
		out.append(Color(m.get_string(1)))
	var flt: RegEx = RegEx.create_from_string("Color\\(\\s*([0-9.]+)\\s*,\\s*([0-9.]+)\\s*,\\s*([0-9.]+)\\s*[,)]")
	for m: RegExMatch in flt.search_all(text):
		out.append(Color(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))))
	return out
