class_name LabReportView
extends VBoxContainer
## Locked until Lesson 2.7. The rule-out grid itself arrives in a later phase.


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var l: Label = Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if GameState.lesson.has_feature("lab_report"):
		l.text = "The Lab Report is open. The rule-out grid is coming in a later build."
	else:
		l.text = "The Lab Report is not ready yet."
	add_child(l)
