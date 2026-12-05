extends SceneTree
## Saves a windowed screenshot of each anatomy map with the ring on a few peripheral organs, so the anchor positions can be
## checked by eye. Run it with a window (not --headless): godot --path . --script res://tools/shoot_anchors.gd
## The pictures go to shots/anchors/ (git-ignored).

const OUT: String = "res://shots/anchors/"
const SHOTS: Array = [
	["digestive", ["appendix", "gallbladder", "salivary", "teeth", "rectum", "pancreas"]],
	["respiratory", ["bronchioles", "right_lung", "nasal", "diaphragm", "larynx"]],
]


func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1180, 700)
	for entry: Array in SHOTS:
		var tag: String = entry[0]
		var adapter: Control = (DigestiveAdapter.new() if tag == "digestive" else RespiratoryAdapter.new()) as Control
		root.add_child(adapter)
		adapter.position = Vector2.ZERO
		adapter.size = Vector2(1180, 700)
		for i: int in 4:
			await process_frame
		var order: Array = adapter.get("_system").get("organ_order")
		var list: Array = adapter.get("_list_buttons")
		for oid: String in entry[1]:
			(list[order.find(oid)] as Button).pressed.emit()
			for i: int in 3:
				await process_frame
			var img: Image = root.get_texture().get_image()
			var path: String = ProjectSettings.globalize_path(OUT + "%s_%s.png" % [tag, oid])
			img.save_png(path)
			print("saved ", path)
		adapter.queue_free()
		await process_frame
	quit()
