extends SceneTree
## Windowed screenshots for checking by eye: the gate stage (arrows, side names) and the tab bar in three lessons.
## godot --path . --script res://tools/shoot_gates.gd  (not --headless). Pictures go to shots/gates/ (git-ignored).

const OUT: String = "res://shots/gates/"


func _wait(seconds: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) < seconds * 1000.0:
		await process_frame


func _save(name: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT + name + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", path)


func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs: Node = root.get_node("GameState")
	gs.progress = ProgressStore.new("")
	root.size = Vector2i(1180, 500)
	var main: Node = load("res://Main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.3)
	for lid: String in ["1_2", "2_2", "sandbox"]:
		gs.set_lesson(lid)
		await _wait(0.3)
		_save("tabs_" + lid)
	main.queue_free()
	await process_frame
	for w: int in [1180, 440]:
		root.size = Vector2i(w, 330)
		# the real game gets this from FrameFit; here there is no Main, so apply it by hand
		root.content_scale_size = Vector2i(FrameFit.view_size(Vector2(w, 330), 1.0))
		var gv: TissueGateView = TissueGateView.new()
		gv.size = Vector2(root.content_scale_size)
		root.add_child(gv)
		await _wait(0.3)
		for shot: Array in [["alveolus", "oxygen"], ["alveolus", "carbon_dioxide"], ["membrane", "water"], ["membrane", "oxygen"], ["villus", "glucose"], ["villus", "starch"]]:
			gv.set_gate(shot[0])
			gv.try_molecule(shot[1])
			await _wait(1.4)
			_save("gate_%s_%s_%d" % [shot[0], shot[1], w])
		gv.queue_free()
		await process_frame
	quit()
