class_name BottleneckMap
extends RefCounted
## Where the first below-healthy pathway segment is shown. Pure data and rules; the views draw it.
## A segment comes from TrialRunner.first_below_segments(). Only a clicked measure that is itself below healthy
## marks anything, so a healthy test marks nothing.

const MEASURE_MOLECULE: Dictionary = {"glucose_cells": "glucose", "aa_cells": "aa", "o2_cells": "o2", "o2_breath": "o2"}

## The measure whose first low point opens a profile's view at Lesson 2.3 (before any numbers are on screen).
const PRIMARY_MEASURE: Dictionary = {"asthma": "o2_breath", "anemia": "o2_cells", "diabetes": "glucose_cells", "pancreas": "aa_cells"}

## stage -> where it is drawn. `regions` are the map regions of that module (empty: the whole view).
const SEGMENTS: Dictionary = {
	"digestion": {"view": "digestive", "regions": ["pancreas"], "label": "breaking the food down (the enzymes)"},
	"delivery": {"view": "circulatory", "regions": [], "label": "delivery by the blood"},
	"carried": {"view": "circulatory", "regions": [], "label": "oxygen carried by the blood"},
	"airway": {"view": "respiratory", "regions": ["bronchioles"], "label": "air reaching the lungs"},
	"cells": {"view": "membrane", "regions": [], "label": "getting into the cells"},
}


## {} when nothing should be marked, else {view, regions, label, text, stage, molecule}.
static func for_measure(measure: String, below: Dictionary, mismatched: Array[String]) -> Dictionary:
	if not MEASURE_MOLECULE.has(measure) or not mismatched.has(measure):
		return {}
	var molecule: String = String(MEASURE_MOLECULE[measure])
	var stage: String = String(below.get(molecule, ""))
	if stage == "" or not SEGMENTS.has(stage):
		return {}
	var seg: Dictionary = SEGMENTS[stage]
	return {
		"view": String(seg["view"]),
		"regions": (seg["regions"] as Array).duplicate(),
		"label": String(seg["label"]),
		"text": "Narrowest point: %s." % String(seg["label"]),
		"stage": stage,
		"molecule": molecule,
	}
