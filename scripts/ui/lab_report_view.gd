class_name LabReportView
extends VBoxContainer
## Locked until Lesson 2.7 and the teacher's release. Open: Elyse's numbers in the rule-out grid, where the player
## rules conditions out by comparing rows and then commits. Locked text is the same for a wrong code and no code.

var grid_view: RuleOutGridView = null


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	GameState.diagnosis_changed.connect(rebuild)
	visibility_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	grid_view = null
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gate: Dictionary = GameState.gate()
	if not GameState.lesson.has_feature("lab_report"):
		l.text = "The Lab Report is not yet available in this lesson."
		add_child(l)
	elif bool(gate["open"]):
		l.text = "The Lab Report is open. Compare each condition's row with Elyse's row, rule conditions out, then choose the one the evidence supports."
		add_child(l)
		var report: Dictionary = GameState.patient.lab_report(GameState.lesson, gate)
		grid_view = RuleOutGridView.new(RuleOutGrid.new(report))
		print("elyse: lab report open rows=%d" % grid_view.grid.rows().size())
		grid_view.commit_pressed.connect(_on_commit)
		add_child(grid_view)
		if GameState.patient.diagnosis_committed:
			grid_view.show_result(_committed_text())
	else:
		l.text = CaseGate.LOCKED_TEXT
		var steps: Array = gate["missing"]
		if not steps.is_empty():
			l.text += "\nStill to do:"
			for s: Variant in steps:
				l.text += "\n- " + String(s)
		add_child(l)


func _committed_text() -> String:
	return "Diagnosis recorded. Elyse's own membrane view is now open in the Body tab."


func _on_commit(condition_id: String) -> void:
	if GameState.commit_diagnosis(condition_id):
		return   # the views refresh from the signal, and this tab rebuilds with the recorded message
	if grid_view != null:
		grid_view.show_result(grid_view.grid.wrong_text(condition_id))
