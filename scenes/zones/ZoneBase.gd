## ZoneBase.gd — base script for every zone scene.
## Each zone scene's root node extends this.
## Handles:
##   - Zone registration with GameState on enter
##   - Time gate registrations specific to this zone
##   - Background music handoff (Phase 16)
##   - Quest auto-start triggers on zone enter
## Override _zone_ready() and _on_zone_entered() in each zone script.
extends Node3D


# ── Override in each zone ──────────────────────────────────────────────────────
@export var zone_id:       String = ""
@export var zone_bgm_path: String = ""   # res://assets/audio/bgm/<zone>.ogg
@export var min_act:       int    = 0    # zone is inaccessible below this act

## Quest IDs to auto-start when entering this zone for the first time.
@export var auto_start_quests: Array[String] = []


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	if GameState.current_act < min_act:
		push_warning("ZoneBase: entered '%s' below minimum act %d." % [zone_id, min_act])

	_register_time_gates()
	_auto_start_zone_quests()
	_zone_ready()


## Override to register zone-specific time gates with TimeManager.
func _register_time_gates() -> void:
	pass


## Override for zone-specific setup (spawn enemies, configure weather, etc.)
func _zone_ready() -> void:
	pass


## Override for events that fire every time the player enters (not just first).
func _on_zone_entered() -> void:
	pass


# ── Auto quests ───────────────────────────────────────────────────────────────
func _auto_start_zone_quests() -> void:
	for quest_id: String in auto_start_quests:
		if not QuestManager.is_quest_active(quest_id) and not QuestManager.is_quest_done(quest_id):
			QuestManager.start_quest(quest_id)


# ── Spawn helpers (call from _zone_ready) ─────────────────────────────────────
func get_spawn_point(tag: String = "default") -> Marker3D:
	for node: Node in get_children():
		if node is Marker3D and node.name.to_lower().contains(tag.to_lower()):
			return node
	return null
