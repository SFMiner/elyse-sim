class_name CellInputs
extends RefCounted
## Lesson 3.1 "remove an input" switches on a tissue cell. Energy is released only while glucose AND oxygen are
## both present; amino acids are not used for energy release. Carbon dioxide and water are made inside the cell
## only while energy is being released. Pure logic.

const INPUTS: Array[String] = ["glucose", "oxygen", "amino_acid"]
const NAMES: Dictionary = {"glucose": "Glucose", "oxygen": "Oxygen", "amino_acid": "Amino acids"}


static func all_on() -> Dictionary:
	return {"glucose": true, "oxygen": true, "amino_acid": true}


static func energy_release(inputs: Dictionary) -> bool:
	return bool(inputs["glucose"]) and bool(inputs["oxygen"])


static func energy_text(inputs: Dictionary) -> String:
	var no_glucose: bool = not bool(inputs["glucose"])
	var no_oxygen: bool = not bool(inputs["oxygen"])
	if no_glucose and no_oxygen:
		return "Energy release: none. Glucose and oxygen are off."
	if no_glucose:
		return "Energy release: none. Glucose is off."
	if no_oxygen:
		return "Energy release: none. Oxygen is off."
	if not bool(inputs["amino_acid"]):
		return "Energy release: unchanged. Amino acids are not used for energy release."
	return "Energy release: normal."
