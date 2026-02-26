## MountainSept.gd — Zone 7: Theocratic isolationist. Physical/Ferro + Geo.
## Dilemma D5 — monks knew the prophecy and did nothing.
## Materials: high_grade_alloy, ancient_machine_part.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "mountain_sept"
min_act  = GameState.ACT_REVOLUTION
auto_start_quests = ["conquest_mountain_sept"]
