extends SceneTree
## Saves windowed pictures of what the colour checks changed, to look at: the circulatory highlight ring with its white
## edge, and the two gases (a carbon dioxide dot has a dark centre, an oxygen dot is plain). Run with a window:
## godot --path . --script res://tools/shoot_colour.gd. The pictures go to shots/colour/ (git-ignored).

const OUT: String = "res://shots/colour/"


func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(760, 760)
	var circ: CirculatoryMapView = CirculatoryMapView.new()
	root.add_child(circ)
	for i: int in 3:
		await process_frame
	circ.set_highlight(2)
	for i: int in 20:
		await process_frame
	_save("circulatory_highlight")
	circ.queue_free()
	await process_frame
	var sys: RespiratorySystem = RespiratorySystem.new()
	var view: RespiratoryMapView = RespiratoryMapView.new()
	root.add_child(view)
	view.setup(sys, false)
	var gas: GasCloud = GasCloud.new()
	gas.setup(sys)
	gas.seed_rng(7)
	view.add_child(gas)
	for tag: String in ["oxygen", "carbon_dioxide"]:
		gas.clear()
		if tag == "oxygen":
			gas.start_inhale(2.0)
		else:
			gas.start_exhale(2.0)
		for i: int in 14:
			gas.advance(0.08, 0.5)
		await process_frame
		await process_frame
		_save("gas_" + tag)
	quit()


func _save(tag: String) -> void:
	var path: String = ProjectSettings.globalize_path(OUT + tag + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
