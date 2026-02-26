## DungeonOfIthicar.gd — Zone 1: Gothic dungeon academy.
## Act 1. Power education. First moral dilemma (suppressed student).
## T1 third ability unlocked here before leaving.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "dungeon_of_ithicar"
min_act  = GameState.ACT_ITHICAR

func _register_time_gates() -> void:
TimeManager.register_time_gate("ithicar_3rd_ability", 3)

func _on_zone_entered() -> void:
# Unlock third T1 ability when the player reaches the exit area.
# Triggered by an Area3D in the scene named "ExitGate".
var gate: Node = find_child("ExitGate", true, false)
if gate and gate is Area3D:
gate.body_entered.connect(_on_exit_gate_reached)

func _on_exit_gate_reached(body: Node) -> void:
if body.is_in_group("player") and TimeManager.is_time_gate_open("ithicar_3rd_ability"):
var branch: String = PlayerProfile.power_branch
# Third T1 ability ID convention: <prefix>_t1_<third_name>
# PowerDeriver handles actual id — we just signal SkillTreeManager.
SkillTreeManager.load_branch()
