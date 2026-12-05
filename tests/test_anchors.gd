extends SceneTree
## Where the highlight ring goes. Choosing an organ (by focus or by pressing its button) must ring THAT organ, at the end of
## its pointer line in the artwork: not the food's stop (which put teeth and tongue on the mouth and gave the appendix and
## rectum no ring at all), and not the label box beside the art.
## For the digestive and respiratory maps: every organ has at least one anchor, each lies on the artwork, no two organs share
## a spot, and every organ's button gives a ring (focus and press), and a different organ moves the ring.
## The anchors are measured on the placeholder art: re-measure them when the final art replaces it.

const EXPECTED_CHECKS: int = 16
const SEPARATE: float = 12.0   # two organs' anchors closer than this (map units) are the same spot

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _init() -> void:
	await process_frame
	root.size = Vector2i(1180, 500)
	await _map("digestive", DigestiveAdapter.new(), "_view", DigestiveSystem.new(), Rect2(Vector2(16.279, 0.0), Vector2(647.4, 720.0)))
	await _map("respiratory", RespiratoryAdapter.new(), "_below", RespiratorySystem.new(), Rect2(0.0, 85.5, 680.0, 599.0))
	print("anchor tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


## Anything visible sitting at the map's origin while nothing has started: a token waiting at (0, 0). On the digestive map the food token must
## exist (so the check is not vacuous) and be hidden.
func _idle_origin(adapter: Control, expect_token: bool) -> String:
	var found: Array[String] = []
	var tokens: int = 0
	for n: Node in adapter.find_children("*", "Node2D", true, false):
		var c: Node2D = n as Node2D
		if n is FoodToken:
			tokens += 1
		if c.is_visible_in_tree() and c.position.length() < 1.0 and (n is FoodToken or n is Sprite2D):
			found.append(String(n.name))
	if expect_token and tokens == 0:
		found.append("no FoodToken found")
	return ", ".join(found)


func _map(tag: String, adapter: Control, view_name: String, sys: RefCounted, art: Rect2) -> void:
	root.add_child(adapter)
	await process_frame
	_check(_idle_origin(adapter, tag == "digestive").is_empty(), "%s map idle: nothing is drawn at the map's top-left corner before a journey starts (%s)" % [tag, _idle_origin(adapter, tag == "digestive")])
	adapter.size = Vector2(640, 440)
	await process_frame
	var anchors: Dictionary = sys.get("organ_anchors")
	var order: Array = sys.get("organ_order")
	var organs: Dictionary = sys.get("organs")
	var missing: Array[String] = []
	var outside: Array[String] = []
	var all: Array[Array] = []
	for oid: String in order:
		var pts: Array = anchors.get(oid, [])
		if pts.is_empty():
			missing.append(oid)
		for p: Vector2 in pts:
			if not art.has_point(p):
				outside.append(oid)
			all.append([oid, p])
	_check(missing.is_empty(), "%s: every organ has an anchor %s" % [tag, str(missing)])
	_check(outside.is_empty(), "%s: every anchor lies on the artwork %s" % [tag, str(outside)])
	var shared: Array[String] = []
	for i: int in all.size():
		for j: int in range(i + 1, all.size()):
			if all[i][0] != all[j][0] and (all[i][1] as Vector2).distance_to(all[j][1]) < SEPARATE:
				shared.append("%s/%s" % [all[i][0], all[j][0]])
	_check(shared.is_empty(), "%s: no two organs share an anchor %s" % [tag, str(shared)])
	# no anchor inside its own label box (the box sits beside the art), so a ring never lands on a label
	var in_box: Array[String] = []
	for oid: String in order:
		for p: Vector2 in anchors.get(oid, []):
			if (organs[oid]["box"] as Rect2).has_point(p):
				in_box.append(oid)
	_check(in_box.is_empty(), "%s: no anchor sits inside a label box %s" % [tag, str(in_box)])
	# every organ's button gives a ring, by focus and by press, at its own anchor
	var view: Node = adapter.get(view_name)
	var buttons: Dictionary = adapter.get("_buttons")
	var no_ring: Array[String] = []
	var wrong: Array[String] = []
	var last: Array = []
	var moved: bool = true
	var list: Array = adapter.get("_list_buttons")
	for k: int in order.size():
		var oid: String = order[k]
		var b: Button = buttons[oid] as Button
		var lb: Button = list[k] as Button   # the keyboard list: a focused list button rings its organ
		for how: String in ["focus", "press"]:
			view.call("set_organ_highlight", [])
			if how == "focus":
				lb.focus_entered.emit()
			else:
				b.pressed.emit()
			var pts: Array = view.get("_points")
			if pts.is_empty():
				no_ring.append("%s/%s" % [oid, how])
			elif pts != anchors[oid]:
				wrong.append("%s/%s" % [oid, how])
		var now: Array = view.get("_points")
		if not last.is_empty() and now == last:
			moved = false
		last = now.duplicate()
	_check(no_ring.is_empty(), "%s: every organ button gives a ring, on focus and on press %s" % [tag, str(no_ring)])
	_check(wrong.is_empty(), "%s: the ring is at the chosen organ's own anchor %s" % [tag, str(wrong)])
	_check(moved, "%s: choosing a different organ moves the ring" % tag)
	adapter.queue_free()
	await process_frame
