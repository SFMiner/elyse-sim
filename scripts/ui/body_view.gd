class_name BodyView
extends VBoxContainer
## The "Body" tab: the anatomy modules, the tissue gates and the three tissue cells, one at a time, with a
## breadcrumb and Back. Tissue views open at Lesson 2.1 (tissue_gates), anatomy modules at 2.2 (organ_tooltips).
## This tab is Elyse-bound: it draws ZoomNav.resolve(), which is the neutral healthy profile until her results
## are released and committed. A condition profile is drawn only through set_entry({mode: hypothetical}), and
## then the modules show a "Hypothetical" label.

const SEED: int = 11
## The picker bar (Back, the breadcrumb and every view button) must fit 1180 px, so its text is 14 px and the crumb has a fixed width.
const PICKER_FONT: int = 14
const CRUMB_WIDTH: float = 300.0
const MODULE_ORDER: Array[String] = ["digestive", "respiratory", "circulatory"]
## Where a lab number comes from, until the bottleneck view picks the exact segment.
const NUMBER_TARGETS: Dictionary = {"glucose_cells": "digestive", "aa_cells": "digestive", "o2_cells": "circulatory", "o2_breath": "respiratory"}
const TISSUE_BUTTONS: Array[Array] = [["villus", "Villus gate"], ["alveolus", "Alveolus gate"], ["membrane", "Membrane gate"], ["tissue_cell", "Tissue cells"]]

var nav: ZoomNav = ZoomNav.new()
var entry: Dictionary = {"mode": "elyse"}
var resolved: Dictionary = {}
var gate_view: TissueGateView = null
var cell_view: TissueCellView = null
var compare: CompareModel = CompareModel.new()
var compare_panel: EvidencePanel = null
var guess_panel: GuessPanel = null
var mito_view: MitochondrionView = null

var _adapters: Dictionary = {}
var _holder: Control = null
var _crumb: Label = null
var _back: Button = null
var _bar: HBoxContainer = null
var _compare_entry_active: bool = false
var _compare_snap: Dictionary = {}


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	GameState.diagnosis_changed.connect(rebuild)
	rebuild()


func set_entry(new_entry: Dictionary) -> void:
	entry = new_entry.duplicate(true)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_adapters.clear()
	gate_view = null
	cell_view = null
	compare_panel = null
	guess_panel = null
	mito_view = null
	_compare_entry_active = false
	nav.reset()
	var lesson: LessonProfile = GameState.lesson
	var modules: bool = lesson.has_feature("organ_tooltips")
	var tissue: bool = lesson.has_feature("tissue_gates")
	if not modules and not tissue:
		var l: Label = Label.new()
		l.text = "Body views are not yet available in this lesson."
		add_child(l)
		return
	compare.athlete_allowed = lesson.has_feature("athlete_profile")
	resolved = ZoomNav.resolve(entry, GameState.patient, lesson, GameState.gate())
	_bar = HBoxContainer.new()
	_back = Button.new()
	_back.text = "Back"
	_back.add_theme_font_size_override("font_size", PICKER_FONT)
	_back.pressed.connect(go_back)
	_bar.add_child(_back)
	_crumb = Label.new()
	_crumb.custom_minimum_size = Vector2(CRUMB_WIDTH, 0)
	_crumb.add_theme_font_size_override("font_size", PICKER_FONT)
	_crumb.clip_text = true   # a longer crumb must never widen the picker bar past the frame
	_bar.add_child(_crumb)
	add_child(_bar)
	var picks: HBoxContainer = _bar
	_holder = Control.new()
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.clip_contents = true
	_holder.mouse_filter = Control.MOUSE_FILTER_PASS   # a finger drag on the picture must reach the tab scroller (phone: the Body tab is wider than the view)
	add_child(_holder)
	var built: Array[String] = []
	if modules:
		for id: String in MODULE_ORDER:
			var ad: ModuleAdapter = _make(id)
			ad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ad.visible = false
			ad.mouse_filter = Control.MOUSE_FILTER_PASS
			ad.zoom_requested.connect(zoom)
			_holder.add_child(ad)
			_adapters[id] = ad
			built.append(id)
			picks.add_child(_pick_button(id.capitalize(), id))
	if tissue:
		gate_view = TissueGateView.new()
		gate_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gate_view.visible = false
		gate_view.elyse_variant = _membrane_variant()
		_holder.add_child(gate_view)
		cell_view = TissueCellView.new()
		cell_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cell_view.visible = false
		_holder.add_child(cell_view)
		for pair: Array in TISSUE_BUTTONS:
			picks.add_child(_pick_button(String(pair[1]), String(pair[0])))
	if lesson.has_feature("standard_test") or lesson.has_feature("condition_overlays"):
		compare_panel = EvidencePanel.new(compare, not lesson.has_feature("standard_test"))
		compare_panel.profile_chosen.connect(_on_profile_chosen)
		compare_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		compare_panel.visible = false
		compare_panel.run_finished.connect(GameState.record_compare_run)
		compare_panel.number_pressed.connect(_on_number)
		_holder.add_child(compare_panel)
		picks.add_child(_pick_button("Compare", "compare"))
	if lesson.has_feature("guess_profile"):
		guess_panel = GuessPanel.new(GuessModel.new(lesson.hint_tier, lesson))
		guess_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		guess_panel.visible = false
		_holder.add_child(guess_panel)
		picks.add_child(_pick_button("Guess", "guess"))
	if lesson.has_feature("cell_input_switches") and cell_view != null:
		cell_view.enable_switches()
	if lesson.has_feature("mitochondrion") and cell_view != null:
		cell_view.enable_inside()
		cell_view.inside_requested.connect(_on_inside)
		mito_view = MitochondrionView.new()
		mito_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mito_view.visible = false
		_holder.add_child(mito_view)
	_bind_all()
	_show_current()
	if cell_view != null and cell_view.switches_enabled:
		print("elyse: chapter3 ok switches=yes")
	if mito_view != null:
		print("elyse: chapter3 ok mitochondrion=yes")
	print("elyse: body ok modules=%s tissue=%s" % [",".join(PackedStringArray(built)) if not built.is_empty() else "none", "yes" if tissue else "no"])


func _pick_button(text: String, target: String) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", PICKER_FONT)
	b.pressed.connect(jump.bind(target))
	return b


func _make(id: String) -> ModuleAdapter:
	match id:
		"digestive":
			return DigestiveAdapter.new()
		"respiratory":
			return RespiratoryAdapter.new()
		"circulatory":
			return CirculatoryAdapter.new()
	return ModuleAdapter.new()


## The insulin variant of the membrane gate: in a what-if diabetes view, or in Elyse's view only once she has
## been released and the player has committed.
func _membrane_variant() -> bool:
	if String(resolved["profile"]) != "diabetes":
		return false
	if bool(resolved["hypothetical"]):
		return true   # a what-if diabetes test shows the locked gate too; it is labelled hypothetical
	return GameState.patient.can_show_membrane_view(GameState.lesson, GameState.gate())


## Draws the resolved profile on every module and the membrane variant.
func _bind_all() -> void:
	resolved = ZoomNav.resolve(entry, GameState.patient, GameState.lesson, GameState.gate())
	var snap: Dictionary = _compare_snap if _compare_entry_active and not _compare_snap.is_empty() else CompareModel.runner().run_standard_test(String(resolved["profile"]), SEED)
	for id: String in _adapters:
		var ad: ModuleAdapter = _adapters[id] as ModuleAdapter
		ad.set_view_options({"hypothetical": bool(resolved["hypothetical"])})
		ad.bind_snapshot(snap)
	if gate_view != null:
		gate_view.elyse_variant = _membrane_variant()
		gate_view.hypothetical = bool(resolved["hypothetical"])
		if gate_view.elyse_variant and not gate_view.hypothetical:
			print("elyse: membrane view for Elyse open")


## A lab number was pressed in Compare: open where it comes from, drawn with THAT test's profile and labelled
## hypothetical. A number that is below healthy opens the first low point of its pathway and marks it.
func _on_number(measure: String, profile_id: String, run_index: int) -> void:
	var run: Dictionary = {}
	for r: Dictionary in compare.runs:
		if String(r["profile"]) == profile_id and int(r["index"]) == run_index:
			run = r
	if run.is_empty():
		return
	_open_what_if(measure, profile_id, run["snap"])


## Lesson 2.3: a profile was chosen with no run behind it. Opens the module where that profile's first low point is,
## drawn from the profile's own standard run (the first seed), with the marking. Healthy is the plain healthy view.
func _on_profile_chosen(profile_id: String) -> void:
	if profile_id == "healthy" or not BottleneckMap.PRIMARY_MEASURE.has(profile_id):
		_clear_compare_entry()
		if nav.jump_to("compare", GameState.lesson):
			nav.zoom_to(MODULE_ORDER[0], GameState.lesson)
		_show_current()
		return
	var snap: Dictionary = CompareModel.runner().run_standard_test(profile_id, CompareModel.SEEDS[0])
	_open_what_if(String(BottleneckMap.PRIMARY_MEASURE[profile_id]), profile_id, snap)


func _open_what_if(measure: String, profile_id: String, snap: Dictionary) -> void:
	var runner: TrialRunner = CompareModel.runner()
	var info: Dictionary = BottleneckMap.for_measure(measure, runner.first_below_segments(snap), runner.mismatches(snap))
	_compare_snap = snap
	var target: String = String(info["view"]) if not info.is_empty() else String(NUMBER_TARGETS.get(measure, "digestive"))
	_compare_entry_active = true
	entry = {"mode": "hypothetical", "profile": profile_id}
	_bind_all()
	if nav.jump_to("compare", GameState.lesson):
		nav.zoom_to(target, GameState.lesson)
	_apply_bottleneck(info)
	_show_current()


## Marks the low point in the module (or gate) it belongs to and clears every other. Hypothetical views only.
func _apply_bottleneck(info: Dictionary) -> void:
	var hyp: bool = bool(resolved["hypothetical"])
	for id: String in _adapters:
		(_adapters[id] as ModuleAdapter).set_bottleneck(info)
	if gate_view != null:
		gate_view.set_bottleneck(info, hyp)


## Back in the body views, Elyse-bound drawing returns (the what-if entry from Compare ends).
func _clear_compare_entry() -> void:
	if _compare_entry_active:
		_compare_entry_active = false
		_compare_snap = {}
		entry = {"mode": "elyse"}
		_bind_all()
		_apply_bottleneck({})


## "Look inside" on a cell: zoom to the mitochondrion, titled with that cell.
func _on_inside(cell_id: String) -> void:
	if mito_view == null:
		return
	mito_view.set_cell(cell_view.cell_name(cell_id))
	mito_view.set_state(0)
	zoom("mitochondrion")


func zoom(target: String) -> void:
	if nav.zoom_to(target, GameState.lesson):
		_show_current()


func jump(target: String) -> void:
	_clear_compare_entry()
	if nav.jump_to(target, GameState.lesson):
		_show_current()


func go_back() -> void:
	if nav.back():
		if ["body", "compare"].has(nav.current()):
			_clear_compare_entry()
		_show_current()


func _show_current() -> void:
	var cur: String = nav.current()
	for k: String in _adapters:
		(_adapters[k] as ModuleAdapter).visible = (k == cur)
	if gate_view != null:
		gate_view.visible = ["villus", "alveolus", "membrane"].has(cur)
		if gate_view.visible:
			gate_view.set_gate(cur)
	if cell_view != null:
		cell_view.visible = (cur == "tissue_cell")
	if compare_panel != null:
		compare_panel.visible = (cur == "compare")
	if guess_panel != null:
		guess_panel.visible = (cur == "guess")
	if mito_view != null:
		mito_view.visible = (cur == "mitochondrion")
	_crumb.text = nav.breadcrumb()
	_back.disabled = not nav.can_go_back()
	# "body" itself shows the first available view so the tab is never empty
	if cur == "body":
		if not _adapters.is_empty():
			(_adapters[MODULE_ORDER[0]] as ModuleAdapter).visible = true
		elif gate_view != null:
			gate_view.visible = true
			gate_view.set_gate("villus")


func adapter(id: String) -> ModuleAdapter:
	return _adapters.get(id) as ModuleAdapter
