class_name JournalView
extends VBoxContainer
## 30 day-tiles per measure against the healthy band. Each tile also carries its number, so colour is never the only cue.


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	GameState.lesson_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	if not GameState.lesson.has_feature("journal"):
		var l: Label = Label.new()
		l.text = "Elyse's journals arrive in Lesson 1.3."
		add_child(l)
		return
	var bands: Dictionary = GameState.patient.healthy_bands()
	var j: Journal = GameState.journal
	var sleep: Array[float] = j.sleep_hours
	var starch: Array[float] = []
	var protein: Array[float] = []
	for v: int in j.starch:
		starch.append(float(v))
	for v: int in j.protein:
		protein.append(float(v))
	_add_strip("Sleep journal (hours a night)", sleep, bands["sleep_hours"])
	_add_strip("Food journal: starch servings a day", starch, bands["starch_servings"])
	_add_strip("Food journal: protein servings a day", protein, bands["protein_servings"])
	var n: Label = Label.new()
	n.text = "%d days of data in each journal. Average sleep: %.1f hours." % [j.days(), j.mean_sleep()]
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(n)


func _add_strip(title: String, values: Array[float], band: Dictionary) -> void:
	var t: Label = Label.new()
	t.text = "%s. %s" % [title, String(band["note"])]
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(t)
	var strip: HFlowContainer = HFlowContainer.new()
	strip.add_theme_constant_override("h_separation", 2)
	for v: float in values:
		var inside: bool = v >= float(band["low"]) and v <= float(band["high"])
		var tile: Label = Label.new()
		tile.text = ("%.1f" % v) if absf(v - roundf(v)) > 0.01 else "%d" % int(v)
		tile.custom_minimum_size = Vector2(30, 20)
		tile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.add_theme_font_size_override("font_size", 11)
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.82, 0.92, 0.82) if inside else Color(0.95, 0.8, 0.6)
		sb.set_border_width_all(1)
		sb.border_color = Color(0.2, 0.2, 0.2)
		tile.add_theme_stylebox_override("normal", sb)
		tile.add_theme_color_override("font_color", Color(0, 0, 0))
		strip.add_child(tile)
	add_child(strip)
