class_name ActivityTab
extends VBoxContainer
## The "Rest / Jog" tab (Lesson 3.1 on): hosts the ActivityPanel. It is its own tab because the Body tab's view
## picker has no room for another button at 1180 px (a second picker row would cost the views 30 px of height).
## Before 3.1 it only says it is not yet available in this lesson, like the Lab Report tab.

var panel: ActivityPanel = null


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	GameState.diagnosis_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	panel = null
	if not GameState.lesson.has_feature("rest_jog"):
		var l: Label = Label.new()
		l.text = "Rest / Jog is not yet available in this lesson."
		add_child(l)
		return
	panel = ActivityPanel.new(ActivityModel.new(GameState.lesson.has_feature("athlete_profile")), _resolve_entry)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)
	print("elyse: chapter3 ok activity=yes")


## Elyse-bound (neutral until committed) or a labelled what-if profile, by ZoomNav's rule.
func _resolve_entry(e: Dictionary) -> Dictionary:
	return ZoomNav.resolve(e, GameState.patient, GameState.lesson, GameState.gate())
