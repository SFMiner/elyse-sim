class_name EvidencePanel
extends VBoxContainer
## Lesson 2.4 "Compare": run the standard test for a picked profile and read the four lab measures against the
## healthy band. Only two run buttons exist: "Run standard test" and "Run another trial" (the profile is chosen
## with five toggle buttons (the lean web template has no OptionButton). Every number is a button (44 px) that asks to zoom to where that measure comes from.
## Condition profiles here are what-if tests, labelled hypothetical; Elyse's own results are never shown here.

## At Lesson 2.3 only the five profile toggles exist (overlay_only): choosing one asks to open that profile's view.
signal profile_chosen(profile_id: String)
signal run_finished(profile_id: String)
signal number_pressed(measure: String, profile_id: String, run_index: int)

const ROW_HEIGHT: float = 50.0
const NUMBER_WIDTH: float = 56.0
const TRACK_SIZE: Vector2 = Vector2(88.0, 14.0)
const TAG_FONT: int = 12
const NAME_FONT: int = 13

var model: CompareModel = CompareModel.new()
var overlay_only: bool = false

var _pick_buttons: Dictionary = {}
var _group: ButtonGroup = ButtonGroup.new()
var _run_button: Button = null
var _again_button: Button = null
var _status: Label = null
var _grid: GridContainer = null
var _number_buttons: Array[Button] = []
var _tag_labels: Array[Label] = []
var _header_labels: Array[Label] = []


func _init(p_model: CompareModel = null, p_overlay_only: bool = false) -> void:
	overlay_only = p_overlay_only
	if p_model != null:
		model = p_model


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	var bar: HBoxContainer = HBoxContainer.new()
	var pick_label: Label = Label.new()
	pick_label.text = "Profile:"
	bar.add_child(pick_label)
	for id: String in model.available_profiles():
		var pb: Button = Button.new()
		pb.text = model.profile_label(id)
		pb.toggle_mode = true
		pb.button_group = _group
		pb.custom_minimum_size = Vector2(96, 44)
		pb.set_meta("key", "pick_" + id)
		pb.pressed.connect(_on_picked.bind(id))
		bar.add_child(pb)
		_pick_buttons[id] = pb
	_show_pick()
	if overlay_only:
		add_child(bar)
		_status = Label.new()
		_status.add_theme_font_size_override("font_size", NAME_FONT)
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.text = "Choose a profile to see how it changes the body. These are what-if views, not Elyse."
		add_child(_status)
		return
	_run_button = Button.new()
	_run_button.text = "Run standard test"
	_run_button.custom_minimum_size = Vector2(170, 44)
	_run_button.pressed.connect(_on_run_standard)
	bar.add_child(_run_button)
	_again_button = Button.new()
	_again_button.text = "Run another trial"
	_again_button.custom_minimum_size = Vector2(170, 44)
	_again_button.pressed.connect(_on_run_another)
	bar.add_child(_again_button)
	add_child(bar)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", NAME_FONT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 2)
	add_child(_grid)
	_rebuild()


## Keyboard order: the five profile buttons, the two run buttons, then every number.
func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in model.available_profiles():
		out.append(_pick_buttons[id] as Control)
	if _run_button != null:
		out.append(_run_button)
		out.append(_again_button)
	for b: Button in _number_buttons:
		out.append(b)
	return out


func number_buttons() -> Array[Button]:
	return _number_buttons


func tag_labels() -> Array[Label]:
	return _tag_labels


func header_labels() -> Array[Label]:
	return _header_labels


func pick_button(id: String) -> Button:
	return _pick_buttons[id] as Button


func run_button() -> Button:
	return _run_button


func again_button() -> Button:
	return _again_button


func status_text() -> String:
	return _status.text


func press_run_standard() -> void:
	_on_run_standard()


func press_run_another() -> void:
	_on_run_another()


# === PRIVATE ===
func _on_picked(id: String) -> void:
	model.select(id)
	_show_pick()
	if overlay_only:
		profile_chosen.emit(id)


func _show_pick() -> void:
	for id: String in _pick_buttons:
		var pb: Button = _pick_buttons[id] as Button
		pb.button_pressed = (id == model.selected)
		# the word carries the state too (colour is never the only cue, and a screen reader reads the text)
		pb.text = model.profile_label(id) + (" (selected)" if id == model.selected else "")


func _on_run_standard() -> void:
	_finish(model.run_standard())


func _on_run_another() -> void:
	_finish(model.run_another())


func _finish(run: Dictionary) -> void:
	_rebuild()
	var snap: Dictionary = run["snap"]
	if bool(snap["done"]):
		run_finished.emit(String(run["profile"]))


func _rebuild() -> void:
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_number_buttons.clear()
	_tag_labels.clear()
	_header_labels.clear()
	var shown: Array[Dictionary] = model.shown()
	if shown.is_empty():
		_status.text = "Pick a profile and run the standard test. Each number is measured against the healthy range."
		_grid.columns = 1
		return
	_status.text = "Standard test: the same mixed meal at Walk. The green stripe is the healthy range. Press a number to see where it comes from."
	_grid.columns = shown.size() + 1
	_grid.add_child(_label("", 230.0, 46.0))
	for run: Dictionary in shown:
		var sub: String = "trial %d" % (int(run["index"]) + 1)
		if String(run["profile"]) != "healthy":
			sub = "hypothetical, " + sub
		var head: Label = _label("%s
%s" % [model.profile_label(String(run["profile"])), sub], 150.0, 46.0)
		_grid.add_child(head)
		_header_labels.append(head)
	for m: String in CompareModel.MEASURES:
		var b: RangeBand = CompareModel.band(m)
		var name_text: String = "%s\nHealthy: %d to %d" % [CompareModel.MEASURE_NAMES[m], roundi(b.low), roundi(b.high)]
		var name_label: Label = _label(name_text, 230.0, ROW_HEIGHT)
		_grid.add_child(name_label)
		_header_labels.append(name_label)
		for run: Dictionary in shown:
			_grid.add_child(_cell(m, run))


func _label(text: String, min_w: float, min_h: float) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", NAME_FONT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(min_w, min_h)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _cell(measure: String, run: Dictionary) -> Control:
	var value: float = float((run["measures"] as Dictionary)[measure])
	var cell: HBoxContainer = HBoxContainer.new()
	cell.custom_minimum_size = Vector2(150.0, ROW_HEIGHT)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 4)
	var b: Button = Button.new()
	b.text = str(roundi(value))
	b.custom_minimum_size = Vector2(NUMBER_WIDTH, 44.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("key", "num_%s_%s_%d" % [measure, String(run["profile"]), int(run["index"])])
	b.pressed.connect(func() -> void: number_pressed.emit(measure, String(run["profile"]), int(run["index"])))
	cell.add_child(b)
	_number_buttons.append(b)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	var track: _Track = _Track.new()
	track.custom_minimum_size = TRACK_SIZE
	track.value = value
	var band: RangeBand = CompareModel.band(measure)
	track.low = band.low
	track.high = band.high
	track.axis_max = maxf(maxf(band.high * 1.4, value * 1.05), 1.0)
	col.add_child(track)
	var tag: Label = Label.new()
	tag.text = CompareModel.tag(measure, value)
	tag.add_theme_font_size_override("font_size", TAG_FONT)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size = Vector2(80.0, 0.0)
	col.add_child(tag)
	_tag_labels.append(tag)
	cell.add_child(col)
	return cell


## A value bar over the healthy band. Meaning is also written in the tag, so colour is not the only cue.
class _Track extends Control:
	var value: float = 0.0
	var low: float = 0.0
	var high: float = 0.0
	var axis_max: float = 1.0

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#F1EFE8"))
		var x0: float = w * low / axis_max
		var x1: float = maxf(w * high / axis_max, x0 + 3.0)
		draw_rect(Rect2(x0, 0.0, x1 - x0, h), Color("#B9DDB4"))
		draw_rect(Rect2(x0, 0.0, x1 - x0, h), Color("#2B2B2B"), false, 1.0)
		draw_rect(Rect2(0.0, h * 0.3, minf(w * value / axis_max, w), h * 0.4), Color("#2B2B2B"))
