class_name EnergyBalance
extends RefCounted
## Chapter 3's energy release, derived from the standard test without changing it. Pure logic, no nodes.
## Available fuel and oxygen are what the body can supply at an activity level, not scaled down at Rest:
## Rest = Walk, Jog = Walk x the ceilings (data/activity.json). Cells take what they need, so
## release = min(need, fuel, oxygen / 6), and the limiter is whatever binds ("activity" when neither input does).

# === CONSTANTS ===
const CONFIG_PATH: String = "res://data/activity.json"
const LIMITERS: Array[String] = ["activity", "oxygen", "food", "enzymes", "delivery", "cell_entry"]

# === VARIABLES ===
static var _runner: TrialRunner = null
static var _typical_runner: TrialRunner = null
static var _config: Dictionary = {}


# === PUBLIC METHODS ===
static func config() -> Dictionary:
	if _config.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
		_config = parsed if parsed is Dictionary else {}
	return _config


## One evaluation. `meal` scales every fuel quantity (a card's small meal); the player never sets it.
## Keys: need, fuel, oxygen (already divided by 6), release, fraction, limiter, food_eaten, food_broken_down,
## fuel_in_blood, fuel_in_cells (all at Walk, before the activity scale), amino_cells, co2_made, water_made, needs_met.
static func evaluate(profile_id: String, seed_value: int, activity: String, meal: float = 1.0) -> Dictionary:
	if _runner == null:
		_runner = TrialRunner.new()
	return _from_snapshot(profile_id, seed_value, activity, meal, _runner.run_standard_test(profile_id, seed_value))


## The same evaluation on the typical meal: the model's jitter-free base, no seed. Protein repair uses this, because
## the meal jitter (starch varies up to 8% between seeds) is wider than the gap between the diabetes and pancreas profiles.
static func evaluate_typical(profile_id: String, activity: String = "walk", meal: float = 1.0) -> Dictionary:
	if _typical_runner == null:
		var cfg: Dictionary = ConditionProfile.load_config()
		cfg["jitter"] = {"starch": 0.0, "protein": 0.0, "o2_capacity": 0.0}
		_typical_runner = TrialRunner.new(cfg)
	var ev: Dictionary = _from_snapshot(profile_id, 0, activity, meal, _typical_runner.run_standard_test(profile_id, 0))
	ev["typical"] = true
	return ev


# === PRIVATE ===
static func _from_snapshot(profile_id: String, seed_value: int, activity: String, meal: float, snap: Dictionary) -> Dictionary:
	var cfg: Dictionary = config()
	var stages: Dictionary = snap["stages"]
	var glucose: Dictionary = stages["glucose"]
	var o2: Dictionary = stages["o2"]
	var scale: Dictionary = (cfg["available_scale"] as Dictionary)[activity]
	var digested: float = float(glucose["digestion"]) * meal
	var delivered: float = float(glucose["delivery"]) * meal
	var cells: float = float(glucose["cells"]) * meal
	var eaten: float = (float(glucose["digestion"]) + float(snap["waste_starch"])) * meal
	var need: float = float((cfg["factors"] as Dictionary)[activity]) * float(cfg["need_walk"])
	var fuel: float = cells * float(scale["fuel"])
	var oxygen: float = float(o2["cells"]) * float(scale["oxygen"]) / float(cfg["oxygen_per_glucose"])
	var release: float = minf(need, minf(fuel, oxygen))
	var limiter: String = "activity"
	if need > fuel or need > oxygen:
		if oxygen < fuel:
			limiter = "oxygen"
		else:
			limiter = _fuel_limiter(eaten, digested, delivered, cells, float(cfg["fuel_stage_tolerance"]))
	return {
		"profile": profile_id, "seed": seed_value, "activity": activity, "meal": meal,
		"need": need, "fuel": fuel, "oxygen": oxygen,
		"release": release, "fraction": release / need,
		"needs_met": release >= need * float(cfg["needs_met"]),
		"limiter": limiter,
		"food_eaten": eaten, "food_broken_down": digested, "fuel_in_blood": delivered, "fuel_in_cells": cells,
		"amino_cells": float((stages["aa"] as Dictionary)["cells"]) * meal,
		"co2_made": release * 6.0, "water_made": release * 6.0,
	}


## Which stage of the fuel pathway is the first to fall short: digestion (enzymes), delivery, entry into cells, else the meal.
static func _fuel_limiter(eaten: float, digested: float, delivered: float, cells: float, tol: float) -> String:
	if digested < eaten * tol:
		return "enzymes"
	if delivered < digested * tol:
		return "delivery"
	if cells < delivered * tol:
		return "cell_entry"
	return "food"
