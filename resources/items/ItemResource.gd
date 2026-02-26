## ItemResource.gd — Resource
## Represents a consumable or material item stored in EconomyManager.materials.
## Consumables are used in combat/exploration; materials feed crafting recipes.
class_name ItemResource
extends Resource


@export_enum("material", "consumable", "key_item")
var item_type: String = "material"

@export var item_id:      String = ""
@export var display_name: String = ""
@export var description:  String = ""
@export var icon_path:    String = ""
@export var stack_max:    int    = 99

## Gold value when sold at a shop.
@export var sell_price: int = 5

## If consumable: effect when used in/out of combat.
## Phase 12 wires these to actual stats.
@export var heal_amount:   int = 0
@export var buff_id:       String = ""   # references a buff .tres
@export var buff_duration: float  = 0.0

## Zone(s) where this material drops.
@export var source_zones: Array[String] = []
