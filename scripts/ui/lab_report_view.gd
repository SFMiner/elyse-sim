class_name LabReportView
extends VBoxContainer
## Locked until Lesson 2.7 and the teacher's release. The rule-out grid itself arrives in a later phase.


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	visibility_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gate: Dictionary = GameState.gate()
	if not GameState.lesson.has_feature("lab_report"):
		l.text = "The Lab Report is not ready yet."
	elif bool(gate["open"]):
		l.text = "The Lab Report is open. The rule-out grid is coming in a later build."
	else:
		l.text = CaseGate.LOCKED_TEXT
		var steps: Array = gate["missing"]
		if not steps.is_empty():
			l.text += "\nStill to do:"
			for s: Variant in steps:
				l.text += "\n- " + String(s)
	add_child(l)
