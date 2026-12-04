class_name PlaybackDriver
extends RefCounted
## Turns real elapsed time into model ticks. Speed changes how fast ticks arrive, never how many are
## needed: the model always sees the same ticks in the same order. Integer microseconds avoid float drift.

# === VARIABLES ===
var model: PhysiologyModel = null
var speed_pct: int = 100
var _sim_us_x100: int = 0  # simulated microseconds times 100, so a speed percent never loses a remainder


# === PUBLIC METHODS ===
func _init(p_model: PhysiologyModel = null) -> void:
	model = p_model


## Advance by real_us microseconds of wall time (speed 100 = 1x). Returns ticks run.
func advance(real_us: int) -> int:
	_sim_us_x100 += real_us * speed_pct
	var tick_x100: int = int(model.config["tick_ms"]) * 1000 * 100
	var n: int = 0
	while _sim_us_x100 >= tick_x100 and not model.is_done():
		_sim_us_x100 -= tick_x100
		model.step()
		n += 1
	return n
