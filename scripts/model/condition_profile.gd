class_name ConditionProfile
extends RefCounted
## One body profile (healthy, a condition, or a comparison-only case). Pure data from data/conditions.json.

const CONFIG_PATH: String = "res://data/conditions.json"

# === VARIABLES ===
var id: String = ""
var label: String = ""
var comparison_only: bool = false
var airway: float = 1.0
var rbc: float = 1.0
var circulation: float = 1.0
var insulin: float = 1.0
var enzyme_starch: float = 1.0
var enzyme_protein: float = 1.0


# === PUBLIC METHODS ===
static func load_config(path: String = CONFIG_PATH) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("ConditionProfile: cannot read %s" % path)
	return {}


static func from_config(config: Dictionary, p_id: String) -> ConditionProfile:
	var profiles: Dictionary = config.get("profiles", {})
	if not profiles.has(p_id):
		push_error("ConditionProfile: unknown profile %s" % p_id)
		return null
	var d: Dictionary = profiles[p_id]
	var p: ConditionProfile = ConditionProfile.new()
	p.id = p_id
	p.label = String(d.get("label", p_id))
	p.comparison_only = bool(d.get("comparison_only", false))
	p.airway = float(d.get("airway", 1.0))
	p.rbc = float(d.get("rbc", 1.0))
	p.circulation = float(d.get("circulation", 1.0))
	p.insulin = float(d.get("insulin", 1.0))
	p.enzyme_starch = float(d.get("enzyme_starch", 1.0))
	p.enzyme_protein = float(d.get("enzyme_protein", 1.0))
	return p
