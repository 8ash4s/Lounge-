## Aetherholm.gd — Zone 8: Floating aristocratic court. Special/Gravity + Chrono.
## Dilemma D6 — the elite were ignorant, not cruel.
## Materials: gravitite_ore, spatial_resonance_crystal.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "aetherholm"
min_act  = GameState.ACT_REVOLUTION
auto_start_quests = ["conquest_aetherholm"]
