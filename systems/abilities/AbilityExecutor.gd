## AbilityExecutor.gd
## Attached to each combatant (Player, PartyMember, Enemy).
## Loads Ability resources by ID, manages individual cooldowns,
## spawns VFX, and emits effects for CombatManager to process.
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal ability_used(ability_id: String, target: Node3D)
signal cooldown_expired(ability_id: String)
signal moral_weight_triggered(ability_id: String, weight: String)


# ── State ─────────────────────────────────────────────────────────────────────
var _cooldowns: Dictionary = {}   # ability_id → remaining seconds


func _process(delta: float) -> void:
	for id: String in _cooldowns.keys():
		_cooldowns[id] -= delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
			cooldown_expired.emit(id)


# ── Execute ───────────────────────────────────────────────────────────────────
## Attempts to use an ability. Returns false if on cooldown or not unlocked.
func execute(ability_id: String, target: Node3D) -> bool:
	if is_on_cooldown(ability_id):
		return false
	if not PlayerProfile.has_ability(ability_id):
		return false

	var ab: Ability = _load_ability(ability_id)
	if ab == null:
		push_error("AbilityExecutor: could not load ability '%s'." % ability_id)
		return false

	_cooldowns[ability_id] = ab.cooldown
	_spawn_vfx(ab)

	if ab.moral_weight in ["HIGH", "EXTREME"]:
		moral_weight_triggered.emit(ability_id, ab.moral_weight)

	ability_used.emit(ability_id, target)
	return true


func is_on_cooldown(ability_id: String) -> bool:
	return ability_id in _cooldowns


func get_cooldown_remaining(ability_id: String) -> float:
	return _cooldowns.get(ability_id, 0.0)


# ── Helpers ───────────────────────────────────────────────────────────────────
func _load_ability(ability_id: String) -> Ability:
	var branch: String = PlayerProfile.power_branch.to_lower().replace("/", "_").replace(" ", "_")
	var path: String = "res://resources/abilities/%s/%s.tres" % [branch, ability_id]
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _spawn_vfx(ab: Ability) -> void:
	if ab.vfx_scene_path.is_empty():
		return
	if not ResourceLoader.exists(ab.vfx_scene_path):
		return
	var vfx: Node = load(ab.vfx_scene_path).instantiate()
	get_tree().current_scene.add_child(vfx)
	# Phase 11 will position VFX on the target properly.
