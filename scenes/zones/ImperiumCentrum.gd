## ImperiumCentrum.gd — Zone 9: The Capital. All power types. Story-gated.
## Only reachable when all 5 conquest cities are taken.
## Act 5. Final confrontation. The ending reads all consequence flags here.
extends ZoneBase

func _zone_ready() -> void:
zone_id = "imperium_centrum"
min_act  = GameState.ACT_CAPITAL

func _register_time_gates() -> void:
TimeManager.register_time_gate("capital_accessible", 60)

func _on_zone_entered() -> void:
# Verify all 5 cities are conquered before allowing entry.
var required: Array[String] = [
"conquest_volcanic_forge", "conquest_cavern_republic",
"conquest_plains_confederacy", "conquest_mountain_sept",
"conquest_aetherholm"
]
for q: String in required:
if not QuestManager.is_quest_done(q):
push_warning("ImperiumCentrum: not all cities conquered. Redirecting.")
SceneManager.travel_to("reverie")
return
