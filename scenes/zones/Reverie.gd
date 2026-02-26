## Reverie.gd — Zone 3: The Mythical Forest. Bioluminescent, sentient.
## Act 3.  The truth is revealed here: Gap Beings, dwarf's lie, prophecy.
## Revolutionary hub established.  Moral dilemma: reveal or protect the forest.
extends ZoneBase

var _truth_revealed: bool = false

func _zone_ready() -> void:
zone_id = "reverie"
min_act  = GameState.ACT_FOREST

func _on_zone_entered() -> void:
if not _truth_revealed:
_truth_revealed = true
GameState.act_changed.emit(GameState.ACT_FOREST)
