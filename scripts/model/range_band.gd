class_name RangeBand
extends RefCounted
## A healthy range for one measure, built from several seeded trials (or fixed from data).
## "Matches healthy?" is one-sided: value >= low * match_tolerance_low. classify() also reports "above".

# === VARIABLES ===
var low: float = 0.0
var high: float = 0.0
var tolerance_low: float = 0.85
var tolerance_above: float = 1.15


# === PUBLIC METHODS ===
static func from_values(values: Array[float], p_tolerance_low: float, p_tolerance_above: float) -> RangeBand:
	var band: RangeBand = RangeBand.new()
	band.tolerance_low = p_tolerance_low
	band.tolerance_above = p_tolerance_above
	if values.is_empty():
		return band
	band.low = values[0]
	band.high = values[0]
	for v: float in values:
		band.low = minf(band.low, v)
		band.high = maxf(band.high, v)
	return band


static func from_range(p_low: float, p_high: float, p_tolerance_low: float, p_tolerance_above: float) -> RangeBand:
	var band: RangeBand = RangeBand.new()
	band.low = p_low
	band.high = p_high
	band.tolerance_low = p_tolerance_low
	band.tolerance_above = p_tolerance_above
	return band


func cutoff() -> float:
	return low * tolerance_low


func matches(value: float) -> bool:
	return value >= cutoff()


## "below" (does not match healthy), "within" (matches, not clearly higher) or "above".
func classify(value: float) -> String:
	if value < cutoff():
		return "below"
	if value > high * tolerance_above:
		return "above"
	return "within"
