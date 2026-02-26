## ValleyOfPassage.gd — Zone 2: Xenoblade-scale rolling plains, Act 2.
## First open-world zone.  T2 skill tree opens here.
## Party dynamics begin to fracture under pressure.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "valley_of_passage"
min_act  = GameState.ACT_VALLEY

func _register_time_gates() -> void:
TimeManager.register_time_gate("t2_tree_open", 10)

func _on_zone_entered() -> void:
if TimeManager.is_time_gate_open("t2_tree_open"):
SkillTreeManager.load_branch()
