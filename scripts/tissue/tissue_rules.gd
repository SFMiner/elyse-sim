class_name TissueRules
extends RefCounted
## What fits through a tissue gate, and why. Pure logic: the views only show the answer.
## Size order (docs/STYLE.md): water < oxygen < carbon dioxide < glucose < amino acid < protein < starch.
## A molecule passes when it is small enough for the opening AND moves the way that gate allows.

const LOCKED_GLUCOSE_TEXT: String = "Glucose cannot get in. The cell's glucose gate needs insulin to open, and there is too little."

var opening_limit: int = 24
var molecules: Array[Dictionary] = []
var gates: Dictionary = {}
var cells: Array[Dictionary] = []
var demand_words: Array[String] = []
var made_inside_text: String = ""


static func load_from(path: String = "res://data/tissue.json") -> TissueRules:
	var r: TissueRules = TissueRules.new()
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("TissueRules: cannot open %s" % path)
		return r
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		return r
	var d: Dictionary = data
	r.opening_limit = int(d["opening_limit"])
	for m: Variant in d["molecules"]:
		r.molecules.append((m as Dictionary).duplicate(true))
	r.gates = (d["gates"] as Dictionary).duplicate(true)
	for c: Variant in d["cells"]:
		r.cells.append((c as Dictionary).duplicate(true))
	for w: Variant in d["demand_words"]:
		r.demand_words.append(String(w))
	r.made_inside_text = String(d["made_inside_text"])
	return r


func molecule(id: String) -> Dictionary:
	for m: Dictionary in molecules:
		if String(m["id"]) == id:
			return m
	return {}


## Molecule ids from smallest to largest.
func ladder() -> Array[String]:
	var sorted: Array[Dictionary] = molecules.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["size"]) < int(b["size"]))
	var out: Array[String] = []
	for m: Dictionary in sorted:
		out.append(String(m["id"]))
	return out


func fits_opening(molecule_id: String) -> bool:
	var m: Dictionary = molecule(molecule_id)
	return not m.is_empty() and int(m["size"]) <= opening_limit


## direction: "in" or "out". variant: "" or "insulin_low" (only ever passed for an Elyse view that is allowed to show it).
## Returns {passes: bool, reason: "ok"|"too_big"|"wrong_way"|"locked", text: String}.
func try_pass(gate_id: String, molecule_id: String, direction: String, variant: String = "") -> Dictionary:
	var m: Dictionary = molecule(molecule_id)
	if m.is_empty() or not gates.has(gate_id):
		return {"passes": false, "reason": "wrong_way", "text": ""}
	var g: Dictionary = gates[gate_id]
	var name: String = String(m["name"])
	if not fits_opening(molecule_id):
		var text: String = "%s is too big to fit through the %s opening." % [name, String(g["name"]).to_lower()]
		var parts: String = String(m["breaks_into"])
		if parts != "":
			text += " It has to be broken down into %s first, and those fit." % parts
		return {"passes": false, "reason": "too_big", "text": text}
	var allowed: Array = g[direction] as Array
	if not allowed.has(molecule_id):
		var text2: String
		if bool(m["made_inside"]) and direction == "in":
			text2 = "%s is made inside cells, so it does not come in from outside here. It leaves instead." % name
		else:
			text2 = "%s does not move %s at the %s." % [name, direction, String(g["name"]).to_lower()]
		return {"passes": false, "reason": "wrong_way", "text": text2}
	if variant == "insulin_low" and gate_id == "membrane" and molecule_id == "glucose" and direction == "in":
		return {"passes": false, "reason": "locked", "text": LOCKED_GLUCOSE_TEXT}
	var where: String = ("into " + String(g["into"])) if direction == "in" else "out"
	return {"passes": true, "reason": "ok", "text": "%s is small enough and moves %s here." % [name, where]}


## Every molecule that passes `gate_id` in `direction` (no variant).
func passing(gate_id: String, direction: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ladder():
		if bool(try_pass(gate_id, id, direction)["passes"]):
			out.append(id)
	return out
