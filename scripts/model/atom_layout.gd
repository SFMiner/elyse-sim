class_name AtomLayout
extends RefCounted
## Where each of the 36 atoms of one cellular respiration sits before and after, so the atom view can show the SAME
## atoms regrouping. Pure data, no nodes. The box is 2.4 wide and 1.0 tall (the view scales it, keeping circles round).
## Before: 1 glucose (C6 H12 O6) on the left, 6 oxygen (O2) on the right. After: 6 carbon dioxide (CO2) on the left,
## 6 water (H2O) on the right. Lineage, matching where the oxygen we breathe in ends up (in water): carbon i goes to
## carbon dioxide i; one atom of oxygen molecule i goes to water i; the other atom of oxygen molecule i and glucose's
## oxygen i both go to carbon dioxide i; glucose's hydrogens 2i and 2i+1 go to water i. The view only shows atoms
## moving; no student text claims a lineage.

# === CONSTANTS ===
const BOX: Vector2 = Vector2(2.4, 1.0)
const RADIUS: Dictionary = {"C": 0.055, "O": 0.05, "H": 0.032}
const GLUCOSE_CENTRE: Vector2 = Vector2(0.5, 0.5)

# === VARIABLES ===
var atoms: Array[Dictionary] = []


# === PUBLIC METHODS ===
func _init() -> void:
	_build()


## Position of atom `i` in state 0 (before), 1 (regrouping, halfway) or 2 (after).
func position_in(i: int, state: int) -> Vector2:
	var a: Dictionary = atoms[i]
	return (a["from"] as Vector2).lerp(a["to"] as Vector2, 0.5 * float(state))


## Atoms of one element in the whole picture (the same in every state).
func count(element: String) -> int:
	var n: int = 0
	for a: Dictionary in atoms:
		if String(a["element"]) == element:
			n += 1
	return n


## Group name -> the atom indices in it, for the "before" or the "after" grouping.
func members(which: String) -> Dictionary:
	var out: Dictionary = {}
	for i: int in atoms.size():
		var g: String = String(atoms[i][which])
		if not out.has(g):
			out[g] = [] as Array[int]
		(out[g] as Array[int]).append(i)
	return out


## Group name -> {element: count}, for the "before" or the "after" grouping.
func groups(which: String) -> Dictionary:
	var out: Dictionary = {}
	for a: Dictionary in atoms:
		var g: String = String(a[which])
		if not out.has(g):
			out[g] = {"C": 0, "H": 0, "O": 0}
		out[g][String(a["element"])] += 1
	return out


# === PRIVATE ===
func _add(element: String, before: String, after: String, from: Vector2, to: Vector2) -> void:
	atoms.append({"id": atoms.size(), "element": element, "before": before, "after": after, "from": from, "to": to})


func _build() -> void:
	# target positions first: 6 carbon dioxide (3 x 2 grid, left), 6 water (3 x 2 grid, right)
	var co2_centre: Array[Vector2] = []
	var water_centre: Array[Vector2] = []
	for row: int in 2:
		for col: int in 3:
			co2_centre.append(Vector2(0.25 + 0.45 * float(col), 0.3 + 0.4 * float(row)))
			water_centre.append(Vector2(1.55 + 0.3 * float(col), 0.3 + 0.4 * float(row)))
	# oxygen molecules start in a 3 x 2 grid on the right
	var o2_centre: Array[Vector2] = []
	for row: int in 2:
		for col: int in 3:
			o2_centre.append(Vector2(1.55 + 0.3 * float(col), 0.3 + 0.4 * float(row)))
	for i: int in 6:
		var ang: float = TAU * float(i) / 6.0
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		# carbon ring of glucose -> carbon of carbon dioxide i
		_add("C", "glucose", "carbon_dioxide_%d" % i, GLUCOSE_CENTRE + dir * 0.16, co2_centre[i])
	for i: int in 6:
		var ang2: float = TAU * float(i) / 6.0
		var dir2: Vector2 = Vector2(cos(ang2), sin(ang2))
		# glucose's oxygen i -> one oxygen of carbon dioxide i (the left one)
		_add("O", "glucose", "carbon_dioxide_%d" % i, GLUCOSE_CENTRE + dir2 * 0.28, co2_centre[i] + Vector2(-0.14, 0.0))
	for i: int in 6:
		var ang3: float = TAU * float(i) / 6.0
		for side: int in 2:
			var a3: float = ang3 + (0.2 if side == 1 else -0.2)
			var h_to: Vector2 = water_centre[i] + Vector2(0.075 * (1.0 if side == 1 else -1.0), 0.085)
			_add("H", "glucose", "water_%d" % i, GLUCOSE_CENTRE + Vector2(cos(a3), sin(a3)) * 0.40, h_to)
	for k: int in 6:
		# the left atom of oxygen molecule k becomes the oxygen of water k, the right atom the right oxygen of carbon dioxide k
		_add("O", "oxygen_%d" % k, "water_%d" % k, o2_centre[k] + Vector2(-0.06, 0.0), water_centre[k])
		_add("O", "oxygen_%d" % k, "carbon_dioxide_%d" % k, o2_centre[k] + Vector2(0.06, 0.0), co2_centre[k] + Vector2(0.14, 0.0))
