class_name ActivityModel
extends RefCounted
## State of the Lesson 3.1 Rest / Jog view: which activity, whose body, and what the cells take in.
## Pure logic, no nodes. The trial is one fixed seeded standard test (SEED), so a replay is reproducible.
## The gauges follow uptake (= energy release, EnergyBalance), as GDD 3.1 words it. Heart and breath read the same
## value because glucose and oxygen are used in a fixed 1:6 pairing; each has its own words.

# === CONSTANTS ===
const SEED: int = 201
const ACTIVITIES: Array[String] = ["rest", "jog"]
const ACTIVITY_NAMES: Dictionary = {"rest": "Rest", "jog": "Jog"}
const SOURCES: Array[String] = ["elyse", "healthy", "diabetes", "anemia", "pancreas", "asthma", "athlete"]
const SOURCE_NAMES: Dictionary = {
	"elyse": "Elyse", "healthy": "Healthy", "diabetes": "Diabetes", "anemia": "Anemia",
	"pancreas": "Pancreas injury", "asthma": "Asthma", "athlete": "Athlete",
}
const HEART_WORDS: Array[String] = ["resting", "quicker", "fast"]
const BREATH_WORDS: Array[String] = ["slow", "deeper", "fast"]
const NOTE: String = "Heart and breath rise and fall with how much the cells take in."
const RECORD_TEXT: String = "Showing: Elyse's record at diagnosis (before treatment)."
const NEUTRAL_TEXT: String = "Showing: Elyse."

# === VARIABLES ===
var activity: String = "rest"
var source: String = "elyse"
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


func select_activity(id: String) -> bool:
	if not ACTIVITIES.has(id):
		return false
	activity = id
	return true


func select_source(id: String) -> bool:
	if not available_sources().has(id):
		return false
	source = id
	return true


## The ZoomNav entry for the chosen source: Elyse-bound, or a labelled what-if profile.
func entry() -> Dictionary:
	if source == "elyse":
		return {"mode": "elyse"}
	return {"mode": "hypothetical", "profile": source}


## `resolved` is ZoomNav.resolve(entry(), ...): {profile, hypothetical}. Returns EnergyBalance's evaluation plus the gauges.
func evaluate(resolved: Dictionary) -> Dictionary:
	var profile: String = String(resolved["profile"])
	var hyp: bool = bool(resolved["hypothetical"])
	var ev: Dictionary = EnergyBalance.evaluate(profile, SEED, activity)
	var level: float = gauge_level(float(ev["release"]))
	ev["gauge"] = level
	ev["heart_word"] = word_for(level, HEART_WORDS)
	ev["breath_word"] = word_for(level, BREATH_WORDS)
	ev["hypothetical"] = hyp
	ev["record"] = (not hyp) and profile != "healthy"
	ev["who"] = who_text(ev)
	ev["status"] = status_text(ev)
	return ev


## 0 to 1: the release as a share of the largest need (Jog).
static func gauge_level(release: float) -> float:
	var cfg: Dictionary = EnergyBalance.config()
	var full: float = float(cfg["need_walk"]) * float((cfg["factors"] as Dictionary)["jog"])
	return clampf(release / full, 0.0, 1.0)


static func word_for(level: float, words: Array[String]) -> String:
	if level < 0.35:
		return words[0]
	if level < 0.65:
		return words[1]
	return words[2]


static func status_text(ev: Dictionary) -> String:
	return "Energy release: %d of %d needed (%d%%)." % [roundi(float(ev["release"])), roundi(float(ev["need"])), roundi(float(ev["fraction"]) * 100.0)]


static func who_text(ev: Dictionary) -> String:
	if bool(ev["hypothetical"]):
		var label: String = String(SOURCE_NAMES.get(String(ev["profile"]), String(ev["profile"])))
		return "Hypothetical: %s (a what-if body, not Elyse)." % label
	if bool(ev["record"]):
		return RECORD_TEXT
	return NEUTRAL_TEXT
