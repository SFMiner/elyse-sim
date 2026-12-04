class_name AtomLedger
extends RefCounted
## Cellular respiration as bookkeeping: 1 glucose + 6 oxygen -> 6 carbon dioxide + 6 water. The same atoms
## regroup, so the totals before and after are equal. Pure data, no nodes.

# === CONSTANTS ===
const FORMULAS: Dictionary = {
	"glucose": {"C": 6, "H": 12, "O": 6},
	"oxygen": {"C": 0, "H": 0, "O": 2},
	"carbon_dioxide": {"C": 1, "H": 0, "O": 2},
	"water": {"C": 0, "H": 2, "O": 1},
}
const REACTANTS: Dictionary = {"glucose": 1, "oxygen": 6}
const PRODUCTS: Dictionary = {"carbon_dioxide": 6, "water": 6}
const ELEMENTS: Array[String] = ["C", "H", "O"]


# === PUBLIC METHODS ===
## Atoms of each element in `molecules` ({molecule id: count}), times `reactions` whole reactions.
static func atoms(molecules: Dictionary, reactions: float = 1.0) -> Dictionary:
	var out: Dictionary = {"C": 0.0, "H": 0.0, "O": 0.0}
	for id: String in molecules:
		var f: Dictionary = FORMULAS[id]
		for e: String in ELEMENTS:
			out[e] += float(f[e]) * float(molecules[id]) * reactions
	return out


static func total_atoms(molecules: Dictionary, reactions: float = 1.0) -> float:
	var a: Dictionary = atoms(molecules, reactions)
	return float(a["C"]) + float(a["H"]) + float(a["O"])


## True when every element has the same count before and after.
static func balanced(reactions: float = 1.0) -> bool:
	var b: Dictionary = atoms(REACTANTS, reactions)
	var a: Dictionary = atoms(PRODUCTS, reactions)
	for e: String in ELEMENTS:
		if not is_equal_approx(float(b[e]), float(a[e])):
			return false
	return true
