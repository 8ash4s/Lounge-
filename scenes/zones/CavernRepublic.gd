## CavernRepublic.gd — Zone 5: Surveillance democracy. CHI/Telepathy + TK.
## Dilemma D3 — dismantle surveillance the citizens chose.
## Materials: crystal_resonance_core, psychic_amplifier.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "cavern_republic"
min_act  = GameState.ACT_REVOLUTION
auto_start_quests = ["conquest_cavern_republic"]
