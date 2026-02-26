## PrologueSchool.gd — Zone 0: Human World high school.
## Hosts PrologueScorer and PowerDeriver nodes.
## Every classroom event, hallway interaction, and lunch scene happens here.
## This is the only zone outside Ithicar; music is mundane, no power VFX.
extends ZoneBase

@onready var scorer:   Node = $PrologueScorer
@onready var deriver:  Node = $PowerDeriver
@onready var dwarf_marker: Marker3D = $LunchTable_DwarfSpawn

var _scorer_instance: Node
var _deriver_instance: Node

func _zone_ready() -> void:
zone_id = "prologue_school"
_scorer_instance  = load("res://systems/personality/PrologueScorer.gd").new()
_deriver_instance = load("res://systems/personality/PowerDeriver.gd").new()
add_child(_scorer_instance)
add_child(_deriver_instance)
_scorer_instance.prologue_finalized.connect(_on_prologue_done)

func _on_prologue_done(friend_one: String, friend_two: String) -> void:
_deriver_instance.derive()
# Transition to Ithicar after a short beat.
await get_tree().create_timer(2.0).timeout
SceneManager.travel_to("dungeon_of_ithicar")
