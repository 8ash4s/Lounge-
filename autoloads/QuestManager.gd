## QuestManager.gd — Autoload
## Tracks all quests (main + side) and bridges into the moral consequence flag system.
##
## QUEST LIFECYCLE:
##   start_quest → add_objective(s) → advance_objective (auto-completes when all done)
##   OR fail_quest to mark it failed.
##
## CONSEQUENCE BRIDGE:
##   When a quest completes or a key objective resolves, call
##   set_consequence(flag, value) here — it proxies to PlayerProfile so the
##   ending system only needs to read PlayerProfile.consequence_flags.
##
## QUEST STATE SHAPE (per active quest entry):
##   {
##     "objectives": {
##       obj_id: { "progress": int, "required": int, "done": bool }
##     },
##     "stage":    int,        # narrative stage within the quest
##     "metadata": Dictionary  # freeform per-quest data (NPC ids, choices made, etc.)
##   }
##
## SIGNALS OUT → Quest log UI, world marker system, dialogue triggers.
## DEPENDS ON  → PlayerProfile (consequence flags).
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal quest_started(quest_id: String)
signal quest_completed(quest_id: String)
signal quest_failed(quest_id: String)
signal objective_updated(quest_id: String, obj_id: String, progress: int, required: int)
signal quest_stage_advanced(quest_id: String, stage: int)


# ── Quest state ───────────────────────────────────────────────────────────────
var active_quests:    Dictionary    = {}
var completed_quests: Array[String] = []
var failed_quests:    Array[String] = []


# ── Starting a quest ──────────────────────────────────────────────────────────
func start_quest(quest_id: String) -> void:
	if is_quest_active(quest_id) or is_quest_done(quest_id):
		push_warning("QuestManager: quest '%s' already started or completed." % quest_id)
		return
	active_quests[quest_id] = {
		"objectives": {},
		"stage":      0,
		"metadata":   {},
	}
	quest_started.emit(quest_id)


# ── Adding objectives ─────────────────────────────────────────────────────────
func add_objective(quest_id: String, obj_id: String, required: int = 1) -> void:
	if not is_quest_active(quest_id):
		push_error("QuestManager.add_objective: quest '%s' is not active." % quest_id)
		return
	active_quests[quest_id]["objectives"][obj_id] = {
		"progress": 0,
		"required": required,
		"done":     false,
	}


# ── Advancing objectives ──────────────────────────────────────────────────────
func advance_objective(quest_id: String, obj_id: String, amount: int = 1) -> void:
	if not is_quest_active(quest_id):
		return
	var objs: Dictionary = active_quests[quest_id]["objectives"]
	if not obj_id in objs:
		push_error("QuestManager: objective '%s' not found in quest '%s'." % [obj_id, quest_id])
		return
	var obj: Dictionary = objs[obj_id]
	if obj["done"]:
		return
	obj["progress"] = mini(obj["progress"] + amount, obj["required"])
	if obj["progress"] >= obj["required"]:
		obj["done"] = true
	objective_updated.emit(quest_id, obj_id, obj["progress"], obj["required"])
	_check_auto_complete(quest_id)


## Force-complete a single objective (e.g., dialogue triggers it directly).
func complete_objective(quest_id: String, obj_id: String) -> void:
	advance_objective(quest_id, obj_id, 9999)


# ── Stage advancement ──────────────────────────────────────────────────────────
func advance_stage(quest_id: String) -> void:
	if not is_quest_active(quest_id):
		return
	active_quests[quest_id]["stage"] += 1
	quest_stage_advanced.emit(quest_id, active_quests[quest_id]["stage"])


func get_stage(quest_id: String) -> int:
	if not is_quest_active(quest_id):
		return -1
	return active_quests[quest_id].get("stage", 0)


# ── Metadata (freeform per-quest storage) ─────────────────────────────────────
func set_quest_meta(quest_id: String, key: String, value: Variant) -> void:
	if not is_quest_active(quest_id):
		return
	active_quests[quest_id]["metadata"][key] = value


func get_quest_meta(quest_id: String, key: String, default: Variant = null) -> Variant:
	if not is_quest_active(quest_id):
		return default
	return active_quests[quest_id]["metadata"].get(key, default)


# ── Auto-complete check ────────────────────────────────────────────────────────
func _check_auto_complete(quest_id: String) -> void:
	var objs: Dictionary = active_quests[quest_id]["objectives"]
	if objs.is_empty():
		return   # don't auto-complete quests with no objectives registered yet
	for obj_id: String in objs:
		if not objs[obj_id]["done"]:
			return
	complete_quest(quest_id)


# ── Completing / failing ──────────────────────────────────────────────────────
func complete_quest(quest_id: String) -> void:
	if not is_quest_active(quest_id):
		return
	active_quests.erase(quest_id)
	completed_quests.append(quest_id)
	quest_completed.emit(quest_id)


func fail_quest(quest_id: String) -> void:
	if not is_quest_active(quest_id):
		return
	active_quests.erase(quest_id)
	failed_quests.append(quest_id)
	quest_failed.emit(quest_id)


# ── Consequence bridge ────────────────────────────────────────────────────────
## Proxy to PlayerProfile so quest scripts don't need to import PlayerProfile.
## Use this whenever a dilemma resolution should set a moral flag.
func set_consequence(flag_name: String, value: String) -> void:
	PlayerProfile.set_flag(flag_name, value)


# ── Status helpers ────────────────────────────────────────────────────────────
func is_quest_active(quest_id: String) -> bool:
	return quest_id in active_quests


func is_quest_done(quest_id: String) -> bool:
	return quest_id in completed_quests


func is_quest_failed(quest_id: String) -> bool:
	return quest_id in failed_quests


func is_objective_done(quest_id: String, obj_id: String) -> bool:
	if not is_quest_active(quest_id):
		return false
	return active_quests[quest_id]["objectives"].get(obj_id, {}).get("done", false)


# ── Serialization ─────────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {
		"active_quests":    active_quests.duplicate(true),
		"completed_quests": completed_quests.duplicate(),
		"failed_quests":    failed_quests.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	active_quests    = data.get("active_quests",    {})
	completed_quests = data.get("completed_quests", [])
	failed_quests    = data.get("failed_quests",    [])
