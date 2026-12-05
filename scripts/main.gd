extends Control
## Boot scene: builds the patient shell in code.


func _ready() -> void:
	get_window().theme = FocusTheme.build()
	add_child(FrameFit.new())
	var shell: CaseShell = CaseShell.new()
	add_child(shell)
	print("elyse: boot ok lesson=%s case=%s" % [GameState.lesson.current_id, "open" if bool(GameState.gate()["open"]) else "locked"])
	# Editor runs only: a lesson picker. tools/ is not in an export, so this is a no-op there.
	if OS.has_feature("editor") and ResourceLoader.exists("res://tools/dev_picker.gd"):
		var picker: GDScript = load("res://tools/dev_picker.gd") as GDScript
		if bool(picker.call("wanted")):
			add_child(picker.new() as Node)
