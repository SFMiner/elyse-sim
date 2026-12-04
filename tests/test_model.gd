extends SceneTree
## Headless model tests (Phase 1c). Run: tests/run_tests.ps1. Uses no autoloads.

const EXPECTED_CHECKS: int = 223  # an aborted test hides the ones after it, so the total is checked
var _pass: int = 0
var _fail: int = 0


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", label)


func _init() -> void:
	var cfg: Dictionary = ConditionProfile.load_config()
	var runner: TrialRunner = TrialRunner.new(cfg)
	runner.build_healthy_bands()
	_test_determinism(runner)
	_test_variation_and_bounds(runner)
	_test_snapshot_and_driver(runner, cfg)
	_test_blood_cells(runner)
	_test_guide_rows_fixed_band(cfg)
	_test_model_profiles(runner)
	_test_bottleneck(runner)
	_test_band_rules(cfg)
	_test_above_tolerance(cfg)
	for k: String in runner.bands:
		var b: RangeBand = runner.bands[k]
		print("band %s: %.1f to %.1f (cutoff %.1f)" % [k, b.low, b.high, b.cutoff()])
	print("model tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)


func _test_determinism(runner: TrialRunner) -> void:
	for pid: String in ["healthy", "asthma", "anemia", "diabetes", "pancreas", "slow_circulation", "athlete"]:
		var a: Dictionary = runner.run_standard_test(pid, 77)
		var b: Dictionary = runner.run_standard_test(pid, 77)
		_check(var_to_str(a) == var_to_str(b), "same seed identical: " + pid)


func _test_variation_and_bounds(runner: TrialRunner) -> void:
	var cfg: Dictionary = runner.config
	var jit: Dictionary = cfg["jitter"]
	var base: Dictionary = cfg["base"]
	var distinct: Dictionary = {}
	var ok_bounds: bool = true
	for s: int in 200:
		var snap: Dictionary = runner.run_standard_test("healthy", s)
		var g: float = snap["measures"]["glucose_cells"]
		distinct[str(g)] = true
		var lo: float = float(base["starch"]) * (1.0 - float(jit["starch"])) - 1e-6
		var hi: float = float(base["starch"]) * (1.0 + float(jit["starch"])) + 1e-6
		if g < lo or g > hi:
			ok_bounds = false
		for mol: String in snap["stages"]:
			for st: String in snap["stages"][mol]:
				if float(snap["stages"][mol][st]) < 0.0:
					ok_bounds = false
		if snap["plasma_glucose"] < 0.0 or snap["plasma_aa"] < 0.0:
			ok_bounds = false
	_check(distinct.size() > 100, "different seeds vary (%d distinct)" % distinct.size())
	_check(ok_bounds, "200 seeds stay in bounds and non-negative")


func _test_snapshot_and_driver(runner: TrialRunner, cfg: Dictionary) -> void:
	# (i) a snapshot is a copy: mutating it leaves the model unchanged
	var m: PhysiologyModel = PhysiologyModel.new()
	m.reset(cfg, runner.profile("healthy"), 5)
	m.run_to_end()
	var snap: Dictionary = m.snapshot()
	snap["measures"]["glucose_cells"] = -1.0
	snap["stages"]["o2"]["cells"] = -1.0
	var snap2: Dictionary = m.snapshot()
	_check(snap2["measures"]["glucose_cells"] > 0.0 and snap2["stages"]["o2"]["cells"] > 0.0, "snapshot mutation does not reach model")
	# (ii) playback speed never changes the tick count for the same simulated span
	var results: Array[String] = []
	var tick_counts: Array[int] = []
	for pair: Array in [[50, 16_000_000], [100, 8_000_000], [400, 2_000_000]]:
		var model: PhysiologyModel = PhysiologyModel.new()
		model.reset(cfg, runner.profile("diabetes"), 9)
		var drv: PlaybackDriver = PlaybackDriver.new(model)
		drv.speed_pct = pair[0]
		var total: int = 0
		var chunk: int = 16_667
		var left: int = pair[1]
		while left > 0:
			var d: int = mini(chunk, left)
			total += drv.advance(d)
			left -= d
		tick_counts.append(total)
		results.append(var_to_str(model.snapshot()))
	_check(tick_counts[0] == 200 and tick_counts[1] == 200 and tick_counts[2] == 200, "driver runs 200 ticks at 0.5x/1x/4x: %s" % str(tick_counts))
	_check(results[0] == results[1] and results[1] == results[2], "final snapshot identical at all speeds")


func _test_guide_rows_fixed_band(cfg: Dictionary) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/data/guide_rows.json"))
	var fixed: Dictionary = data["fixed_band"]
	var measures: Array = cfg["measures"]
	var tol_lo: float = float(cfg["match_tolerance_low"])
	var tol_hi: float = float(cfg["above_tolerance"])
	for row_id: String in data["rows"]:
		var vals: Array = data["rows"][row_id]
		var got: Array[String] = []
		for i: int in measures.size():
			var k: String = measures[i]
			var band: RangeBand = RangeBand.from_range(float(fixed[k][0]), float(fixed[k][1]), tol_lo, tol_hi)
			if not band.matches(float(vals[i])):
				got.append(k)
		var want: Array = data["expected_mismatch"][row_id]
		_check(got == want, "guide row %s mismatches %s, want %s" % [row_id, str(got), str(want)])
	# Pattern statements from the GDD
	var asthma: Array = data["rows"]["asthma"]
	var anemia: Array = data["rows"]["anemia"]
	_check(asthma[3] != anemia[3], "asthma and anemia differ on O2 per breath")


func _test_model_profiles(runner: TrialRunner) -> void:
	var want: Dictionary = {
		"healthy": [],
		"anemia": ["o2_cells"],
		"asthma": ["o2_cells", "o2_breath"],
		"diabetes": ["glucose_cells"],
		"pancreas": ["glucose_cells", "aa_cells"],
	}
	for pid: String in want:
		for s: int in 20:
			var snap: Dictionary = runner.run_standard_test(pid, 5000 + s)
			var got: Array[String] = runner.mismatches(snap)
			_check(got == want[pid], "model %s seed %d mismatches %s, want %s" % [pid, 5000 + s, str(got), str(want[pid])])
	# Healthy trials themselves (a different seed range than the band) match healthy.
	# Pancreas amino acids stay near 20 so the contrast is obvious.
	for s: int in 20:
		var aa: float = runner.run_standard_test("pancreas", 6000 + s)["measures"]["aa_cells"]
		_check(aa < 24.0 and aa > 14.0, "pancreas amino acids near 20 (%.1f)" % aa)
	# The amino-acid band reaches down to about 50, so Elyse's 54 reads nearly the same
	var aa_band: RangeBand = runner.bands["aa_cells"]
	_check(aa_band.low >= 48.0 and aa_band.low <= 58.0, "aa band low about 50 (%.1f)" % aa_band.low)
	_check(aa_band.matches(54.0), "aa 54 matches healthy under the model band")
	_check(not runner.bands["glucose_cells"].matches(19.0), "glucose 19 does not match under the model band")
	_check(runner.bands["o2_cells"].matches(273.0) and runner.bands["o2_breath"].matches(25.0), "o2 273 and 25 match under the model band")
	# Athlete reads higher in classify
	var ath: Dictionary = runner.run_standard_test("athlete", 4)
	_check(runner.bands["o2_cells"].classify(ath["measures"]["o2_cells"]) == "above", "athlete o2 reads above healthy")
	_check(runner.mismatches(ath).is_empty(), "athlete does not read as below healthy")
	# Slow circulation reduces all three molecules in cells
	var slow: Dictionary = runner.run_standard_test("slow_circulation", 4)
	var slow_want: Array[String] = ["glucose_cells", "aa_cells", "o2_cells"]
	_check(runner.mismatches(slow) == slow_want, "slow circulation: all three low")


func _test_blood_cells(runner: TrialRunner) -> void:
	# C2: the snapshot says how many red blood cells there are (rbc_factor) and how loaded each one is (o2_per_cell)
	var h: Dictionary = runner.run_standard_test("healthy", 21)
	var an: Dictionary = runner.run_standard_test("anemia", 21)
	var asth: Dictionary = runner.run_standard_test("asthma", 21)
	var ath: Dictionary = runner.run_standard_test("athlete", 21)
	_check(h["rbc_factor"] == 1.0 and is_equal_approx(an["rbc_factor"], 0.57) and is_equal_approx(ath["rbc_factor"], 1.3), "snapshot rbc_factor: healthy 1.0, anemia 0.57, athlete 1.3")
	_check(is_equal_approx(an["o2_per_cell"] * an["rbc_factor"], an["measures"]["o2_cells"]) and is_equal_approx(h["o2_per_cell"], h["measures"]["o2_cells"]), "o2_per_cell times rbc_factor is the oxygen carried (circulation is 1.0 here)")
	_check(absf(an["o2_per_cell"] - h["o2_per_cell"]) < 0.1 * h["o2_per_cell"], "anemia: fewer cells, each as loaded as healthy")
	_check(asth["o2_per_cell"] < 0.8 * h["o2_per_cell"], "asthma: the same cells, each less loaded")
	_check(absf(ath["o2_per_cell"] - h["o2_per_cell"]) < 0.1 * h["o2_per_cell"] and ath["rbc_factor"] > h["rbc_factor"], "athlete: more cells, each as loaded as healthy")
	_check(runner.run_standard_test("healthy", 21)["o2_per_cell"] == h["o2_per_cell"], "o2_per_cell is repeatable for the same seed")


func _test_bottleneck(runner: TrialRunner) -> void:
	var want: Dictionary = {
		"healthy": {"glucose": "", "aa": "", "o2": ""},
		"asthma": {"glucose": "", "aa": "", "o2": "airway"},
		"anemia": {"glucose": "", "aa": "", "o2": "carried"},
		"diabetes": {"glucose": "cells", "aa": "", "o2": ""},
		"pancreas": {"glucose": "digestion", "aa": "digestion", "o2": ""},
		"slow_circulation": {"glucose": "delivery", "aa": "delivery", "o2": "cells"},
	}
	for pid: String in want:
		for s: int in 10:
			var got: Dictionary = runner.first_below_segments(runner.run_standard_test(pid, 7000 + s))
			_check(got == want[pid], "bottleneck %s seed %d: %s" % [pid, 7000 + s, str(got)])
	# diabetes: glucose piles up in plasma (more glucose in blood)
	var d: Dictionary = runner.run_standard_test("diabetes", 3)
	var h: Dictionary = runner.run_standard_test("healthy", 3)
	_check(d["plasma_glucose"] > h["plasma_glucose"] + 5.0, "diabetes: glucose piles up in plasma")
	# pancreas: unbroken starch and protein leave as waste
	var p: Dictionary = runner.run_standard_test("pancreas", 3)
	_check(p["waste_starch"] > 5.0 and p["waste_protein"] > 20.0 and h["waste_starch"] < 0.01, "pancreas: starch and protein leave as waste")


func _test_band_rules(cfg: Dictionary) -> void:
	_check(is_equal_approx(float(cfg["match_tolerance_low"]), 0.85), "tolerance is 0.85 in conditions.json")
	var b: RangeBand = RangeBand.from_range(37.0, 44.0, 0.85, 1.15)
	_check(is_equal_approx(b.cutoff(), 31.45), "glucose cutoff 31.45")
	_check(b.classify(20.0) == "below" and b.classify(40.0) == "within" and b.classify(60.0) == "above", "classify below/within/above")


## The healthy o2_breath band is 25.0 to 25.0 on purpose: healthy breathing is fixed, so Elyse's 25 matches and the
## 0.85 cutoff still applies. No shipped condition raises breath above 25, so the "above" side is tested here with a
## synthetic profile (airway 1.3) that exists only in this test and never in data/conditions.json.
func _test_above_tolerance(cfg: Dictionary) -> void:
	var local: Dictionary = cfg.duplicate(true)
	(local["profiles"] as Dictionary)["synthetic_airway"] = {"label": "Test only", "airway": 1.3, "rbc": 1.0, "circulation": 1.0, "insulin": 1.0, "enzyme_starch": 1.0, "enzyme_protein": 1.0, "comparison_only": true}
	var runner: TrialRunner = TrialRunner.new(local)
	runner.build_healthy_bands()
	var band: RangeBand = runner.bands["o2_breath"]
	_check(is_equal_approx(band.low, 25.0) and is_equal_approx(band.high, 25.0), "healthy o2_breath band is exactly 25 to 25")
	var snap: Dictionary = runner.run_standard_test("synthetic_airway", 5)
	var breath: float = float((snap["measures"] as Dictionary)["o2_breath"])
	_check(breath > 25.0 * 1.15, "synthetic airway 1.3 takes in clearly more than a healthy breath (%.1f)" % breath)
	_check(band.classify(breath) == "above" and band.matches(breath), "an above-band breath is classed above and still matches healthy")
	_check(not (runner.mismatches(snap) as Array).has("o2_breath"), "an above-band breath is not listed as a mismatch")
	_check(not (cfg["profiles"] as Dictionary).has("synthetic_airway"), "the synthetic profile never reaches the shipped config")
