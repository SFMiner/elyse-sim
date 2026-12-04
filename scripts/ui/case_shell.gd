class_name CaseShell
extends VBoxContainer
## Header plus the three case-file tabs. Escape, or Tab past the last control, leaves the game.

var _exit_button: Button
var _lesson_label: Label = null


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
	add_child(tabs)
	_exit_button = Button.new()
	_exit_button.text = "Leave game (Esc)"
	_exit_button.pressed.connect(SkHost.leave_game)
	add_child(_exit_button)
	_lesson_label = lesson_label
	GameState.lesson_changed.connect(_on_lesson_changed)


func _on_lesson_changed() -> void:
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
