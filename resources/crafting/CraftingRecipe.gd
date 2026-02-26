## CraftingRecipe.gd — Resource
## Defines one crafting recipe: a set of required materials → an ability unlock.
## The five ultimate-power recipes each require two materials from a specific city.
class_name CraftingRecipe
extends Resource


@export var recipe_id:          String     = ""   # unique ID, matches filename
@export var display_name:       String     = ""
@export var description:        String     = ""

## Materials required: { "material_id": amount }
@export var material_costs:     Dictionary = {}

## The ability unlocked upon successful craft (references an ability .tres ID).
@export var output_ability_id:  String     = ""

## Which zone/city this recipe belongs to (cosmetic + for filtering in UI).
@export var source_zone:        String     = ""
