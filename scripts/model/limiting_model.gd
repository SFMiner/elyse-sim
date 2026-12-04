class_name LimitingModel
extends RefCounted
## Lesson 3.5 "Find the limiting factor": a fixed, ordered list of scenario cards, each a body, an activity and (for one
## card) a small meal. The student reads the card's numbers and names what limits the energy released.
## Pure logic, no nodes. The four answers are Food, Oxygen, Enzymes and Activity; cell entry and delivery are never answers,
## so no diabetes or slow-circulation card exists (review change I). Every number a card shows comes from EnergyBalance on
## SEEDS[0]; the designed answer is checked on every seed of SEEDS with at least MARGIN between the binding input and the next.
## Cards name the body only as "Body A" and so on: a condition name would give the answer away, and no Elyse data is read.

# === CONSTANTS ===
const SEEDS: Array[int] = [401, 402, 403, 404, 405, 406, 407, 408]
const MARGIN: float = 0.15
const ANSWERS: Array[String] = ["food", "oxygen", "enzymes", "activity"]
const ANSWER_NAMES: Dictionary = {"food": "Food", "oxygen": "Oxygen", "enzymes": "Enzymes", "activity": "Activity"}
const ACTIVITY_NAMES: Dictionary = {"rest": "Rest", "walk": "Walk", "jog": "Jog"}
const BROKEN_DOWN_SHARE: float = 0.9
const CARDS: Array[Dictionary] = [
	{"id": "c1", "body": "Body A", "profile": "healthy", "activity": "rest", "meal": 1.0, "answer": "activity", "athlete": false},
	{"id": "c2", "body": "Body B", "profile": "healthy", "activity": "jog", "meal": 1.0, "answer": "oxygen", "athlete": false},
	{"id": "c3", "body": "Body C", "profile": "healthy", "activity": "walk", "meal": 0.5, "answer": "food", "athlete": false},
	{"id": "c4", "body": "Body D", "profile": "pancreas", "activity": "walk", "meal": 1.0, "answer": "enzymes", "athlete": false},
	{"id": "c5", "body": "Body E", "profile": "anemia", "activity": "jog", "meal": 1.0, "answer": "oxygen", "athlete": false},
	{"id": "c6", "body": "Body F", "profile": "athlete", "activity": "rest", "meal": 1.0, "answer": "activity", "athlete": true},
]
const NUDGES: Dictionary = {
	"oxygen": "Look at the oxygen number and the energy needed. Which is smaller?",
	"food": "Look at the food eaten and how much of it was broken down.",
	"enzymes": "Look at the food eaten and how much of it was broken down.",
	"activity": "Look at fuel and oxygen. Are both at least as big as the energy needed?",
}
const EXPLAIN: Dictionary = {
	"oxygen": "Oxygen is the smaller number, so it limits how much energy the cells release.",
	"food": "All the food that was eaten was broken down, and there was too little of it.",
	"enzymes": "Food was eaten, but not all of it was broken down, so fuel is short.",
	"activity": "Fuel and oxygen are both enough, so the energy the body is doing sets the release.",
}

# === VARIABLES ===
var athlete_allowed: bool = false
var index: int = 0
var picked: String = ""
var solved: bool = false


# === PUBLIC METHODS ===
func _init(p_athlete_allowed: bool = false) -> void:
	athlete_allowed = p_athlete_allowed


## The cards this session may show, in their fixed order (athlete cards only from Lesson 3.4).
func cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Dictionary in CARDS:
		if athlete_allowed or not bool(c["athlete"]):
			out.append(c)
	return out


func count() -> int:
	return cards().size()


func current() -> Dictionary:
	return cards()[index]


func is_last() -> bool:
	return index >= count() - 1


func finished() -> bool:
	return solved and is_last()


## The numbers of one card: EnergyBalance on SEEDS[0], plus the card's own wording.
func evidence(card: Dictionary) -> Dictionary:
	return EnergyBalance.evaluate(String(card["profile"]), SEEDS[0], String(card["activity"]), float(card["meal"]))


func pick(id: String) -> bool:
	if solved or not ANSWERS.has(id):
		return false
	picked = id
	return true


## Compares the picked answer with the card's designed answer. No penalty and no score: a wrong answer only nudges.
func check() -> Dictionary:
	if picked == "":
		return {"correct": false, "text": "Pick one of the four answers first."}
	var answer: String = String(current()["answer"])
	if picked == answer:
		solved = true
		return {"correct": true, "text": "Yes: %s. %s" % [ANSWER_NAMES[answer], EXPLAIN[answer]]}
	return {"correct": false, "text": "Not this time. %s" % NUDGES[answer]}


## Moves to the next card once this one is solved. False on the last card or when unsolved.
func next() -> bool:
	if not solved or is_last():
		return false
	index += 1
	picked = ""
	solved = false
	return true


func restart() -> void:
	index = 0
	picked = ""
	solved = false


## The numbers a card shows, rounded as the student reads them.
static func shown(ev: Dictionary) -> Dictionary:
	return {
		"need": roundi(float(ev["need"])), "fuel": roundi(float(ev["fuel"])), "oxygen": roundi(float(ev["oxygen"])),
		"release": roundi(float(ev["release"])), "eaten": roundi(float(ev["food_eaten"])),
		"broken_down": roundi(float(ev["food_broken_down"])), "in_blood": roundi(float(ev["fuel_in_blood"])),
	}


## The answer the shown numbers point to, using only what a card shows. The tests hold it equal to the designed answer.
static func decide(s: Dictionary) -> String:
	var fuel_ok: bool = int(s["fuel"]) >= int(s["need"])
	var oxygen_ok: bool = int(s["oxygen"]) >= int(s["need"])
	if fuel_ok and oxygen_ok:
		return "activity"
	if not oxygen_ok and int(s["oxygen"]) < int(s["fuel"]):
		return "oxygen"
	if float(s["broken_down"]) < float(s["eaten"]) * BROKEN_DOWN_SHARE:
		return "enzymes"
	return "food"


## What the shown numbers say, as yes/no facts: two cards with the same pattern must have the same answer.
static func pattern(s: Dictionary) -> String:
	var parts: Array[String] = [
		"fuel_ok" if int(s["fuel"]) >= int(s["need"]) else "fuel_short",
		"oxygen_ok" if int(s["oxygen"]) >= int(s["need"]) else "oxygen_short",
		"oxygen_smaller" if int(s["oxygen"]) < int(s["fuel"]) else "fuel_smaller",
		"all_broken_down" if float(s["broken_down"]) >= float(s["eaten"]) * BROKEN_DOWN_SHARE else "not_all_broken_down",
	]
	return ",".join(PackedStringArray(parts))


## Separation between the binding input and the next, as a share of the binding one, on one seed.
static func separation(ev: Dictionary) -> float:
	var need: float = float(ev["need"])
	var fuel: float = float(ev["fuel"])
	var oxygen: float = float(ev["oxygen"])
	match String(ev["limiter"]):
		"activity":
			return minf(fuel, oxygen) / need - 1.0
		"oxygen":
			return fuel / oxygen - 1.0
	return oxygen / fuel - 1.0
