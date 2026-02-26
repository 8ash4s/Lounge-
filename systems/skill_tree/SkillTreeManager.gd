## SkillTreeManager.gd
## Governs ability unlocking through the gold + time-gate system.
## The player browses their branch's 25-ability tree; this system validates
## and commits purchases.  No XP — Pillar 3 (Mastery over Maxing).
##
## The skill tree data for each branch lives in:
##   res://resources/abilities/<branch>/<id>.tres
## SkillTreeManager loads and caches these.
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal purchase_succeeded(ability_id: String)
signal purchase_failed(ability_id: String, reason: String)
signal tree_loaded(branch: String, abilities: Array)


# ── Cache ─────────────────────────────────────────────────────────────────────
var _cached_abilities: Array[Ability] = []
var _loaded_branch:    String         = ""


# ── Load ──────────────────────────────────────────────────────────────────────
## Load the Ability resources for the player's branch. Call once after branch is assigned.
func load_branch() -> void:
	var branch: String = PlayerProfile.power_branch
	if branch.is_empty():
		push_error("SkillTreeManager: no branch assigned to player yet.")
		return
	if branch == _loaded_branch:
		return

	var dir_name: String = branch.to_lower().replace("/", "_").replace(" ", "_")
	var dir_path: String = "res://resources/abilities/%s/" % dir_name
	_cached_abilities.clear()

	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_warning("SkillTreeManager: no ability folder for branch '%s' yet." % branch)
		tree_loaded.emit(branch, [])
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres"):
			var ab: Ability = load(dir_path + file_name)
			if ab != null:
				_cached_abilities.append(ab)
		file_name = dir.get_next()
	dir.list_dir_end()

	_loaded_branch = branch
	tree_loaded.emit(branch, _cached_abilities)


# ── Purchase ──────────────────────────────────────────────────────────────────
## Attempt to purchase an ability by ID.
## Validates: player doesn't already have it, can afford gold, time gate open,
##            T2 pre-requisite count met (for T3+), T3 complete for T4.
func try_purchase(ability_id: String) -> void:
	var ab: Ability = _find_ability(ability_id)
	if ab == null:
		purchase_failed.emit(ability_id, "Ability not found in branch.")
		return

	if PlayerProfile.has_ability(ability_id):
		purchase_failed.emit(ability_id, "Already unlocked.")
		return

	if PlayerProfile.gold < ab.gold_cost:
		purchase_failed.emit(
			ability_id,
			"Need %d gold (have %d)." % [ab.gold_cost, PlayerProfile.gold]
		)
		return

	if not TimeManager.is_time_gate_open("ability_" + ability_id):
		var days_left: int = TimeManager.days_until_gate("ability_" + ability_id)
		purchase_failed.emit(ability_id, "%d more day(s) required." % days_left)
		return

	if ab.tier == 3 and PlayerProfile.get_tier_count(2) < ab.requires_t2_count:
		purchase_failed.emit(
			ability_id,
			"Need %d T2 abilities first." % ab.requires_t2_count
		)
		return

	if ab.tier == 4 and PlayerProfile.get_tier_count(3) < 9:
		purchase_failed.emit(ability_id, "Must complete all T3 abilities first.")
		return

	PlayerProfile.spend_gold(ab.gold_cost)
	PlayerProfile.unlock_ability(ability_id)
	purchase_succeeded.emit(ability_id)


# ── Queries ───────────────────────────────────────────────────────────────────
func get_abilities_by_tier(tier: int) -> Array[Ability]:
	var result: Array[Ability] = []
	for ab: Ability in _cached_abilities:
		if ab.tier == tier:
			result.append(ab)
	return result


func _find_ability(ability_id: String) -> Ability:
	for ab: Ability in _cached_abilities:
		if ab.ability_id == ability_id:
			return ab
	return null
