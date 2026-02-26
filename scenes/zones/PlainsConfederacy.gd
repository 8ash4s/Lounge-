## PlainsConfederacy.gd — Zone 6: Capitalist oligarchy. Special/Photo + CHI/Reality.
## Dilemma D4 — the merchants who fund both sides.
## Materials: prismatic_compound, refined_light_metal.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "plains_confederacy"
min_act  = GameState.ACT_REVOLUTION
auto_start_quests = ["conquest_plains_confederacy"]
