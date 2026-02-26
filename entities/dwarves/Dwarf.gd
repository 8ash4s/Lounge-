## Dwarf.gd — The dwarf companion.
## He is visible ONLY to the boy (handled by visibility layer — layer 2,
## camera renders layer 1+2 for player POV, other cameras only layer 1).
## He has NO combat powers.  He functions as:
##   - Moral mirror: remembers every consequence flag, can quote them back
##   - Storage/inventory interface (opens EconomyManager material view)
##   - Inter-world communication hub (Phase 9 story events)
##   - Dialogue trigger for story beats
## His true motivation (was placed deliberately) is revealed in Act 3.
extends CharacterBody3D


# ── Exported ──────────────────────────────────────────────────────────────────
@export var follow_offset: Vector3 = Vector3(1.2, 0, 0.8)   # stays to boy's right
@export var follow_speed:  float   = 5.0
@export var memory_dialogue_id: String = "dwarf_memory"     # reflects moral flags


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var animator:   AnimationPlayer   = $AnimationPlayer
@onready var nav_agent:  NavigationAgent3D = $NavigationAgent3D


# ── State ─────────────────────────────────────────────────────────────────────
var _truth_revealed: bool = false   # flipped true in Act 3 when the lie is exposed


# ── Signals ───────────────────────────────────────────────────────────────────
signal truth_revealed


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	# The dwarf is on visual layer 2 — invisible to NPCs' cameras.
	set_layer_mask_value(1, false)
	set_layer_mask_value(2, true)
	add_to_group("dwarf")
	GameState.act_changed.connect(_on_act_changed)


# ── _physics_process ──────────────────────────────────────────────────────────
func _physics_process(_delta: float) -> void:
	_follow_player(_delta)
	move_and_slide()


func _follow_player(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var target_pos: Vector3 = player.global_position + player.basis * follow_offset
	nav_agent.target_position = target_pos
	var dist: float = global_position.distance_to(target_pos)
	if dist < 0.4:
		velocity = Vector3.ZERO
		if animator:
			animator.play("idle")
		return
	var next: Vector3 = nav_agent.get_next_path_position()
	velocity = (next - global_position).normalized() * follow_speed
	if animator:
		animator.play("walk")


# ── Interaction (player presses interact near dwarf) ─────────────────────────
func interact(_player: Node) -> void:
	# Build a contextual dialogue based on current consequence flags.
	var dialogue: String = memory_dialogue_id

	# In Act 3+ if truth not yet revealed, use the reveal dialogue.
	if GameState.current_act >= GameState.ACT_FOREST and not _truth_revealed:
		dialogue = "dwarf_truth_reveal"
	elif GameState.current_act >= GameState.ACT_FOREST:
		dialogue = "dwarf_post_truth"

	DialogueManager.start(dialogue)


# ── Moral mirror ──────────────────────────────────────────────────────────────
## Returns a list of consequence flag summaries the dwarf "remembers."
## Used by dialogue JSON via a placeholder variable %dwarf_memory%.
func get_memory_summary() -> String:
	var flags: Dictionary = PlayerProfile.consequence_flags
	if flags.is_empty():
		return "You have not yet done anything I need to remember."
	var lines: Array[String] = []
	for key: String in flags:
		lines.append("  • %s → %s" % [key.replace("_", " "), flags[key].replace("_", " ")])
	return "\n".join(lines)


# ── Storage interface ─────────────────────────────────────────────────────────
func open_storage() -> void:
	# TODO Phase 12: emit a signal that opens the material storage UI.
	pass


# ── Act-gated truth ───────────────────────────────────────────────────────────
func _on_act_changed(act: int) -> void:
	if act == GameState.ACT_FOREST and not _truth_revealed:
		_truth_revealed = true
		truth_revealed.emit()
		# The dwarf's lie is automatically logged as a consequence flag
		# only if the player confronts him (handled in dialogue outcome).
