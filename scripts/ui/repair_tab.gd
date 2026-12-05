class_name RepairTab
extends VBoxContainer
## The "Repair" tab (Lesson 3.3 on): hosts the RepairPanel. A tab of its own, like Rest / Jog, because the Body tab's
## picker has no room for another button. CaseShell hides it before `protein_repair` unlocks.

var panel: RepairPanel = null


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	GameState.diagnosis_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	panel = null
	if not GameState.lesson.has_feature("protein_repair"):
		var l: Label = Label.new()
		l.text = "Repair is not yet available in this lesson."
		add_child(l)
		return
	panel = RepairPanel.new(RepairModel.new(GameState.lesson.has_feature("athlete_profile")), _resolve_entry)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)
	print("elyse: chapter3 ok repair=yes")


func _resolve_entry(e: Dictionary) -> Dictionary:
	return ZoomNav.resolve(e, GameState.patient, GameState.lesson, GameState.gate())
