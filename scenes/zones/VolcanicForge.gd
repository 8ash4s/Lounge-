## VolcanicForge.gd — Zone 4: Authoritarian militarist city. CHI/Combustion + Physical/Geo.
## Dilemma D1 — foundry workers. Materials: rare_forge_mineral, ignite_compound.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "volcanic_forge"
min_act  = GameState.ACT_REVOLUTION
auto_start_quests = ["conquest_volcanic_forge"]
