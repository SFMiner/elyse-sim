extends Control
## Boot scene: builds the patient shell in code.


func _ready() -> void:
	add_child(FrameFit.new())
	var shell: CaseShell = CaseShell.new()
	add_child(shell)
	print("elyse: boot ok lesson=%s case=%s" % [GameState.lesson.current_id, "open" if bool(GameState.gate()["open"]) else "locked"])
