extends SceneTree
## Prints what the renderer is asked to draw each frame (draw calls, primitives) and how many nodes process every frame,
## for each visible tab of a few lessons. Measures only. Run with a window:
## godot --path . --script res://tools/count_draws.gd

const LESSONS: Array[String] = ["1_2", "2_2", "3_1", "3_2"]


func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var tabs: TabContainer = main.find_child("Body", true, false).get_parent() as TabContainer
	for id: String in LESSONS:
		gs.set_lesson(id)
		await process_frame
		for i: int in tabs.get_tab_count():
			if tabs.is_tab_hidden(i):
				continue
			tabs.current_tab = i
			await _frames(6)
			_report(id, tabs.get_tab_title(i), tabs, "")
			if id == "3_2" and tabs.get_tab_title(i) == "Body":
				var bv: Node = main.find_child("Body", true, false)
				var cells: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/tissue.json"))["cells"]
				bv.call("_on_inside", String(cells[0]["id"]))
				await _frames(6)
				_report(id, "Body", tabs, " after Look inside (atom view)")
	quit()


func _frames(n: int) -> void:
	for k: int in n:
		await process_frame


func _report(lesson: String, tab: String, tabs: TabContainer, note: String) -> void:
	var calls: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var proc: int = 0
	var items: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
			if c is CanvasItem and (c as CanvasItem).is_visible_in_tree():
				items += 1
			if c.is_processing() and c.get_parent() != root:
				proc += 1
				if lesson == "3_2" and tab == "Body" and note != "":
					print("  processing: ", c.get_path())
	print("lesson %s tab %-14s%s: draw calls %d, primitives %d, visible canvas items %d, nodes processing every frame %d" % [lesson, tab, note, calls, prims, items, proc])
