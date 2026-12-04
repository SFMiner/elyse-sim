class_name TrialRunner
extends RefCounted
## Runs standard tests and builds healthy range bands from seeded trials; finds the first below-band segment.

# === VARIABLES ===
var config: Dictionary = {}
var bands: Dictionary = {}          # measure -> RangeBand (from the lab measures)
var stage_bands: Dictionary = {}    # "molecule.stage" -> RangeBand


# === PUBLIC METHODS ===
func _init(p_config: Dictionary = {}) -> void:
	config = p_config if not p_config.is_empty() else ConditionProfile.load_config()


func profile(id: String) -> ConditionProfile:
	return ConditionProfile.from_config(config, id)


func run_standard_test(profile_id: String, seed_value: int) -> Dictionary:
	var model: PhysiologyModel = PhysiologyModel.new()
	model.reset(config, profile(profile_id), seed_value)
	model.run_to_end()
	return model.snapshot()


## Builds the healthy band for every lab measure and every pathway stage from N seeded trials.
func build_healthy_bands() -> void:
	var n: int = int(config["trials_for_band"])
	var first: int = int(config["band_seed_start"])
	var tol_lo: float = float(config["match_tolerance_low"])
	var tol_hi: float = float(config["above_tolerance"])
	var m_vals: Dictionary = {}
	var s_vals: Dictionary = {}
	for i: int in n:
		var snap: Dictionary = run_standard_test("healthy", first + i)
		var measures: Dictionary = snap["measures"]
		for k: String in measures:
			if not m_vals.has(k):
				m_vals[k] = [] as Array[float]
			(m_vals[k] as Array[float]).append(float(measures[k]))
		var stages: Dictionary = snap["stages"]
		for mol: String in stages:
			var seg: Dictionary = stages[mol]
			for st: String in seg:
				var key: String = "%s.%s" % [mol, st]
				if not s_vals.has(key):
					s_vals[key] = [] as Array[float]
				(s_vals[key] as Array[float]).append(float(seg[st]))
	bands.clear()
	stage_bands.clear()
	for k: String in m_vals:
		bands[k] = RangeBand.from_values(m_vals[k], tol_lo, tol_hi)
	for k: String in s_vals:
		stage_bands[k] = RangeBand.from_values(s_vals[k], tol_lo, tol_hi)


## Lab measures that do NOT match healthy for a snapshot.
func mismatches(snap: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var measures: Dictionary = snap["measures"]
	for k: String in config["measures"]:
		var band: RangeBand = bands[k]
		if not band.matches(float(measures[k])):
			out.append(k)
	return out


## First pathway segment (in pathway order) whose count falls below the healthy band, per molecule.
## Returns {molecule: "stage" or ""}.
func first_below_segments(snap: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var order: Dictionary = config["segments"]
	var stages: Dictionary = snap["stages"]
	for mol: String in order:
		out[mol] = ""
		for st: String in order[mol]:
			var band: RangeBand = stage_bands["%s.%s" % [mol, st]]
			if not band.matches(float(stages[mol][st])):
				out[mol] = st
				break
	return out
