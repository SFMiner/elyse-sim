class_name ActivityPanel
extends VBoxContainer
## Lesson 3.1 "Rest / Jog": two toggle buttons, a heart gauge and a breath gauge that follow what the cells take in,
## and the energy release in words. Whose body is shown is chosen with toggle buttons (Elyse, or a labelled what-if
## profile). Elyse's own view is neutral healthy until her diagnosis is committed, then her record at diagnosis.
## The `resolver` turns a ZoomNav entry into {profile, hypothetical}, so this panel never touches the case itself.

const ROW_HEIGHT: float = 44.0
const FONT: int = 15

var model: ActivityModel
var resolver: Callable

var _source_buttons: Dictionary = {}
var _source_group: ButtonGroup = ButtonGroup.new()
var _activity_buttons: Dictionary = {}
var _activity_group: ButtonGroup = ButtonGroup.new()
var _gauges: _Gauges = null
var _status: Label = null
var _who: Label = null
var _note: Label = null
var last: Dictionary = {}


func _init(p_model: ActivityModel = null, p_resolver: Callable = Callable()) -> void:
	model = p_model if p_model != null else ActivityModel.new()
	resolver = p_resolver


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	var who_row: HFlowContainer = HFlowContainer.new()
	var who_label: Label = Label.new()
	who_label.text = "Whose body:"
	who_row.add_child(who_label)
	for id: String in model.available_sources():
		var b: Button = _toggle(String(ActivityModel.SOURCE_NAMES[id]), "pick_" + id, _source_group, Vector2(88, ROW_HEIGHT))
		b.pressed.connect(_on_source.bind(id))
		who_row.add_child(b)
		_source_buttons[id] = b
	add_child(who_row)
	var act_row: HFlowContainer = HFlowContainer.new()
	var act_label: Label = Label.new()
	act_label.text = "Activity:"
	act_row.add_child(act_label)
	for id: String in ActivityModel.ACTIVITIES:
		var b: Button = _toggle(String(ActivityModel.ACTIVITY_NAMES[id]), "act_" + id, _activity_group, Vector2(110, ROW_HEIGHT))
		b.pressed.connect(_on_activity.bind(id))
		act_row.add_child(b)
		_activity_buttons[id] = b
	add_child(act_row)
	_gauges = _Gauges.new()
	_gauges.custom_minimum_size = Vector2(300, 74)
	_gauges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_gauges)
	_status = _label()
	add_child(_status)
	_who = _label()
	add_child(_who)
	_note = _label()
	_note.text = ActivityModel.NOTE
	add_child(_note)
	visibility_changed.connect(refresh)
	refresh()


## Sets whose body and which activity from outside (the Patient side's athlete assignment). Refused ids change nothing.
func choose(source_id: String, activity_id: String) -> bool:
	var ok: bool = model.select_source(source_id) and model.select_activity(activity_id)
	refresh()
	return ok


func pick_button(id: String) -> Button:
	return _source_buttons[id] as Button


func activity_button(id: String) -> Button:
	return _activity_buttons[id] as Button


func status_label() -> Label:
	return _status


func who_label() -> Label:
	return _who


func gauges() -> Control:
	return _gauges


func focus_targets() -> Array[Control]:
	var out: Array[Control] = []
	for id: String in _source_buttons:
		out.append(_source_buttons[id] as Control)
	for id: String in _activity_buttons:
		out.append(_activity_buttons[id] as Control)
	return out


func refresh() -> void:
	if _status == null:
		return
	var resolved: Dictionary = {"profile": "healthy", "hypothetical": false}
	if resolver.is_valid():
		resolved = resolver.call(model.entry())
	last = model.evaluate(resolved)
	_status.text = String(last["status"])
	_who.text = String(last["who"])
	_gauges.level = float(last["gauge"])
	_gauges.heart_word = String(last["heart_word"])
	_gauges.breath_word = String(last["breath_word"])
	_gauges.queue_redraw()
	for id: String in _source_buttons:
		var sb: Button = _source_buttons[id] as Button
		sb.button_pressed = (id == model.source)
		sb.text = String(ActivityModel.SOURCE_NAMES[id]) + (" (selected)" if id == model.source else "")
	for id: String in _activity_buttons:
		var ab: Button = _activity_buttons[id] as Button
		ab.button_pressed = (id == model.activity)
		ab.text = String(ActivityModel.ACTIVITY_NAMES[id]) + (" (selected)" if id == model.activity else "")


func _toggle(text: String, key: String, group: ButtonGroup, min_size: Vector2) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = min_size
	b.set_meta("key", key)
	return b


func _label() -> Label:
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", FONT)
	return l


func _on_source(id: String) -> void:
	model.select_source(id)
	refresh()


func _on_activity(id: String) -> void:
	model.select_activity(id)
	refresh()


## Two bars with quarter marks and a word each; the level is also readable from the word.
class _Gauges extends Control:
	var level: float = 0.0
	var heart_word: String = ""
	var breath_word: String = ""

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var ink: Color = Color("#EDEDED")
		var track: float = clampf(size.x - 300.0, 120.0, 360.0)
		var rows: Array = [["Heart", heart_word], ["Breath", breath_word]]
		for i: int in rows.size():
			var y: float = 6.0 + 34.0 * float(i)
			draw_string(font, Vector2(0, y + 16.0), String(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, 70, 15, ink)
			var r: Rect2 = Rect2(76.0, y, track, 22.0)
			draw_rect(r, ink, false, 2.0)
			draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4.0) * level, r.size.y - 4.0)), ink)
			for q: int in range(1, 4):
				var x: float = r.position.x + r.size.x * float(q) / 4.0
				draw_line(Vector2(x, r.position.y + r.size.y), Vector2(x, r.position.y + r.size.y + 4.0), ink, 1.5)
			draw_string(font, Vector2(r.end.x + 10.0, y + 16.0), String(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, 120, 15, ink)
