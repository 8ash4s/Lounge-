## NPC.gd — Base class for all non-combat characters in the world.
## NPCs have a dialogue file ID, a faction, zone affinity, and optional shop.
## Interaction is triggered by the player's RayCast3D hitting this node.
extends CharacterBody3D


# ── Exported ──────────────────────────────────────────────────────────────────
@export var npc_id:        String = ""
@export var display_name:  String = ""
@export var dialogue_id:   String = ""    # res://resources/dialogue/<id>.json
@export var faction:       String = ""    # e.g. "ithicar_government", "revolution"
@export var shop_id:       String = ""    # empty = no shop
@export var zone:          String = ""


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var animator: AnimationPlayer = $AnimationPlayer


# ── State ─────────────────────────────────────────────────────────────────────
var _has_talked_today: bool = false


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	add_to_group("npc")
	TimeManager.day_changed.connect(_on_day_changed)


# ── Interaction entry point ────────────────────────────────────────────────────
## Called by Player._handle_interaction() when the player presses interact.
func interact(_player: Node) -> void:
	if DialogueManager.is_in_dialogue():
		return
	if not dialogue_id.is_empty():
		DialogueManager.start(dialogue_id)
	elif not shop_id.is_empty():
		# TODO Phase 12: open shop UI via signal.
		pass


# ── Day reset ─────────────────────────────────────────────────────────────────
func _on_day_changed(_day: int) -> void:
	_has_talked_today = false
