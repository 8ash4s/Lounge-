## Enemy.gd — Base class for all hostile combatants.
## Phase 6 adds full stats, loot tables, and ability sets per enemy type.
## Enemy types are data-driven: each enemy .tscn sets @export vars.
extends CharacterBody3D


# ── Exported ──────────────────────────────────────────────────────────────────
@export var enemy_id:      String = ""
@export var display_name:  String = ""
@export var max_hp:        int    = 80
@export var speed:         int    = 8       # combat turn order
@export var move_speed:    float  = 3.5
@export var gold_drop:     int    = 10
@export var power_type:    String = ""      # "CHI" | "PHYSICAL" | "SPECIAL"
@export var abilities:     Array[String] = ["basic_attack"]
@export var aggro_range:   float  = 8.0
@export var patrol_radius: float  = 5.0


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var animator:   AnimationPlayer  = $AnimationPlayer
@onready var nav_agent:  NavigationAgent3D = $NavigationAgent3D
@onready var aggro_area: Area3D           = $AggroArea


# ── State ─────────────────────────────────────────────────────────────────────
var hp:             int   = max_hp
var _target:        Node3D = null
var _patrol_origin: Vector3


# ── Signals ───────────────────────────────────────────────────────────────────
signal enemy_defeated(enemy_id: String, gold: int)


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	hp = max_hp
	_patrol_origin = global_position
	add_to_group("enemy")
	aggro_area.body_entered.connect(_on_body_entered_aggro)
	CombatManager.encounter_ended.connect(_on_encounter_ended)


# ── _physics_process (exploration patrol/chase) ────────────────────────────────
func _physics_process(delta: float) -> void:
	if CombatManager.in_combat:
		velocity = Vector3.ZERO
		return

	if _target:
		_chase(delta)
	else:
		_patrol(delta)
	move_and_slide()


func _chase(delta: float) -> void:
	nav_agent.target_position = _target.global_position
	var dist: float = global_position.distance_to(_target.global_position)
	if dist < 1.5:
		# Trigger combat encounter.
		var enemy_ids: Array[String] = [enemy_id]
		# Gather nearby enemies in same group for a multi-enemy encounter.
		for body: Node in aggro_area.get_overlapping_bodies():
			if body.is_in_group("enemy") and body != self:
				enemy_ids.append(body.enemy_id)
		CombatManager.start_encounter(enemy_ids)
		return
	var next: Vector3 = nav_agent.get_next_path_position()
	velocity = (next - global_position).normalized() * move_speed


func _patrol(_delta: float) -> void:
	# Simple oscillation back and forth around patrol_origin — Phase 6 replaces.
	pass


# ── Damage / defeat ───────────────────────────────────────────────────────────
func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)
	if hp <= 0:
		_die()


func _die() -> void:
	PlayerProfile.add_gold(gold_drop)
	enemy_defeated.emit(enemy_id, gold_drop)
	if animator:
		animator.play("defeat")
	# Defer removal so signals can propagate.
	await get_tree().create_timer(1.2).timeout
	queue_free()


# ── Aggro ─────────────────────────────────────────────────────────────────────
func _on_body_entered_aggro(body: Node) -> void:
	if body.is_in_group("player"):
		_target = body as Node3D


func _on_encounter_ended(_result: String) -> void:
	_target = null
