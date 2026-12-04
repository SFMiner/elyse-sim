class_name GuessModel
extends RefCounted
## Lesson 2.6 "Guess the profile": an unlabelled what-if profile, named from its evidence. Pure logic.
## Each hint tier walks a fixed list of cases in order, so replays vary but are reproducible: a fresh session
## starts at list position 0, and two sessions with the same settings see the same sequence. A correct answer
## moves to the next position; a wrong one keeps the case and gives a neutral nudge. Elyse is never a case.
## Athlete is held back until Lesson 3.4 (its reveal) and then only appears in the Purple tier.

const SEEDS: Array[int] = [301, 302, 303, 304, 305, 306, 307, 308]
const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]
const LISTS: Dictionary = {
	"green": ["asthma", "diabetes", "anemia", "pancreas", "diabetes", "asthma", "pancreas", "anemia"],
	"blue": ["anemia", "pancreas", "asthma", "diabetes", "pancreas", "anemia", "diabetes", "asthma"],
	"purple": ["slow_circulation", "diabetes", "asthma", "slow_circulation", "pancreas", "anemia", "diabetes", "anemia"],
}
## Purple from Lesson 3.4 on: the athlete profile joins (the 3.4 message reveals it).
const PURPLE_LATE: Array[String] = ["slow_circulation", "athlete", "diabetes", "asthma", "athlete", "pancreas", "slow_circulation", "anemia"]
const STAGE_LINES: Array = [
	["glucose", "Glucose", ["digestion", "delivery", "cells"], ["broken down", "delivered", "into cells"]],
	["aa", "Amino acids", ["digestion", "delivery", "cells"], ["broken down", "delivered", "into cells"]],
	["o2", "Oxygen", ["airway", "carried", "cells"], ["per breath", "carried by the blood", "into cells"]],
]

var tier: String = "green"
var late: bool = false
var position: int = 0
var solved: int = 0


func _init(p_tier: String = "green", lesson: LessonProfile = null) -> void:
	tier = p_tier if LISTS.has(p_tier) else "green"
	late = lesson != null and lesson.is_at_least("3_4")


func case_list() -> Array[String]:
	var out: Array[String] = []
	var src: Array = PURPLE_LATE if (tier == "purple" and late) else LISTS[tier]
	for id: Variant in src:
		out.append(String(id))
	return out


func hidden() -> String:
	var l: Array[String] = case_list()
	return l[position % l.size()]


func seed_value() -> int:
	return SEEDS[position % SEEDS.size()]


## The profiles the player may name.
func candidates() -> Array[String]:
	var out: Array[String] = CONDITIONS.duplicate()
	if tier == "purple":
		out.append("slow_circulation")
		if late:
			out.append("athlete")
	return out


func snapshot() -> Dictionary:
	return CompareModel.runner().run_standard_test(hidden(), seed_value())


## One row per lab measure: name, value, healthy range, and (Green and Blue only) the matches/below tag.
func evidence_rows() -> Array[Dictionary]:
	var snap: Dictionary = snapshot()
	var rows: Array[Dictionary] = []
	for m: String in CompareModel.MEASURES:
		var v: float = float((snap["measures"] as Dictionary)[m])
		var b: RangeBand = CompareModel.band(m)
		rows.append({
			"measure": m,
			"name": String(CompareModel.MEASURE_NAMES[m]),
			"value": roundi(v),
			"range": "Healthy: %d to %d" % [roundi(b.low), roundi(b.high)],
			"tag": CompareModel.tag(m, v) if tier != "purple" else "",
		})
	return rows


## Extra lines by tier. Green follows the pathway (where each low number first falls short); Blue shows the
## breakdown and delivery counts; Purple gives nothing extra.
func hint_lines() -> Array[String]:
	var out: Array[String] = []
	var snap: Dictionary = snapshot()
	if tier == "green":
		var runner: TrialRunner = CompareModel.runner()
		var below: Dictionary = runner.first_below_segments(snap)
		var mism: Array[String] = runner.mismatches(snap)
		for m: String in CompareModel.MEASURES:
			var info: Dictionary = BottleneckMap.for_measure(m, below, mism)
			if not info.is_empty():
				out.append("%s: first low at %s." % [CompareModel.MEASURE_NAMES[m], info["label"]])
		if out.is_empty():
			out.append("Every measure is within the healthy range.")
	elif tier == "blue":
		var stages: Dictionary = snap["stages"]
		for line: Array in STAGE_LINES:
			var seg: Dictionary = stages[String(line[0])]
			var parts: Array[String] = []
			for i: int in 3:
				parts.append("%s %d" % [String((line[3] as Array)[i]), roundi(float(seg[String((line[2] as Array)[i])]))])
			out.append("%s: %s." % [String(line[1]), ", ".join(PackedStringArray(parts))])
	return out


## {correct: bool, text: String}. A correct answer advances to the next case.
func check(guess: String) -> Dictionary:
	if not candidates().has(guess):
		return {"correct": false, "text": "Pick a profile first."}
	var actual: String = hidden()
	if guess == actual:
		position += 1
		solved += 1
		return {"correct": true, "text": "Yes, that matches. Here is a new case."}
	return {"correct": false, "text": _nudge(guess, actual)}


## Neutral: names the measure where the guess and the evidence disagree, never the answer.
func _nudge(guess: String, actual: String) -> String:
	var runner: TrialRunner = CompareModel.runner()
	var a: Array[String] = runner.mismatches(runner.run_standard_test(actual, seed_value()))
	var g: Array[String] = runner.mismatches(runner.run_standard_test(guess, CompareModel.SEEDS[0]))
	for m: String in CompareModel.MEASURES:
		if a.has(m) != g.has(m):
			return "Not yet. Look again at: %s." % String(CompareModel.MEASURE_NAMES[m]).to_lower()
	return "Not yet. Look at the numbers again and compare them with the healthy range."
