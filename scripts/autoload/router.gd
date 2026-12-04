extends Node
## Switches between top-level views (case file tabs now; zoom views later).

signal view_changed(view_id: String)

var current_view: String = "board"


func go(view_id: String) -> void:
	current_view = view_id
	view_changed.emit(view_id)
