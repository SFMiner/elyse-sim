class_name ModuleAdapter
extends Control
## Base for the three anatomy modules (GDD section 10). An adapter draws a snapshot of the model.
## It owns drawing and nothing else: no time, no quantities, no random numbers beyond a generator
## seeded from the snapshot, so the same snapshot always gives the same frame.

## Asks the Router to open a closer view ("villus", "alveolus", "tissue_cell").
signal zoom_requested(target: String)

var _snap: Dictionary = {}
var _alpha: float = 0.0
var _options: Dictionary = {}
var _anchors: Dictionary = {}
var _paths: Dictionary = {}
var _caption: Label = null
var _status: Label = null
var _hypo: Label = null
var _list: GridContainer = null
var _list_buttons: Array[Button] = []
var _map_buttons: Array[Button] = []
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _bottleneck: Dictionary = {}

const MAP_MARGIN: float = 4.0
const LIST_COLUMNS: int = 4
const LIST_BUTTON_MIN_HEIGHT: float = 44.0   # docs/STYLE.md: hit areas of at least 44 px
const LIST_FONT: int = 14
const LABEL_FONT: int = 13
const MIN_LABEL_FONT: int = 8   # map labels are a mouse convenience; the 14 px list is what people read and tab through


## Reads the snapshot (never writes it). `alpha` in [0,1) is the share of the next tick, for smooth drawing.
func bind_snapshot(snap: Dictionary, alpha: float = 0.0) -> void:
	_snap = snap.duplicate(true)
	_alpha = clampf(alpha, 0.0, 0.999)
	_on_snapshot()
	queue_redraw()


## Keys any adapter understands: labels (bool), hypothetical (bool), reduced_motion (bool).
func set_view_options(opts: Dictionary) -> void:
	_options = opts.duplicate(true)
	_on_options()
	queue_redraw()


## Marks the first below-healthy segment of a pathway (see BottleneckMap). Only a view flagged hypothetical may show it:
## an Elyse-bound view ignores the call and clears any mark, so the marking can never reach her views.
func set_bottleneck(info: Dictionary) -> void:
	for key: Variant in _region_buttons():
		_mark_button(_region_buttons()[key] as Button, false)
	_bottleneck = {}
	if bool(_options.get("hypothetical", false)) and not info.is_empty() and String(info.get("view", "")) == _view_id():
		_bottleneck = info.duplicate(true)
		for key: Variant in _bottleneck["regions"]:
			if _region_buttons().has(String(key)):
				_mark_button(_region_buttons()[String(key)] as Button, true)
		if _caption != null:
			_caption.text = String(_bottleneck["text"])


func bottleneck() -> Dictionary:
	return _bottleneck.duplicate(true)


## Which map region buttons exist, by key. Subclasses override.
func _region_buttons() -> Dictionary:
	return {}


## The BottleneckMap view id this adapter draws. Subclasses override.
func _view_id() -> String:
	return ""


func _mark_button(b: Button, on: bool) -> void:
	var sb: StyleBoxFlat = b.get_theme_stylebox("normal") as StyleBoxFlat
	if sb == null:
		return
	if not sb.has_meta("orig_border"):
		sb.set_meta("orig_border", sb.border_color)
	sb.border_color = Color("#C2410C") if on else (sb.get_meta("orig_border") as Color)
	sb.set_border_width_all(4 if on else 2)


## draw_data() plus what every module reports.
func _common_draw_data(d: Dictionary) -> Dictionary:
	d["bottleneck"] = _bottleneck.duplicate(true)
	return d


func anchor(anchor_name: String) -> Vector2:
	return _anchors.get(anchor_name, Vector2.ZERO)


func path(path_name: String) -> PackedVector2Array:
	return _paths.get(path_name, PackedVector2Array())


## Keyboard order for the module's clickable regions.
func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for b: Button in _list_buttons:
		out.append(b)
	return out


## The labels drawn on the map itself (mouse and touch). They are not in the keyboard order; the list is.
func map_labels() -> Array[Control]:
	var out: Array[Control] = []
	for b: Button in _map_buttons:
		out.append(b)
	return out


## What this adapter would draw for the bound snapshot, as plain data. Tests compare it.
func draw_data() -> Dictionary:
	return {}


func _on_snapshot() -> void:
	pass


func _on_options() -> void:
	pass


## Position in the model run, 0..1, including the in-between share of the next tick.
func run_fraction() -> float:
	var total: int = maxi(int(_snap.get("ticks_total", 1)), 1)
	return clampf((float(int(_snap.get("tick", 0))) + _alpha) / float(total), 0.0, 1.0)


## Fits a map of `map_size` (map-local units) into this control, left-aligned, and returns the x where
## the side panel can start. Sets _scale and _origin; children are placed with _place().
func _fit_map(map_size: Vector2) -> float:
	_scale = maxf(minf((size.x * 0.5 - 2.0 * MAP_MARGIN) / map_size.x, (size.y - 2.0 * MAP_MARGIN) / map_size.y), 0.1)
	_origin = Vector2(MAP_MARGIN, MAP_MARGIN)
	return _origin.x + map_size.x * _scale + 2.0 * MAP_MARGIN


func _place(c: Control, rect: Rect2) -> void:
	c.position = _origin + rect.position * _scale
	c.size = rect.size * _scale


func _make_label(text: String) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", LABEL_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## A region button: the name sits in a child Label, not in the button's own text, because a Button grows to fit
## its text and then spills out of the box it covers. The Label's font shrinks (never below MIN_LABEL_FONT) until
## the wrapped name fits the box. The full name is also the tooltip.
func _make_button(full: String, bg: Color, border: Color) -> Button:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = full
	b.clip_contents = true
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = bg if state != "hover" else bg.lightened(0.25)
		sb.border_color = border
		sb.set_border_width_all(2)
		sb.set_content_margin_all(1.0)
		b.add_theme_stylebox_override(state, sb)
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color("#000000")
	ring.set_border_width_all(4)
	ring.set_content_margin_all(1.0)
	b.add_theme_stylebox_override("focus", ring)
	var l: Label = Label.new()
	l.name = "Name"
	l.text = full
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color("#1B1B1B"))
	l.add_theme_constant_override("line_spacing", 0)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 3.0
	l.offset_right = -3.0
	l.offset_top = 2.0
	l.offset_bottom = -2.0
	b.add_child(l)
	return b


## Sets the largest label font (13 down to MIN_LABEL_FONT) at which `full` wraps inside `b`'s current size.
func _fit_name(b: Button, full: String) -> void:
	var l: Label = b.get_node("Name") as Label
	var font: Font = b.get_theme_default_font()
	var w: float = b.size.x - 6.0     # the Label's width: 3 px of margin each side
	var h: float = b.size.y - 4.0     # and 2 px each end
	var pick: int = MIN_LABEL_FONT
	for fs: int in range(LABEL_FONT, MIN_LABEL_FONT - 1, -1):
		var sz: Vector2 = font.get_multiline_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, w, fs)
		pick = fs
		if sz.y <= h and sz.x <= w:
			break
	l.add_theme_font_size_override("font_size", pick)


## One clickable region: a label on the map (for the mouse) and a button in the side list (keyboard, and a
## 44 px hit area). Both run `on_press`; focusing the list button runs `on_focus`.
func _add_region(full: String, bg: Color, border: Color, on_press: Callable, on_focus: Callable) -> Button:
	var b: Button = _make_button(full, bg, border)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	add_child(b)
	_map_buttons.append(b)
	if _list == null:
		_list = GridContainer.new()
		_list.columns = LIST_COLUMNS
		_list.add_theme_constant_override("h_separation", 4)
		_list.add_theme_constant_override("v_separation", 4)
		add_child(_list)
	var lb: Button = Button.new()
	lb.text = full
	lb.tooltip_text = full
	lb.custom_minimum_size = Vector2(0, LIST_BUTTON_MIN_HEIGHT)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb.clip_text = true
	lb.add_theme_font_size_override("font_size", LIST_FONT)
	lb.pressed.connect(on_press)
	lb.focus_entered.connect(on_focus)
	_list.add_child(lb)
	_list_buttons.append(lb)
	return b


## Places the hypothetical label, the list, the caption and the status in the side panel; returns the y below them.
func _layout_side(side_x: float) -> float:
	var side_w: float = maxf(size.x - side_x - MAP_MARGIN, 40.0)
	var rows: int = int(ceil(float(_list_buttons.size()) / float(LIST_COLUMNS)))
	_hypo.position = Vector2(side_x, 2.0)
	_hypo.size = Vector2(side_w, 22.0)
	_list.position = Vector2(side_x, 26.0)
	_list.size = Vector2(side_w, float(rows) * LIST_BUTTON_MIN_HEIGHT + float(rows - 1) * 4.0)
	var y: float = 26.0 + _list.size.y + 4.0
	_caption.position = Vector2(side_x, y)
	_caption.size = Vector2(side_w, 50.0)
	_status.position = Vector2(side_x, y + 54.0)
	_status.size = Vector2(side_w, 70.0)
	return y + 124.0
