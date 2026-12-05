class_name TissueRules
extends RefCounted
## What fits through a tissue gate, and why. Pure logic: the views only show the answer.
## Size order (docs/STYLE.md): water < oxygen < carbon dioxide < glucose < amino acid < protein < starch.
## A molecule fits when it is small enough for the opening; the way it moves then depends on where there is more of it.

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


## Two separate questions. Does it fit? Only size decides (opening_limit). Which way does it go? Where there is more of it:
## a gas or water spreads (diffusion) from the side with more to the side with less. Nutrients and glucose are just "taken in".
## variant: "" or "insulin_low" (only ever passed for an Elyse view that is allowed to show it).
## Returns {passes, reason: "ok"|"too_big"|"locked"|"no_move", text, to (side index it moves toward, -1 = none), from (side index, -1),
## cause ("diffusion" or ""), sides: [left name, right name]}. A molecule that fits is never refused because of direction.
func try_pass(gate_id: String, molecule_id: String, variant: String = "") -> Dictionary:
	var m: Dictionary = molecule(molecule_id)
	if m.is_empty() or not gates.has(gate_id):
		return {"passes": false, "reason": "too_big", "text": "", "to": -1, "from": -1, "cause": "", "sides": []}
	var g: Dictionary = gates[gate_id]
	var sides: Array = g["sides"] as Array
	var name: String = String(m["name"])
	if not fits_opening(molecule_id):
		var text: String = "%s is too big to fit through the %s opening." % [name, String(g["name"]).to_lower()]
		var parts: String = String(m["breaks_into"])
		if parts != "":
			text += " It has to be broken down into %s first, and those fit." % parts
		return {"passes": false, "reason": "too_big", "text": text, "to": -1, "from": -1, "cause": "", "sides": sides}
	var moves: Dictionary = g["moves"] as Dictionary
	if not moves.has(molecule_id):
		var other: String = "%s fits through the %s opening. It is not one of the molecules that moves across here, so nothing carries it through." % [name, String(g["name"]).to_lower()]
		return {"passes": true, "reason": "no_move", "text": other, "to": -1, "from": -1, "cause": "", "sides": sides}
	var mv: Dictionary = moves[molecule_id] as Dictionary
	var to: int = int(mv["to"])
	if variant == "insulin_low" and gate_id == "membrane" and molecule_id == "glucose":
		return {"passes": false, "reason": "locked", "text": LOCKED_GLUCOSE_TEXT, "to": to, "from": 1 - to, "cause": "", "sides": sides}
	return {"passes": true, "reason": "ok", "text": String(mv["text"]), "to": to, "from": 1 - to, "cause": String(mv["cause"]), "sides": sides}


## Every molecule that fits and moves across `gate_id` (has a direction there, no variant), smallest first.
func moving(gate_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ladder():
		if int(try_pass(gate_id, id)["to"]) >= 0 and bool(try_pass(gate_id, id)["passes"]):
			out.append(id)
	return out
