class_name RepairModel
extends RefCounted
## Lesson 3.3 protein repair of the injured arm-muscle cell. Pure logic, no nodes, no seed.
## Protein is built from amino acids only while respiration is occurring: glucose AND oxygen reach the cell (the cell
## switches) and the body's energy release at the standard Walk is at least `repair_min_release` of what is needed
## (a hard stall below it). The build rate is set by the energy release and by the amino acids reaching the cells.
## Everything is evaluated on the typical, jitter-free meal (EnergyBalance.evaluate_typical): the meal jitter is wider
## than the gap between the diabetes and pancreas profiles, so a seeded trial could not give a clean threshold.

# === CONSTANTS ===
const SOURCES: Array[String] = ["elyse", "healthy", "diabetes", "anemia", "pancreas", "asthma", "athlete"]
const MAX_STEPS: int = 200
const STATE_WORDS: Dictionary = {"injured": "Injured", "mending": "Mending", "mended": "Mended"}
const TYPICAL_TEXT: String = "typical meal, walking"

# === VARIABLES ===
var source: String = "elyse"
var inputs: Dictionary = CellInputs.all_on()
var points: float = 0.0
var steps_taken: int = 0
var athlete_allowed: bool = false


# === PUBLIC METHODS ===
func _init(p_athlete_allowed: bool = false) -> void:
	athlete_allowed = p_athlete_allowed


func available_sources() -> Array[String]:
	var out: Array[String] = []
	for id: String in SOURCES:
		if id != "athlete" or athlete_allowed:
			out.append(id)
	return out


## Choosing a different body starts the repair again.
func select_source(id: String) -> bool:
	if not available_sources().has(id):
		return false
	if id != source:
		source = id
		start_over()
	return true


func set_input(id: String, on: bool) -> bool:
	if not CellInputs.INPUTS.has(id):
		return false
	inputs[id] = on
	return true


func start_over() -> void:
	points = 0.0
	steps_taken = 0


func entry() -> Dictionary:
	if source == "elyse":
		return {"mode": "elyse"}
	return {"mode": "hypothetical", "profile": source}


static func total_steps() -> int:
	return int(EnergyBalance.config()["repair_steps"])


## Whole steps of repair done so far, 0 to total_steps().
func done() -> int:
	return mini(int(floorf(points + 0.0001)), total_steps())


func state() -> String:
	var d: int = done()
	if d <= 0:
		return "injured"
	if d >= total_steps():
		return "mended"
	return "mending"


## Why building is on or off, and how fast. `resolved` is ZoomNav.resolve(entry(), ...).
## Keys: building (bool), reason ("" or "respiration", "energy", "amino"), rate (progress per step), plus the typical-meal
## evaluation (release, need, fraction, limiter), who/hypothetical/record.
func evaluate(resolved: Dictionary) -> Dictionary:
	return evaluate_with(resolved, inputs)


func evaluate_with(resolved: Dictionary, with_inputs: Dictionary) -> Dictionary:
	var profile: String = String(resolved["profile"])
	var hyp: bool = bool(resolved["hypothetical"])
	var cfg: Dictionary = EnergyBalance.config()
	var ev: Dictionary = EnergyBalance.evaluate_typical(profile, "walk")
	var healthy: Dictionary = EnergyBalance.evaluate_typical("healthy", "walk")
	var amino: float = clampf(float(ev["amino_cells"]) / float(healthy["amino_cells"]), 0.0, 1.0)
	var fraction: float = float(ev["fraction"])
	var reason: String = ""
	if not CellInputs.energy_release(with_inputs):
		reason = "respiration"
	elif fraction < float(cfg["repair_min_release"]):
		reason = "energy"
	elif not bool(with_inputs["amino_acid"]):
		reason = "amino"
	var rate: float = 0.0
	if reason == "":
		rate = minf(1.0, fraction / float(cfg["needs_met"])) * amino
	ev["building"] = reason == ""
	ev["reason"] = reason
	ev["rate"] = rate
	ev["amino_share"] = amino
	ev["hypothetical"] = hyp
	ev["record"] = (not hyp) and profile != "healthy"
	ev["who"] = ActivityModel.who_text(ev)
	return ev


## One press of Next step. Returns the evaluation used.
func next_step(resolved: Dictionary) -> Dictionary:
	var ev: Dictionary = evaluate(resolved)
	if done() < total_steps():
		points = minf(float(total_steps()), points + float(ev["rate"]))
		steps_taken += 1
	return ev


## How many presses of Next step mend the cell with every input on (-1 if it never does).
static func steps_to_mend(profile: String) -> int:
	var m: RepairModel = RepairModel.new(true)
	var resolved: Dictionary = {"profile": profile, "hypothetical": true}
	for n: int in range(1, MAX_STEPS + 1):
		m.next_step(resolved)
		if m.done() >= total_steps():
			return n
	return -1


func repair_text() -> String:
	return "Repair: %d of %d" % [done(), total_steps()]


static func reason_text(ev: Dictionary) -> String:
	match String(ev["reason"]):
		"respiration":
			return "No protein is built: respiration is not happening in the cell (glucose and oxygen are both needed)."
		"energy":
			return "No protein is built: the body's energy release is too low for repair to go on."
		"amino":
			return "No protein is built: the cell has no amino acids to build it from."
	return "Protein is being built from amino acids, using the energy released."


static func energy_text(ev: Dictionary) -> String:
	return "Energy release: %d%% of what is needed (%s)" % [roundi(float(ev["fraction"]) * 100.0), TYPICAL_TEXT]
