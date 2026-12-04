class_name PhysiologyModel
extends RefCounted
## Seeded, deterministic, bounded model of one standard test (a fixed mixed meal at Walk).
## No nodes, no delta, no Vector types: every quantity is a float. Time is an integer tick count,
## so animation speed can never change an outcome (see PlaybackDriver). Views read snapshot() only.
## Stocks (starch, protein, lungs, plasma) are clamped to [0, cap]; nothing goes negative.

# === VARIABLES ===
var config: Dictionary = {}
var profile: ConditionProfile = null
var seed_value: int = 0
var tick: int = 0
var ticks_total: int = 200

# stocks
var _starch: float = 0.0
var _protein: float = 0.0
var _lungs_o2: float = 0.0
var _plasma_glucose: float = 0.0
var _plasma_aa: float = 0.0
# per-tick rates fixed at reset
var _starch_rate: float = 0.0
var _protein_rate: float = 0.0
var _inhale_tick: float = 0.0
var _carry_cap_tick: float = 0.0
var _uptake_cap_glucose: float = 0.0
var _uptake_cap_aa: float = 0.0
# running totals (counts of molecule groups)
var _t: Dictionary = {}
var _o2_per_breath: float = 0.0


# === PUBLIC METHODS ===
func reset(p_config: Dictionary, p_profile: ConditionProfile, p_seed: int) -> void:
	config = p_config
	profile = p_profile
	seed_value = p_seed
	tick = 0
	ticks_total = int(config["ticks"])
	var base: Dictionary = config["base"]
	var jit: Dictionary = config["jitter"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed
	# Fixed draw order: starch, protein, o2 capacity.
	var j_starch: float = 1.0 + float(jit["starch"]) * rng.randf_range(-1.0, 1.0)
	var j_protein: float = 1.0 + float(jit["protein"]) * rng.randf_range(-1.0, 1.0)
	var j_cap: float = 1.0 + float(jit["o2_capacity"]) * rng.randf_range(-1.0, 1.0)
	var digest_ticks: float = float(base["digest_ticks"])
	var ticks_f: float = float(ticks_total)
	_starch = float(base["starch"]) * j_starch
	_protein = float(base["protein"]) * j_protein
	_starch_rate = _starch / digest_ticks * profile.enzyme_starch
	_protein_rate = _protein / digest_ticks * profile.enzyme_protein
	# Cells can keep up with a healthy delivery rate; insulin scales glucose uptake only.
	_uptake_cap_glucose = _starch / digest_ticks * profile.insulin
	_uptake_cap_aa = _protein / digest_ticks
	_o2_per_breath = roundf(float(base["o2_per_breath"]) * profile.airway)
	_inhale_tick = _o2_per_breath * float(config["breaths"]) / ticks_f
	_carry_cap_tick = float(base["o2_capacity"]) * j_cap * profile.rbc / ticks_f
	_lungs_o2 = 0.0
	_plasma_glucose = 0.0
	_plasma_aa = 0.0
	_t = {
		"glucose_digested": 0.0, "glucose_delivered": 0.0, "glucose_cells": 0.0,
		"aa_digested": 0.0, "aa_delivered": 0.0, "aa_cells": 0.0,
		"o2_inhaled": 0.0, "o2_carried": 0.0, "o2_cells": 0.0,
		"starch_waste": 0.0, "protein_waste": 0.0,
	}


func is_done() -> bool:
	return tick >= ticks_total


## Advance exactly one tick. Does nothing once the test is done.
func step() -> void:
	if is_done():
		return
	# digestion: enzymes break down stock; what is never broken down leaves as waste (set at the end)
	var g: float = minf(_starch, _starch_rate)
	_starch = maxf(_starch - g, 0.0)
	var a: float = minf(_protein, _protein_rate)
	_protein = maxf(_protein - a, 0.0)
	_t["glucose_digested"] += g
	_t["aa_digested"] += a
	# delivery by the circulation into plasma
	var g_del: float = g * profile.circulation
	var a_del: float = a * profile.circulation
	_plasma_glucose += g_del
	_plasma_aa += a_del
	_t["glucose_delivered"] += g_del
	_t["aa_delivered"] += a_del
	# uptake into cells, limited by what is in plasma and by the uptake capacity
	var g_up: float = minf(_plasma_glucose, _uptake_cap_glucose)
	var a_up: float = minf(_plasma_aa, _uptake_cap_aa)
	_plasma_glucose = maxf(_plasma_glucose - g_up, 0.0)
	_plasma_aa = maxf(_plasma_aa - a_up, 0.0)
	_t["glucose_cells"] += g_up
	_t["aa_cells"] += a_up
	# oxygen: inhale, load onto red blood cells (excess is exhaled), circulation delivers to cells
	_lungs_o2 += _inhale_tick
	_t["o2_inhaled"] += _inhale_tick
	var carried: float = minf(_lungs_o2, _carry_cap_tick)
	_lungs_o2 = 0.0
	_t["o2_carried"] += carried
	var delivered: float = carried * profile.circulation
	_t["o2_cells"] += delivered
	tick += 1
	if is_done():
		_t["starch_waste"] = _starch
		_t["protein_waste"] = _protein


func run_to_end() -> void:
	while not is_done():
		step()


## Independent copy: views and modules read this and can never write back into the model.
func snapshot() -> Dictionary:
	var m: Dictionary = {
		"glucose_cells": _t["glucose_cells"],
		"aa_cells": _t["aa_cells"],
		"o2_cells": _t["o2_cells"],
		"o2_breath": _o2_per_breath,
	}
	var stages: Dictionary = {
		"glucose": {"digestion": _t["glucose_digested"], "delivery": _t["glucose_delivered"], "cells": _t["glucose_cells"]},
		"aa": {"digestion": _t["aa_digested"], "delivery": _t["aa_delivered"], "cells": _t["aa_cells"]},
		"o2": {"airway": _o2_per_breath, "carried": _t["o2_carried"], "cells": _t["o2_cells"]},
	}
	return {
		"profile": profile.id,
		"seed": seed_value,
		"tick": tick,
		"ticks_total": ticks_total,
		"done": is_done(),
		"rbc_factor": profile.rbc,
		"o2_per_cell": _t["o2_carried"] / maxf(profile.rbc, 0.0001),
		"measures": m,
		"stages": stages,
		"plasma_glucose": _plasma_glucose,
		"plasma_aa": _plasma_aa,
		"waste_starch": _starch if is_done() else 0.0,
		"waste_protein": _protein if is_done() else 0.0,
	}.duplicate(true)
