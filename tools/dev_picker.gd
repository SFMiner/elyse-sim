extends CanvasLayer
## Editor-only lesson picker. When the game is run from the Godot editor (F5), this panel comes up first and lets you choose
## the lesson and the class settings. It is never part of an export: tools/ is excluded from the pack, and main.gd only
## loads it when OS.has_feature("editor") is true. Press F1 in the game to bring it back. It has no field for the release
## code on purpose: use ELYSE_QUERY through a secure prompt for that (docs/RELEASE_CODE.md).

var _panel: PanelContainer
var _projection: CheckBox
var _extension: CheckBox
var _hint: Button


static func wanted() -> bool:
	if not OS.has_feature("editor") or SkHost.is_web():
		return false
	if DisplayServer.get_name() == "headless":
		return false
	# Leave a run alone that was already told what to play (ELYSE_LESSON or ELYSE_QUERY).
	return OS.get_environment("ELYSE_LESSON") == "" and OS.get_environment("ELYSE_QUERY") == ""


func _ready() -> void:
	layer = 100
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	_panel.add_child(box)
	var title: Label = Label.new()
	title.text = "Editor only: choose what to play (F1 brings this back)"
	box.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	box.add_child(grid)
	var ids: Array[String] = GameState.lesson.lesson_ids.duplicate()
	if not ids.has("sandbox"):
		ids.append("sandbox")
	for id: String in ids:
		var b: Button = Button.new()
		b.text = id.replace("_", ".")
		b.custom_minimum_size = Vector2(96, 36)
		b.pressed.connect(_play.bind(id))
		grid.add_child(b)
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	_projection = CheckBox.new()
	_projection.text = "Projection mode"
	_projection.button_pressed = GameState.lesson.projection
	row.add_child(_projection)
	_extension = CheckBox.new()
	_extension.text = "Extension"
	_extension.button_pressed = GameState.lesson.extension_on
	row.add_child(_extension)
	_hint = Button.new()
	_hint.text = "Hint tier: %s" % GameState.lesson.hint_tier
	_hint.pressed.connect(_cycle_hint)
	row.add_child(_hint)
	var keep: Button = Button.new()
	keep.text = "Keep the current lesson (%s)" % GameState.lesson.current_id
	keep.pressed.connect(_play.bind(GameState.lesson.current_id))
	box.add_child(keep)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F1:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _cycle_hint() -> void:
	var tiers: Array[String] = GameState.lesson.hint_tiers
	if tiers.is_empty():
		return
	var next: int = (tiers.find(GameState.lesson.hint_tier) + 1) % tiers.size()
	GameState.lesson.set_hint_tier(tiers[next])
	_hint.text = "Hint tier: %s" % GameState.lesson.hint_tier


func _play(id: String) -> void:
	GameState.lesson.projection = _projection.button_pressed
	GameState.lesson.extension_on = _extension.button_pressed
	GameState.set_lesson(id)
	GameState.lesson_changed.emit()   # the settings may have changed even when the lesson did not
	_panel.visible = false
