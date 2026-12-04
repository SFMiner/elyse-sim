extends SceneTree
## Chapter 3's energy balance and atom ledger (Phase 4 step 1): Walk numbers match the standard test, Rest equals Walk
## availability, Jog applies the ceilings, the limiter, the 1:6 pairing, conserved atoms, and the fuel-stage readings.

const EXPECTED_CHECKS: int = 76
const SEEDS: Array[int] = [1000, 1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010, 1011, 1012, 1013, 1014, 1015, 1016, 1017, 1018, 1019]
const PROFILES: Array[String] = ["healthy", "athlete", "anemia", "asthma", "diabetes", "pancreas", "slow_circulation"]
const LEVELS: Array[String] = ["rest", "walk", "jog"]
## profile, activity, expected limiter on every seed, lowest and highest release/need allowed (observed span plus slack).
const TABLE: Array = [
	["healthy", "rest", "activity", 1.0, 1.0], ["athlete", "rest", "activity", 1.0, 1.0],
	["anemia", "rest", "activity", 1.0, 1.0], ["asthma", "rest", "activity", 1.0, 1.0], ["pancreas", "rest", "activity", 1.0, 1.0],
	["anemia", "walk", "oxygen", 0.57, 0.65], ["asthma", "walk", "oxygen", 0.65, 0.69],
	["diabetes", "walk", "cell_entry", 0.43, 0.54], ["pancreas", "walk", "enzymes", 0.53, 0.66], ["slow_circulation", "walk", "delivery", 0.43, 0.54],
	["healthy", "jog", "oxygen", 0.76, 0.85], ["athlete", "jog", "activity", 1.0, 1.0], ["anemia", "jog", "oxygen", 0.43, 0.49],
	["asthma", "jog", "oxygen", 0.48, 0.52], ["diabetes", "jog", "cell_entry", 0.54, 0.67], ["pancreas", "jog", "enzymes", 0.67, 0.82],
	["slow_circulation", "jog", "oxygen", 0.37, 0.43],
]

var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _all(profile: String, activity: String, meal: float = 1.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: int in SEEDS:
		out.append(EnergyBalance.evaluate(profile, s, activity, meal))
	return out


func _init() -> void:
	var cfg: Dictionary = EnergyBalance.config()
	var runner: TrialRunner = TrialRunner.new()
	# --- data
	_check((cfg["levels"] as Array) == ["rest", "walk", "jog"], "three activity levels, in order")
	_check(is_equal_approx(float(cfg["need_walk"]), 42.0) and is_equal_approx(float((cfg["factors"] as Dictionary)["jog"]), 2.0), "need at Walk is 42 and Jog is 2x")
	_check(is_equal_approx(float(cfg["oxygen_per_glucose"]), 6.0), "1 glucose pairs with 6 oxygen")
	_check(is_equal_approx(float(cfg["repair_min_release"]), 0.55), "repair threshold is 0.55 of need")
	var sc: Dictionary = cfg["available_scale"]
	_check(is_equal_approx(float((sc["jog"] as Dictionary)["fuel"]), 2.5) and is_equal_approx(float((sc["jog"] as Dictionary)["oxygen"]), 1.5), "Jog ceilings are 2.5 fuel and 1.5 oxygen")
	_check(is_equal_approx(float((sc["rest"] as Dictionary)["fuel"]), 1.0) and is_equal_approx(float((sc["rest"] as Dictionary)["oxygen"]), 1.0), "Rest keeps the Walk supply")
	# --- per profile: Walk equals the standard test; Rest equals Walk availability; Jog applies the ceilings; bounds
	for p: String in PROFILES:
		var walk_ok: bool = true
		var rest_ok: bool = true
		var jog_ok: bool = true
		var bounds_ok: bool = true
		for s: int in SEEDS:
			var m: Dictionary = (runner.run_standard_test(p, s))["measures"]
			var w: Dictionary = EnergyBalance.evaluate(p, s, "walk")
			var r: Dictionary = EnergyBalance.evaluate(p, s, "rest")
			var j: Dictionary = EnergyBalance.evaluate(p, s, "jog")
			walk_ok = walk_ok and is_equal_approx(float(w["fuel"]), float(m["glucose_cells"])) and is_equal_approx(float(w["oxygen"]) * 6.0, float(m["o2_cells"])) and is_equal_approx(float(w["need"]), 42.0)
			rest_ok = rest_ok and is_equal_approx(float(r["fuel"]), float(w["fuel"])) and is_equal_approx(float(r["oxygen"]), float(w["oxygen"])) and is_equal_approx(float(r["need"]), 21.0)
			jog_ok = jog_ok and is_equal_approx(float(j["fuel"]), float(w["fuel"]) * 2.5) and is_equal_approx(float(j["oxygen"]), float(w["oxygen"]) * 1.5) and is_equal_approx(float(j["need"]), 84.0)
			for d: Dictionary in [w, r, j]:
				bounds_ok = bounds_ok and float(d["release"]) >= 0.0 and float(d["release"]) <= float(d["need"]) + 0.0001 and float(d["release"]) <= float(d["fuel"]) + 0.0001 and float(d["release"]) <= float(d["oxygen"]) + 0.0001
				bounds_ok = bounds_ok and float(d["fraction"]) >= 0.0 and float(d["fraction"]) <= 1.0001
		_check(walk_ok, p + ": Walk fuel and oxygen equal the standard test's cell measures, need 42")
		_check(rest_ok, p + ": Rest availability equals Walk (not scaled down), need 21")
		_check(jog_ok, p + ": Jog availability is Walk x the ceilings, need 84")
		_check(bounds_ok, p + ": release never negative, above need, fuel or oxygen")
	# --- at Rest the need binds for healthy and the athlete (so Activity is reachable)
	for p: String in ["healthy", "athlete"]:
		var ok: bool = true
		for d: Dictionary in _all(p, "rest"):
			ok = ok and String(d["limiter"]) == "activity" and is_equal_approx(float(d["release"]), float(d["need"])) and bool(d["needs_met"])
		_check(ok, p + " at Rest: the need binds on every seed (limiter activity, needs met)")
	# --- the table of limiters and release/need
	for row: Array in TABLE:
		var ok: bool = true
		var seen: float = 0.0
		for d: Dictionary in _all(String(row[0]), String(row[1])):
			ok = ok and String(d["limiter"]) == String(row[2]) and float(d["fraction"]) >= float(row[3]) - 0.0001 and float(d["fraction"]) <= float(row[4]) + 0.0001
			seen = float(d["fraction"])
		_check(ok, "%s at %s: limiter %s, release/need in %.2f to %.2f on all 20 seeds (last %.3f)" % [row[0], row[1], row[2], row[3], row[4], seen])
	# --- the healthy body is oxygen-short at Jog and the athlete is not
	var hj: float = 0.0
	var aj: float = 9.0
	for s: int in SEEDS:
		hj = maxf(hj, float(EnergyBalance.evaluate("healthy", s, "jog")["fraction"]))
		aj = minf(aj, float(EnergyBalance.evaluate("athlete", s, "jog")["fraction"]))
	_check(hj < 0.9, "a healthy body at Jog never reaches 90% of need (oxygen runs short)")
	_check(aj >= 0.9, "the athlete at Jog meets its need (more red blood cells carry more oxygen)")
	# --- determinism
	_check(EnergyBalance.evaluate("pancreas", 7, "jog") == EnergyBalance.evaluate("pancreas", 7, "jog"), "same inputs give the same evaluation")
	_check(EnergyBalance.evaluate("healthy", 7, "walk")["fuel"] != EnergyBalance.evaluate("healthy", 8, "walk")["fuel"], "another seed varies the numbers")
	# --- respiration products: 6 carbon dioxide and 6 water per glucose used
	var prod_ok: bool = true
	for p: String in PROFILES:
		for a: String in LEVELS:
			var d: Dictionary = EnergyBalance.evaluate(p, 1000, a)
			prod_ok = prod_ok and is_equal_approx(float(d["co2_made"]), 6.0 * float(d["release"])) and is_equal_approx(float(d["water_made"]), 6.0 * float(d["release"]))
	_check(prod_ok, "carbon dioxide and water made equal 6 x the release, for every profile and level")
	_check(EnergyBalance.evaluate("diabetes", 1000, "walk")["co2_made"] < EnergyBalance.evaluate("healthy", 1000, "walk")["co2_made"], "less energy release means less carbon dioxide made")
	# --- fuel stage readings (food and enzymes can be told apart from what is shown)
	var h: Dictionary = EnergyBalance.evaluate("healthy", 1000, "walk")
	var pn: Dictionary = EnergyBalance.evaluate("pancreas", 1000, "walk")
	var dm: Dictionary = EnergyBalance.evaluate("diabetes", 1000, "walk")
	var sc2: Dictionary = EnergyBalance.evaluate("slow_circulation", 1000, "walk")
	var small: Dictionary = EnergyBalance.evaluate("healthy", 1000, "walk", 0.5)
	_check(is_equal_approx(float(h["food_eaten"]), float(h["food_broken_down"])) and is_equal_approx(float(h["fuel_in_blood"]), float(h["food_broken_down"])), "healthy: all eaten is broken down and reaches the blood")
	_check(float(pn["food_broken_down"]) < float(pn["food_eaten"]) * 0.9 and is_equal_approx(float(pn["food_eaten"]), float(h["food_eaten"])), "pancreas: the same meal is eaten but not broken down")
	_check(is_equal_approx(float(small["food_eaten"]), float(h["food_eaten"]) * 0.5) and is_equal_approx(float(small["food_broken_down"]), float(small["food_eaten"])), "small meal: little eaten, all of it broken down")
	_check(String(small["limiter"]) == "food" and String(pn["limiter"]) == "enzymes", "small meal reads as food, pancreas as enzymes")
	_check(String(dm["limiter"]) == "cell_entry" and is_equal_approx(float(dm["fuel_in_blood"]), float(dm["food_broken_down"])) and float(dm["fuel_in_cells"]) < float(dm["fuel_in_blood"]) * 0.9, "diabetes: fuel reaches the blood but not the cells")
	_check(String(sc2["limiter"]) == "delivery" and float(sc2["fuel_in_blood"]) < float(sc2["food_broken_down"]) * 0.9, "slow circulation: broken down but little reaches the blood")
	_check(small["limiter"] in EnergyBalance.LIMITERS and dm["limiter"] in EnergyBalance.LIMITERS, "limiters come from the one named list")
	# --- the atom ledger
	var before: Dictionary = AtomLedger.atoms(AtomLedger.REACTANTS)
	var after: Dictionary = AtomLedger.atoms(AtomLedger.PRODUCTS)
	_check(int(before["C"]) == 6 and int(before["H"]) == 12 and int(before["O"]) == 18, "before: 1 glucose + 6 oxygen = C6 H12 O18")
	_check(int(after["C"]) == 6 and int(after["H"]) == 12 and int(after["O"]) == 18, "after: 6 carbon dioxide + 6 water = C6 H12 O18")
	_check(is_equal_approx(AtomLedger.total_atoms(AtomLedger.REACTANTS), 36.0) and is_equal_approx(AtomLedger.total_atoms(AtomLedger.PRODUCTS), 36.0), "36 atoms before and after")
	_check(AtomLedger.balanced() and AtomLedger.balanced(7.5) and AtomLedger.balanced(41.2), "balanced for one reaction and for any number")
	_check(is_equal_approx(AtomLedger.total_atoms(AtomLedger.PRODUCTS, 20.0), 720.0), "20 reactions: 720 atoms")
	for id: String in ["glucose", "oxygen", "carbon_dioxide", "water"]:
		var f: Dictionary = (AtomLedger.FORMULAS as Dictionary)[id]
		_check(f.has("C") and f.has("H") and f.has("O"), id + " has a full formula")
	_check(AtomLedger.REACTANTS == {"glucose": 1, "oxygen": 6} and AtomLedger.PRODUCTS == {"carbon_dioxide": 6, "water": 6}, "the equation is 1 glucose + 6 oxygen -> 6 carbon dioxide + 6 water")
	print("energy tests: %d passed, %d failed (expected total %d)" % [_pass, _fail, EXPECTED_CHECKS])
	quit(1 if (_fail > 0 or _pass != EXPECTED_CHECKS) else 0)
