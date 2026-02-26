## PlayerProfile.gd — Autoload
## Single source of truth for everything that belongs to the player:
##   • 7 personality axis scores (filled silently during the prologue)
##   • Assigned power category + branch (set by PowerDeriver — Phase 3)
##   • Locked dual path ("democratic" | "authoritarian")
##   • Unlocked abilities array  (ability IDs matching .tres resource names)
##   • Gold economy
##   • Moral consequence flags
##   • Active party roster (max 4: Boy + 2 original friends + Third Friend)
##
## SIGNALS OUT → SkillTree UI, ability system, economy UI, moral system.
## WRITTEN BY  → PrologueScorer, PowerDeriver, combat system, dialogue system.
## NEVER reads other Autoloads directly (GameState writes to .path externally).
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal personality_score_changed(axis: String, new_value: int)
signal branch_assigned(category: String, branch: String)
signal ability_unlocked(ability_id: String)
signal gold_changed(new_total: int)
signal flag_set(flag_name: String, value: String)
signal party_changed(roster: Array[String])


# ── Personality Axes ───────────────────────────────────────────────────────────
# Scored invisibly during the prologue. Never displayed to the player.
# Range: 0–100 per axis.
var personality: Dictionary = {
	"intellectual": 0,   # class questions answered correctly
	"empathy":      0,   # warmth / support in dialogue choices
	"social":       0,   # number + quality of student interactions
	"independence": 0,   # solo vs. group approaches
	"energy":       0,   # assertiveness and activity level
	"creativity":   0,   # unusual / lateral dialogue choices
	"authority":    0,   # directive / commanding tone choices
}


# ── Power Identity ─────────────────────────────────────────────────────────────
# Assigned once by PowerDeriver.gd at end of prologue. Locked for entire game.
var power_category: String = ""   # "CHI" | "PHYSICAL" | "SPECIAL"
var power_branch:   String = ""   # e.g. "Telekinesis", "Biokinesis"

# Path modifier applied to T4 Mastery abilities.
# Written by GameState.lock_path() at prologue lunch.
var path: String = ""             # "democratic" | "authoritarian"


# ── Abilities ──────────────────────────────────────────────────────────────────
# Stores ability IDs that match .tres filenames under res://resources/abilities/.
# Order reflects unlock order — first two are always auto-assigned T1s.
var unlocked_abilities: Array[String] = []


# ── Economy ───────────────────────────────────────────────────────────────────
var gold: int = 0


# ── Moral Consequence Flags ────────────────────────────────────────────────────
# Named string keys → specific string values.
# Read by the ending system; NEVER summed into a karma score.
# Examples:
#   "foundry_workers"     → "freed" | "used" | "ignored"
#   "dwarf_lie"           → "forgiven" | "severed" | "used_against_him"
#   "final_path"          → "honored" | "betrayed"
var consequence_flags: Dictionary = {}


# ── Party Roster ───────────────────────────────────────────────────────────────
# Character IDs in the active party.  Max 4 slots:
#   index 0 → the Boy (always present — never removed)
#   index 1 → first original friend  (entered Ithicar)
#   index 2 → second original friend (entered Ithicar)
#   index 3 → the Third Friend        (mid-Act 2+)
const PARTY_MAX: int = 4
var party_members: Array[String] = []   # populated during prologue + Act 2 pickup


# ── Personality Scoring ────────────────────────────────────────────────────────
func add_personality_score(axis: String, amount: int) -> void:
	if not axis in personality:
		push_error("PlayerProfile: unknown personality axis '%s'." % axis)
		return
	personality[axis] = clampi(personality[axis] + amount, 0, 100)
	personality_score_changed.emit(axis, personality[axis])


func get_personality(axis: String) -> int:
	return personality.get(axis, 0)


## Returns the single highest-scoring axis name (first alphabetically on tie).
func get_dominant_axis() -> String:
	var best_key:  String = ""
	var best_val:  int    = -1
	for key: String in personality:
		if personality[key] > best_val:
			best_val = personality[key]
			best_key = key
	return best_key


# ── Branch Assignment ─────────────────────────────────────────────────────────
## Called once by PowerDeriver.  Fires branch_assigned signal for VFX / UI setup.
func assign_branch(category: String, branch: String) -> void:
	assert(power_category == "", "PlayerProfile: branch already assigned — cannot reassign.")
	power_category = category
	power_branch   = branch
	branch_assigned.emit(category, branch)


# ── Abilities ──────────────────────────────────────────────────────────────────
func unlock_ability(ability_id: String) -> void:
	if ability_id in unlocked_abilities:
		return
	unlocked_abilities.append(ability_id)
	ability_unlocked.emit(ability_id)


func has_ability(ability_id: String) -> bool:
	return ability_id in unlocked_abilities


func get_tier_count(tier: int) -> int:
	# Count how many currently-unlocked abilities belong to a given tier.
	# Requires ability IDs to encode tier: e.g. "tk_t1_object_pull"
	var count: int = 0
	var tier_token: String = "_t%d_" % tier
	for id: String in unlocked_abilities:
		if tier_token in id:
			count += 1
	return count


# ── Economy ───────────────────────────────────────────────────────────────────
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)


## Returns false and emits no signal if funds are insufficient.
func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


# ── Consequence Flags ─────────────────────────────────────────────────────────
func set_flag(flag_name: String, value: String) -> void:
	consequence_flags[flag_name] = value
	flag_set.emit(flag_name, value)


func get_flag(flag_name: String, default: String = "") -> String:
	return consequence_flags.get(flag_name, default)


func has_flag(flag_name: String) -> bool:
	return flag_name in consequence_flags


# ── Party ─────────────────────────────────────────────────────────────────────
func add_party_member(character_id: String) -> bool:
	if party_members.size() >= PARTY_MAX:
		push_warning("PlayerProfile: party full — cannot add '%s'." % character_id)
		return false
	if character_id in party_members:
		return false
	party_members.append(character_id)
	party_changed.emit(party_members)
	return true


func remove_party_member(character_id: String) -> void:
	if character_id == "boy":
		push_error("PlayerProfile: cannot remove the protagonist from the party.")
		return
	party_members.erase(character_id)
	party_changed.emit(party_members)


func is_in_party(character_id: String) -> bool:
	return character_id in party_members


# ── Serialization ─────────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {
		"personality":        personality.duplicate(),
		"power_category":     power_category,
		"power_branch":       power_branch,
		"path":               path,
		"unlocked_abilities": unlocked_abilities.duplicate(),
		"gold":               gold,
		"consequence_flags":  consequence_flags.duplicate(),
		"party_members":      party_members.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	var saved_personality: Dictionary = data.get("personality", {})
	for axis: String in personality:
		if axis in saved_personality:
			personality[axis] = saved_personality[axis]
	power_category     = data.get("power_category",     "")
	power_branch       = data.get("power_branch",       "")
	path               = data.get("path",               "")
	unlocked_abilities = data.get("unlocked_abilities", [])
	gold               = data.get("gold",               0)
	consequence_flags  = data.get("consequence_flags",  {})
	party_members      = data.get("party_members",      [])
