## QuestResource.gd — Resource
## Data-only definition for a quest.  QuestManager tracks runtime state;
## this resource defines static quest metadata: name, objectives, rewards, flags.
class_name QuestResource
extends Resource


@export_enum("main", "side", "dilemma")
var quest_type: String = "main"

@export var quest_id:    String = ""
@export var title:       String = ""
@export var description: String = ""

## Ordered list of objective IDs registered in QuestManager on quest start.
## { "obj_id": required_count }
@export var objectives: Dictionary = {}

## Act that must be active before this quest can be started.
@export var min_act: int = 0

## Gold reward on completion.
@export var gold_reward: int = 0

## Consequence flag set on completion (QuestManager.set_consequence).
@export var completion_flag:       String = ""
@export var completion_flag_value: String = ""

## Dilemma-specific: alternative flags for different resolution choices.
## Dictionary{ "choice_key": { "flag": value } }
@export var dilemma_outcomes: Dictionary = {}
