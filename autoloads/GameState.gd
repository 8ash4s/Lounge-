## GameState.gd — Autoload
## Tracks the current act, active zone, and the locked dual-path flag.
## All other systems read from this node; none write to it except via its methods.
##
## SIGNALS OUT → any system that cares about act/zone/path changes.
## DEPENDS ON  → PlayerProfile (to sync path_flag on lock).
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal act_changed(act: int)
signal zone_changed(zone: String)
signal path_locked(path: String)


# ── Act constants ──────────────────────────────────────────────────────────────
const ACT_PROLOGUE:    int = 0   # Human World school
const ACT_ITHICAR:     int = 1   # Dungeon of Ithicar
const ACT_VALLEY:      int = 2   # Valley of Passage
const ACT_FOREST:      int = 3   # Réverie — truth revealed
const ACT_REVOLUTION:  int = 4   # Five cities + dual objectives
const ACT_CAPITAL:     int = 5   # Imperium Centrum — final confrontation


# ── Zone string constants ──────────────────────────────────────────────────────
const ZONE_SCHOOL:   String = "prologue_school"
const ZONE_ITHICAR:  String = "dungeon_of_ithicar"
const ZONE_VALLEY:   String = "valley_of_passage"
const ZONE_FOREST:   String = "reverie"
const ZONE_FORGE:    String = "volcanic_forge"
const ZONE_CAVERN:   String = "cavern_republic"
const ZONE_PLAINS:   String = "plains_confederacy"
const ZONE_SEPT:     String = "mountain_sept"
const ZONE_COURT:    String = "aetherholm"
const ZONE_CAPITAL:  String = "imperium_centrum"


# ── State ─────────────────────────────────────────────────────────────────────
var current_act:   int    = ACT_PROLOGUE
var current_zone:  String = ZONE_SCHOOL
var path_flag:     String = ""       # "democratic" | "authoritarian" — set once at prologue lunch
var game_started:  bool   = false
var is_loading:    bool   = false    # true while a zone transition is in progress


# ── Act ───────────────────────────────────────────────────────────────────────
func set_act(act: int) -> void:
	if act == current_act:
		return
	current_act = act
	act_changed.emit(current_act)


# ── Zone ──────────────────────────────────────────────────────────────────────
func set_zone(zone: String) -> void:
	if zone == current_zone:
		return
	current_zone = zone
	zone_changed.emit(current_zone)


# ── Path lock (called once at prologue lunch — the YES/NO to the dwarf) ───────
func lock_path(chosen_path: String) -> void:
	if path_flag != "":
		push_warning(
			"GameState: path already locked to '%s'; ignoring '%s'." \
			% [path_flag, chosen_path]
		)
		return
	assert(
		chosen_path in ["democratic", "authoritarian"],
		"GameState.lock_path: value must be 'democratic' or 'authoritarian'."
	)
	path_flag = chosen_path
	# Sync to PlayerProfile so the power system can read it during branch assignment.
	PlayerProfile.path = chosen_path
	path_locked.emit(path_flag)


# ── Serialization ─────────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {
		"current_act":  current_act,
		"current_zone": current_zone,
		"path_flag":    path_flag,
		"game_started": game_started,
	}


func deserialize(data: Dictionary) -> void:
	current_act  = data.get("current_act",  ACT_PROLOGUE)
	current_zone = data.get("current_zone", ZONE_SCHOOL)
	path_flag    = data.get("path_flag",    "")
	game_started = data.get("game_started", false)
