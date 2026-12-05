class_name LimitingTab
extends VBoxContainer
## The "Limiting factor" tab (Lesson 3.5 on): hosts the LimitingFactorPanel. CaseShell hides it before `limiting_factor` unlocks.

var panel: LimitingFactorPanel = null


func _ready() -> void:
	GameState.lesson_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	panel = null
	if not GameState.lesson.has_feature("limiting_factor"):
		var l: Label = Label.new()
		l.text = "The limiting-factor view is not yet available in this lesson."
		add_child(l)
		return
	panel = LimitingFactorPanel.new(LimitingModel.new(GameState.lesson.has_feature("athlete_profile")))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)
	print("elyse: chapter3 ok limiting=yes")
