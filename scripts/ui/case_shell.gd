class_name CaseShell
extends VBoxContainer
## Header plus the case-file tabs (each shown only once its lesson feature is on). Escape, or Tab past the last control, leaves the game.

var _exit_button: Button
var _lesson_label: Label = null
var _tabs: TabContainer = null
var _body: BodyView = null
var _activity: ActivityTab = null
var _repair: RepairTab = null
var _limiting: LimitingTab = null
## Every tab and the lesson feature that opens it ("" = always). A tab that is not open yet is hidden, not shown empty.
## Order is the order in the tab bar. Filled in _ready with the real nodes.
var _tab_table: Array[Array] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var head: HBoxContainer = HBoxContainer.new()
	var title: Label = Label.new()
	title.text = "Elyse: Inside the Human Body"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var lesson_label: Label = Label.new()
	lesson_label.text = GameState.lesson.label()
	lesson_label.name = "LessonLabel"
	head.add_child(lesson_label)
	add_child(head)
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var board: EvidenceBoardView = EvidenceBoardView.new()
	board.name = "Evidence Board"
	tabs.add_child(board)
	var journal: JournalView = JournalView.new()
	journal.name = "Journal"
	tabs.add_child(journal)
	var lab: LabReportView = LabReportView.new()
	lab.name = "Lab Report"
	tabs.add_child(lab)
	var body: BodyView = BodyView.new()
	body.name = "Body"
	tabs.add_child(body)
	var activity: ActivityTab = ActivityTab.new()
	activity.name = "RestJog"   # a node name cannot hold a slash; the tab title below can
	tabs.add_child(activity)
	tabs.set_tab_title(activity.get_index(), "Rest / Jog")
	_activity = activity
	var repair: RepairTab = RepairTab.new()
	repair.name = "Repair"
	tabs.add_child(repair)
	_repair = repair
	var limiting: LimitingTab = LimitingTab.new()
	limiting.name = "Limiting"
	tabs.add_child(limiting)
	tabs.set_tab_title(limiting.get_index(), "Limiting factor")
	_limiting = limiting
	_tab_table = [[board, ""], [journal, "journal"], [lab, "lab_report"], [body, "tissue_gates"], [activity, "rest_jog"], [repair, "protein_repair"], [limiting, "limiting_factor"]]
	_tabs = tabs
	_update_tab_visibility()
	get_tree().root.size_changed.connect(_fit_tabs)
	# The tab-bar scroll arrows are the only way to reach hidden tabs on a phone: 54 base px wide (44 CSS px at the smallest scale).
	for pair: Array in [["decrement", "tab_arrow_left"], ["decrement_highlight", "tab_arrow_left_hi"], ["increment", "tab_arrow_right"], ["increment_highlight", "tab_arrow_right_hi"]]:
		var tex: Texture2D = ArtLib.ui(String(pair[1]))
		if tex != null:
			tabs.add_theme_icon_override(String(pair[0]), tex)
	# In a small frame a tab can be wider or taller than the view: the whole tab area then scrolls (the exit button stays put).
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroller: ScrollContainer = ScrollContainer.new()
	scroller.name = "TabScroller"
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.follow_focus = true
	scroller.add_child(tabs)
	add_child(scroller)
	_tabs = tabs
	_fit_tabs()
	_body = body
	GameState.view_requested.connect(_on_view_requested)
	_exit_button = Button.new()
	_exit_button.text = "Leave game (Esc)"
	_exit_button.pressed.connect(SkHost.leave_game)
	add_child(_exit_button)
	_lesson_label = lesson_label
	GameState.lesson_changed.connect(_on_lesson_changed)


## In a narrow view (a phone, a small iframe) the tabs and their scroll arrows are made 54 base px tall, so a finger can hit them.
func _fit_tabs() -> void:
	if _tabs == null:
		return
	var narrow: bool = get_viewport().get_visible_rect().size.x < 700.0
	for style_name: String in ["tab_selected", "tab_unselected", "tab_hovered", "tab_disabled", "tab_focus"]:
		if not narrow:
			_tabs.remove_theme_stylebox_override(style_name)
			continue
		var box: StyleBox = _tabs.get_theme_stylebox(style_name).duplicate() as StyleBox
		box.content_margin_top = 16.0
		box.content_margin_bottom = 16.0
		_tabs.add_theme_stylebox_override(style_name, box)


func _on_view_requested(target: String) -> void:
	if _tabs == null or _body == null:
		return
	# never switch to a tab that is not open in this lesson
	var wanted: Control = _activity if (target == "activity" or target == "activity_athlete") else _body
	if wanted == null or _tabs.is_tab_hidden(wanted.get_index()):
		return
	if target == "activity":
		_tabs.current_tab = _activity.get_index()
	elif target == "activity_athlete":
		_tabs.current_tab = _activity.get_index()
		if _activity.panel != null:
			_activity.panel.choose("athlete", "jog")
	else:
		_tabs.current_tab = _body.get_index()
		_body.jump(target)


## Shows each tab only when its lesson feature is on (see _tab_table); a tab that is not open yet is hidden, so Lesson 1.2 shows
## the Evidence board alone. If the tab being looked at just became hidden, go to the Evidence board (the first tab).
func _update_tab_visibility() -> void:
	if _tabs == null:
		return
	var was_on: int = _tabs.current_tab
	for entry: Array in _tab_table:
		var tab: Control = entry[0] as Control
		var feature: String = String(entry[1])
		_tabs.set_tab_hidden(tab.get_index(), feature != "" and not GameState.lesson.has_feature(feature))
	if _tabs.is_tab_hidden(was_on) or _tabs.is_tab_hidden(_tabs.current_tab):
		_tabs.current_tab = 0


func _on_lesson_changed() -> void:
	_update_tab_visibility()
	if _lesson_label != null:
		_lesson_label.text = GameState.lesson.label()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		SkHost.leave_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_next") and _exit_button != null:
		if get_viewport().gui_get_focus_owner() == _exit_button:
			SkHost.leave_game()
			get_viewport().set_input_as_handled()
