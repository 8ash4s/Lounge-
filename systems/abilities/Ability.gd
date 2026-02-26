## Ability.gd — base Resource for every ability in the game.
## Stored as .tres files under res://resources/abilities/<branch>/<id>.tres
## Phase 5 fleshes out VFX, animation references, and effect calculations.
## Phase 6 wires these into CombatManager.
class_name Ability
extends Resource


# ── Identity ──────────────────────────────────────────────────────────────────
@export var ability_id:   String = ""   # e.g. "tk_t1_object_pull" — matches filename
@export var display_name: String = ""   # e.g. "Object Pull"
@export var description:  String = ""
@export var icon_path:    String = ""   # res://assets/icons/<id>.png


# ── Classification ────────────────────────────────────────────────────────────
@export_enum("CHI", "PHYSICAL", "SPECIAL")
var category:    String = "CHI"

@export var branch:      String = ""   # e.g. "Telekinesis"
@export var tier:        int    = 1    # 1 | 2 | 3 | 4
@export var moral_weight: String = ""  # "" | "HIGH" | "EXTREME"  (★ flagged abilities)


# ── Cost ──────────────────────────────────────────────────────────────────────
@export var gold_cost:      int = 0    # gold to unlock in skill tree
@export var time_gate_days: int = 0    # min game_days before purchasable
@export var requires_t2_count: int = 0 # T2 abilities needed before this unlocks (T3+)


# ── Targeting ─────────────────────────────────────────────────────────────────
@export_enum("self", "ally", "enemy", "all_enemies", "all_allies", "area")
var target_type: String = "enemy"

@export var range_units: float = 10.0  # Godot world units


# ── Effect values (Phase 6 fills these per ability) ───────────────────────────
@export var base_damage:   int   = 0
@export var base_heal:     int   = 0
@export var base_duration: float = 0.0   # seconds (for persistent effects)
@export var cooldown:      float = 2.0   # seconds between uses


# ── VFX / Audio (Phase 11 fills these) ────────────────────────────────────────
@export var vfx_scene_path: String = ""   # res://scenes/vfx/<id>.tscn
@export var sfx_path:       String = ""   # res://assets/audio/sfx/<id>.ogg


# ── Unlock check helper ───────────────────────────────────────────────────────
## Returns true if the player currently meets all requirements to purchase this ability.
func is_purchasable() -> bool:
	if PlayerProfile.has_ability(ability_id):
		return false
	if PlayerProfile.gold < gold_cost:
		return false
	if not TimeManager.is_time_gate_open("ability_" + ability_id):
		return false
	if tier >= 3 and PlayerProfile.get_tier_count(2) < requires_t2_count:
		return false
	return true
