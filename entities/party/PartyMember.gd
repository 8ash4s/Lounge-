## PartyMember.gd — CharacterBody3D for the two original friends + Third Friend.
## In exploration, they follow the player (PartyAI handles pathing).
## In combat, their turns are managed by CombatManager; the player chooses their actions.
##
## Each party member has:
##   - A character_id matching the StudentPool name ("Aiden", "Vesper", etc.)
##   - Their own personality-derived power branch (assigned at prologue end)
##   - A trust level that shifts based on player moral choices
##   - A set of 3 T1 abilities auto-assigned at their branch assignment
extends CharacterBody3D


# ── Exported ──────────────────────────────────────────────────────────────────
@export var character_id:   String = ""
@export var display_name:   String = ""
@export var power_branch:   String = ""   # assigned by PowerDeriver equivalent
@export var follow_distance: float = 2.5
@export var follow_speed:    float = 5.5


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var animator:     AnimationPlayer = $AnimationPlayer
@onready var ability_exec: Node            = $AbilityExecutor
@onready var nav_agent:    NavigationAgent3D = $NavigationAgent3D


# ── Stats ─────────────────────────────────────────────────────────────────────
var hp:         int   = 100
var max_hp:     int   = 100
var trust:      int   = 50     # 0–100; affects dialogue reactions and late-game choices
var abilities:  Array[String] = []


# ── Signals ───────────────────────────────────────────────────────────────────
signal trust_changed(member_id: String, new_trust: int)
signal member_defeated(member_id: String)


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	CombatManager.actor_defeated.connect(_on_actor_defeated)


# ── _physics_process (exploration follow) ─────────────────────────────────────
func _physics_process(delta: float) -> void:
	if CombatManager.in_combat:
		return
	_follow_leader(delta)
	move_and_slide()


func _follow_leader(delta: float) -> void:
	var leader: Node3D = get_tree().get_first_node_in_group("player")
	if leader == null:
		return
	var dist: float = global_position.distance_to(leader.global_position)
	if dist <= follow_distance:
		velocity = Vector3.ZERO
		if animator:
			animator.play("idle")
		return

	nav_agent.target_position = leader.global_position
	var next: Vector3 = nav_agent.get_next_path_position()
	var dir:  Vector3 = (next - global_position).normalized()
	velocity = dir * follow_speed
	if animator:
		animator.play("walk")


# ── Trust system ──────────────────────────────────────────────────────────────
## Shift trust in response to player moral choices.
## positive = gained faith; negative = lost faith.
func adjust_trust(amount: int) -> void:
	trust = clampi(trust + amount, 0, 100)
	trust_changed.emit(character_id, trust)


func get_trust_tier() -> String:
	if trust >= 75:
		return "loyal"
	if trust >= 40:
		return "neutral"
	return "strained"


# ── Combat ────────────────────────────────────────────────────────────────────
func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	if hp <= 0:
		member_defeated.emit(character_id)


func heal(amount: int) -> void:
	hp = mini(hp + amount, max_hp)


func _on_actor_defeated(actor_id: String) -> void:
	if actor_id == character_id:
		if animator:
			animator.play("defeat")
