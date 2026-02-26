## PowerDeriver.gd
## Reads finalized personality scores from PlayerProfile and assigns
## the player's power category + branch.  Called once, post-prologue.
## Auto-unlocks the first 2 T1 abilities for the assigned branch.
##
## Category rules (from Section 8):
##   CHI      → Intellectual is dominant
##   PHYSICAL → Energy + Independence dominant
##   SPECIAL  → Creativity + low Social dominant
##
## Branch rules:
##   CHI → Telepathy, Telekinesis, Carbon/Combustion, Reality Warping
##   PHYSICAL → Geokinesis, Ferrokinesis, Biokinesis
##   SPECIAL → Photokinesis, Gravitokinesis, Chrono-Adjacent
extends Node


# ── First T1 abilities per branch (matched to .tres IDs, Phase 5+) ─────────
const _BRANCH_T1: Dictionary = {
	"Telepathy":         ["tel_t1_surface_read",    "tel_t1_whisper_send"],
	"Telekinesis":       ["tk_t1_object_pull",       "tk_t1_force_push"],
	"Carbon/Combustion": ["cc_t1_spark",             "cc_t1_carbon_coat"],
	"Reality Warping":   ["rw_t1_set_dressing",      "rw_t1_reframe"],
	"Geokinesis":        ["geo_t1_rock_raise",        "geo_t1_tremor"],
	"Ferrokinesis":      ["fer_t1_metal_draw",        "fer_t1_blade_coat"],
	"Biokinesis":        ["bio_t1_mend",              "bio_t1_fortify"],
	"Photokinesis":      ["photo_t1_flashburst",      "photo_t1_shadow_step"],
	"Gravitokinesis":    ["grav_t1_gravity_flip",     "grav_t1_weight_sense"],
	"Chrono-Adjacent":   ["chron_t1_slow_perception", "chron_t1_echo_read"],
}


# ── Derive ─────────────────────────────────────────────────────────────────────
## Called by the prologue scene after PrologueScorer.finalize().
## Reads PlayerProfile.personality, assigns category + branch, unlocks T1s.
func derive() -> void:
	var p: Dictionary = PlayerProfile.personality

	var category: String = _derive_category(p)
	var branch:   String = _derive_branch(category, p)

	PlayerProfile.assign_branch(category, branch)
	_unlock_starting_abilities(branch)


func _derive_category(p: Dictionary) -> String:
	var intel:  int = p.get("intellectual", 0)
	var energy: int = p.get("energy",       0)
	var indep:  int = p.get("independence", 0)
	var creat:  int = p.get("creativity",   0)
	var social: int = p.get("social",       0)

	# CHI wins if intellectual is the single highest axis.
	if intel >= energy and intel >= creat and intel >= indep:
		return "CHI"

	# PHYSICAL: energy + independence together dominate.
	if (energy + indep) >= (creat + social) and (energy + indep) >= (intel * 2):
		return "PHYSICAL"

	# SPECIAL: creativity is high AND social is relatively low.
	if creat >= intel and creat >= energy:
		return "SPECIAL"

	# Fallback.
	return "CHI"


func _derive_branch(category: String, p: Dictionary) -> String:
	var intel:  int = p.get("intellectual", 0)
	var empath: int = p.get("empathy",      0)
	var indep:  int = p.get("independence", 0)
	var energy: int = p.get("energy",       0)
	var creat:  int = p.get("creativity",   0)
	var social: int = p.get("social",       0)
	var auth:   int = p.get("authority",    0)

	match category:
		"CHI":
			if intel >= 60 and empath >= 60:
				return "Telepathy"
			if intel >= 60 and empath < 40:
				return "Telekinesis"
			if indep >= 60 and energy >= 60:
				return "Carbon/Combustion"
			return "Reality Warping"

		"PHYSICAL":
			if auth >= 60:
				return "Ferrokinesis"
			if empath >= 60:
				return "Biokinesis"
			return "Geokinesis"

		"SPECIAL":
			if social >= 60:
				return "Photokinesis"
			if social < 40:
				return "Gravitokinesis"
			return "Chrono-Adjacent"

	return "Telekinesis"   # safe fallback


func _unlock_starting_abilities(branch: String) -> void:
	var starters: Array = _BRANCH_T1.get(branch, [])
	for ab_id: String in starters:
		PlayerProfile.unlock_ability(ab_id)
