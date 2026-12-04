class_name Journal
extends RefCounted
## About 30 generated day-tiles per journal, all inside the healthy-teen band, with a fixed mean for sleep.

const DAYS: int = 30

var sleep_hours: Array[float] = []
var starch: Array[int] = []
var protein: Array[int] = []


func generate(seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	sleep_hours.clear()
	starch.clear()
	protein.clear()
	# Sleep: pairs around 9 h so the mean is exactly 9 and every night is inside 8 to 10 h.
	for i: int in range(DAYS / 2):
		var d: float = snappedf(rng.randf_range(0.0, 1.0), 0.25)
		sleep_hours.append(9.0 + d)
		sleep_hours.append(9.0 - d)
	_shuffle(sleep_hours, rng)
	for i: int in range(DAYS):
		starch.append(rng.randi_range(6, 8))
		protein.append(rng.randi_range(2, 4))


func _shuffle(arr: Array[float], rng: RandomNumberGenerator) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: float = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func mean_sleep() -> float:
	var s: float = 0.0
	for v: float in sleep_hours:
		s += v
	return s / maxf(1.0, float(sleep_hours.size()))


func days() -> int:
	return sleep_hours.size()
