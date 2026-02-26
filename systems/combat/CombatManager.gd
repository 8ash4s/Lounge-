## CombatManager.gd — manages active combat encounters.
## Handles turn-order, ability slot queuing, enemy waves, and combat end conditions.
## Communicates only through signals — no direct references to Player or Enemy nodes.
##
## FLOW: encounter_started → (loop: turn_started → ability_executed → turn_ended)
##       → encounter_ended(won | fled | wiped)
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal encounter_started(enemy_ids: Array[String])
signal turn_started(actor_id: String)
signal ability_queued(actor_id: String, ability_id: String, target_id: String)
signal ability_executed(actor_id: String, ability_id: String)
signal actor_defeated(actor_id: String)
signal encounter_ended(result: String)   # "won" | "fled" | "wiped"


# ── State ─────────────────────────────────────────────────────────────────────
var in_combat:       bool   = false
var current_actor:   String = ""
var _turn_queue:     Array[String] = []
var _combatants:     Dictionary    = {}   # id → { hp, max_hp, speed, is_player_side }
var _queued_ability: String        = ""
var _queued_target:  String        = ""


# ── Enter / exit ──────────────────────────────────────────────────────────────
func start_encounter(enemies: Array[String]) -> void:
	if in_combat:
		return
	in_combat = true
	_combatants.clear()
	_turn_queue.clear()

	# Register player party.
	for member: String in PlayerProfile.party_members:
		_combatants[member] = { "hp": 100, "max_hp": 100, "speed": 10, "is_player_side": true }

	# Register enemies with stub stats.
	for enemy_id: String in enemies:
		_combatants[enemy_id] = { "hp": 80, "max_hp": 80, "speed": 8, "is_player_side": false }

	_build_turn_queue()
	encounter_started.emit(enemies)
	_next_turn()


func end_encounter(result: String) -> void:
	in_combat = false
	_turn_queue.clear()
	_combatants.clear()
	encounter_ended.emit(result)


# ── Turn loop ──────────────────────────────────────────────────────────────────
func _build_turn_queue() -> void:
	var ids: Array = _combatants.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return _combatants[a]["speed"] > _combatants[b]["speed"]
	)
	_turn_queue = ids


func _next_turn() -> void:
	if not in_combat:
		return

	# Check win/loss.
	if _all_defeated(false):   # all enemies defeated
		end_encounter("won")
		return
	if _all_defeated(true):    # all players defeated
		end_encounter("wiped")
		return

	# Advance turn queue.
	if _turn_queue.is_empty():
		_build_turn_queue()

	current_actor = _turn_queue.pop_front()
	# Skip defeated actors.
	if not current_actor in _combatants:
		_next_turn()
		return

	turn_started.emit(current_actor)

	# Enemy AI: auto-select a basic attack.
	if not _combatants[current_actor]["is_player_side"]:
		var targets: Array = _get_alive_side(true)
		if not targets.is_empty():
			queue_ability(current_actor, "basic_attack", targets[0])
			execute_queued_ability()


# ── Ability queuing (player-side; called by UI) ───────────────────────────────
func queue_ability(actor_id: String, ability_id: String, target_id: String) -> void:
	_queued_ability = ability_id
	_queued_target  = target_id
	ability_queued.emit(actor_id, ability_id, target_id)


func execute_queued_ability() -> void:
	if _queued_ability.is_empty():
		return
	var ability_id: String = _queued_ability
	var target_id:  String = _queued_target
	_queued_ability = ""
	_queued_target  = ""

	# Damage stub — Phase 6 replaces this with actual Ability resource logic.
	var damage: int = 15
	_apply_damage(target_id, damage)
	ability_executed.emit(current_actor, ability_id)
	_next_turn()


func flee_encounter() -> void:
	end_encounter("fled")


# ── Damage / defeat ───────────────────────────────────────────────────────────
func _apply_damage(target_id: String, amount: int) -> void:
	if not target_id in _combatants:
		return
	_combatants[target_id]["hp"] = maxi(0, _combatants[target_id]["hp"] - amount)
	if _combatants[target_id]["hp"] <= 0:
		_combatants.erase(target_id)
		actor_defeated.emit(target_id)


func get_hp(actor_id: String) -> int:
	return _combatants.get(actor_id, {}).get("hp", 0)


func get_max_hp(actor_id: String) -> int:
	return _combatants.get(actor_id, {}).get("max_hp", 1)


func _all_defeated(player_side: bool) -> bool:
	for id: String in _combatants:
		if _combatants[id]["is_player_side"] == player_side:
			return false
	return true


func _get_alive_side(player_side: bool) -> Array:
	var result: Array = []
	for id: String in _combatants:
		if _combatants[id]["is_player_side"] == player_side:
			result.append(id)
	return result
