## Player.gd — CharacterBody3D controller for the silent protagonist.
## Handles 3rd-person movement, camera orbit, ability slot input, and
## interaction ray for NPC/object focus.  Phase 4 fleshes this out fully.
##
## The player does NOT have written dialogue lines.
## All personality expression goes through DialogueManager choice selections.
extends CharacterBody3D


# ── Exported ──────────────────────────────────────────────────────────────────
@export var move_speed:       float = 6.0
@export var sprint_multiplier: float = 1.7
@export var jump_velocity:    float = 5.0
@export var rotation_speed:   float = 8.0    # body turns to face move direction
@export var interact_range:   float = 3.0


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var camera_rig:      Node3D     = $CameraRig
@onready var camera:          Camera3D   = $CameraRig/Camera3D
@onready var animator:        AnimationPlayer = $AnimationPlayer
@onready var ability_exec:    Node       = $AbilityExecutor
@onready var interact_ray:    RayCast3D  = $InteractRay


# ── State ─────────────────────────────────────────────────────────────────────
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _sprint:  bool  = false
var _focused_interactable: Node = null

# Ability slots (filled from PlayerProfile.unlocked_abilities — Phase 6).
var ability_slots: Array[String] = ["", "", "", ""]   # 4 quick-slots


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	PlayerProfile.ability_unlocked.connect(_on_ability_unlocked)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ── _physics_process ──────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if DialogueManager.is_in_dialogue() or CombatManager.in_combat:
		velocity = Vector3.ZERO
		return

	_apply_gravity(delta)
	_handle_movement(delta)
	_handle_interaction()
	move_and_slide()


# ── Gravity ───────────────────────────────────────────────────────────────────
func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


# ── Movement ──────────────────────────────────────────────────────────────────
func _handle_movement(delta: float) -> void:
	_sprint = Input.is_action_pressed("sprint")
	var cam_basis: Basis = camera.global_transform.basis
	var flat_fwd:  Vector3 = -Vector3(cam_basis.z.x, 0, cam_basis.z.z).normalized()
	var flat_right: Vector3 = Vector3(cam_basis.x.x, 0, cam_basis.x.z).normalized()

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (flat_fwd * -input_dir.y + flat_right * input_dir.x).normalized()

	var speed: float = move_speed * (sprint_multiplier if _sprint else 1.0)

	if direction.length() > 0.1:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# Smoothly rotate body toward movement direction.
		var target_angle: float = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
		if animator:
			animator.play("run" if _sprint else "walk")
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		if animator:
			animator.play("idle")

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity


# ── Interaction ───────────────────────────────────────────────────────────────
func _handle_interaction() -> void:
	var hit: Object = interact_ray.get_collider() if interact_ray.is_colliding() else null
	_focused_interactable = hit if hit != null and hit.has_method("interact") else null

	if Input.is_action_just_pressed("interact") and _focused_interactable:
		_focused_interactable.interact(self)


# ── Input ─────────────────────────────────────────────────────────────────────
func _unhandled_input(event: InputEvent) -> void:
	# Camera orbit with mouse.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_rig.rotation.y -= event.relative.x * 0.003
		camera_rig.rotation.x = clampf(
			camera_rig.rotation.x - event.relative.y * 0.003, -0.5, 0.8
		)

	# Ability slots 1–4.
	for i: int in range(4):
		if Input.is_action_just_pressed("ability_%d" % (i + 1)):
			_use_ability_slot(i)

	if Input.is_action_just_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _use_ability_slot(slot: int) -> void:
	var ability_id: String = ability_slots[slot]
	if ability_id.is_empty():
		return
	var target: Node3D = _focused_interactable as Node3D
	ability_exec.execute(ability_id, target)


# ── Signals ───────────────────────────────────────────────────────────────────
func _on_ability_unlocked(ability_id: String) -> void:
	# Auto-fill first empty slot.
	for i: int in range(ability_slots.size()):
		if ability_slots[i].is_empty():
			ability_slots[i] = ability_id
			break
