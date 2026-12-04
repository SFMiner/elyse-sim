class_name RuleOutGrid
extends RefCounted
## The Lesson 2.7 rule-out grid: one row per possible condition plus an Elyse row, one column per lab measure.
## Each cell says whether that row's value matches the healthy band (the same one-sided rule as everywhere else).
## A condition row comes from that condition's own standard test. The grid NEVER rules a row out itself: the player
## toggles "ruled out" per condition. Built only from Elyse's lab numbers, which exist only through an open gate.

const CONDITIONS: Array[String] = ["diabetes", "anemia", "pancreas", "asthma"]

var lab: Dictionary = {}
var ruled_out: Dictionary = {}


func _init(p_lab: Dictionary = {}) -> void:
	lab = p_lab.duplicate()


## Row 0 is Elyse, then the four conditions. Each: {id, label, cells: [{measure, value, word}]}.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append(_row("elyse", "Elyse", lab))
	var runner: TrialRunner = CompareModel.runner()
	for id: String in CONDITIONS:
		var snap: Dictionary = runner.run_standard_test(id, CompareModel.SEEDS[0])
		out.append(_row(id, String(runner.profile(id).label), snap["measures"]))
	return out


func _row(id: String, label: String, values: Dictionary) -> Dictionary:
	var cells: Array[Dictionary] = []
	for m: String in CompareModel.MEASURES:
		var v: float = float(values.get(m, 0.0))
		cells.append({"measure": m, "value": roundi(v), "word": CompareModel.grid_word(m, v)})
	return {"id": id, "label": label, "cells": cells}


func row(id: String) -> Dictionary:
	for r: Dictionary in rows():
		if String(r["id"]) == id:
			return r
	return {}


## Player-toggled. Returns the new state.
func toggle_ruled_out(id: String) -> bool:
	if not CONDITIONS.has(id):
		return false
	ruled_out[id] = not bool(ruled_out.get(id, false))
	return bool(ruled_out[id])


func is_ruled_out(id: String) -> bool:
	return bool(ruled_out.get(id, false))


## The measures where a condition's row and Elyse's row give different yes/no answers.
func differs(id: String) -> Array[String]:
	var out: Array[String] = []
	var e: Array = row("elyse")["cells"]
	var c: Array = row(id).get("cells", [])
	for i: int in c.size():
		if String((e[i] as Dictionary)["word"]) != String((c[i] as Dictionary)["word"]):
			out.append(String((c[i] as Dictionary)["measure"]))
	return out


## A wrong commit: neutral, names where that condition's row and Elyse's row disagree, never the answer.
func wrong_text(id: String) -> String:
	var names: Array[String] = []
	for m: String in differs(id):
		names.append(String(CompareModel.MEASURE_NAMES[m]).to_lower())
	if names.is_empty():
		return "Not yet. Compare that row with Elyse's row again."
	return "Not yet. That row and Elyse's row disagree on: %s. Compare them, then try again." % ", ".join(PackedStringArray(names))
