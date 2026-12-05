extends SceneTree
## Release guard: no script, scene or data file may point at assets/placeholder/ except ArtLib,
## and ArtLib must prefer final art. (The packed-export half is tests/web/release_check.py.)

const EXPECTED_CHECKS: int = 4
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _scan(dir: String, hits: Array[String]) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if not (f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".json") or f.ends_with(".tres")):
			continue
		var path: String = dir.path_join(f)
		if path.ends_with("art_lib.gd"):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("assets/placeholder"):
			hits.append(path)
	for d: String in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "assets" or d == "tests" or d == "addons" or d == "shots" or d == "build":
			continue
		_scan(dir.path_join(d), hits)


func _init() -> void:
	var hits: Array[String] = []
	_scan("res://", hits)
	_check(hits.is_empty(), "no file outside ArtLib references assets/placeholder: %s" % str(hits))
	_check(ArtLib.organ("respiratory/left_lung.png") != null, "organ loads through ArtLib")
	_check((ArtLib.organ("respiratory/left_lung.png") as Texture2D).resource_path.begins_with(ArtLib.FINAL_DIR), "final art wins over the placeholder in ArtLib")
	_check(ArtLib.organ("nope/missing.png") == null, "missing art returns null")
	print("release tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)
