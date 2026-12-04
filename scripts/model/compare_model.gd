class_name CompareModel
extends RefCounted
## State of the Lesson 2.4 comparison: which standard tests have been run and which profile is picked.
## Pure logic, no nodes. Trials walk a fixed seed list, so a replay is reproducible. Healthy bands are built once.

# === CONSTANTS ===
const SEEDS: Array[int] = [201, 202, 203, 204, 205, 206, 207, 208]
const MAX_SHOWN: int = 5
const PROFILES: Array[String] = ["healthy", "diabetes", "anemia", "pancreas", "asthma"]
const MEASURES: Array[String] = ["glucose_cells", "aa_cells", "o2_cells", "o2_breath"]
const MEASURE_NAMES: Dictionary = {
	"glucose_cells": "Glucose absorbed by cells",
	"aa_cells": "Amino acids absorbed by cells",
	"o2_cells": "Oxygen absorbed by cells",
	"o2_breath": "Oxygen taken in per breath",
}
## One place for the words, so the Evidence panel and the rule-out grid cannot drift apart (a test pins both).
const TAG_WORDS: Dictionary = {"below": "below healthy", "within": "matches healthy", "above": "above healthy (matches)"}
const GRID_WORDS: Dictionary = {"below": "no", "within": "yes", "above": "yes"}

# === VARIABLES ===
static var _runner: TrialRunner = null

var runs: Array[Dictionary] = []
var selected: String = "healthy"
var athlete_allowed: bool = false   # the athlete joins the profiles from Lesson 3.4 (feature athlete_profile)
var _next: Dictionary = {}


# === PUBLIC METHODS ===
static func runner() -> TrialRunner:
	if _runner == null:
		_runner = TrialRunner.new()
		_runner.build_healthy_bands()
	return _runner


static func band(measure: String) -> RangeBand:
	return runner().bands[measure] as RangeBand


static func band_class(measure: String, value: float) -> String:
	return band(measure).classify(value)


static func tag(measure: String, value: float) -> String:
	return String(TAG_WORDS[band_class(measure, value)])


## "yes" / "no": does this value match healthy? Above the band still matches (the rule is one-sided).
static func grid_word(measure: String, value: float) -> String:
	return String(GRID_WORDS[band_class(measure, value)])


## The profiles that can be picked: the five, plus the athlete once the lesson allows it.
func available_profiles() -> Array[String]:
	var out: Array[String] = PROFILES.duplicate()
	if athlete_allowed:
		out.append("athlete")
	return out


func select(profile_id: String) -> bool:
	if not available_profiles().has(profile_id):
		return false
	selected = profile_id
	return true


## "Run standard test": the first trial of the picked profile. Pressing it again shows the same trial, not a new one.
func run_standard() -> Dictionary:
	return _run(selected, 0)


## "Run another trial": the next seed in the fixed list for the picked profile.
func run_another() -> Dictionary:
	return _run(selected, int(_next.get(selected, 0)))


func shown() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(maxi(0, runs.size() - MAX_SHOWN), runs.size()):
		out.append(runs[i])
	return out


func profile_label(profile_id: String) -> String:
	return String(TrialRunner.new().profile(profile_id).label)


func run_count(profile_id: String) -> int:
	var n: int = 0
	for r: Dictionary in runs:
		if String(r["profile"]) == profile_id:
			n += 1
	return n


# === PRIVATE ===
func _run(profile_id: String, index: int) -> Dictionary:
	for r: Dictionary in runs:
		if String(r["profile"]) == profile_id and int(r["index"]) == index:
			return r
	var seed_value: int = SEEDS[index % SEEDS.size()]
	var snap: Dictionary = runner().run_standard_test(profile_id, seed_value)
	var run: Dictionary = {"profile": profile_id, "index": index, "seed": seed_value, "snap": snap, "measures": (snap["measures"] as Dictionary).duplicate(), "new": true}
	runs.append(run)
	_next[profile_id] = maxi(int(_next.get(profile_id, 0)), index + 1)
	return run
