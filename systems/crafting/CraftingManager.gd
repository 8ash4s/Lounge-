## CraftingManager.gd
## Lightweight recipe system.  Recipes are Godot Resources (.tres).
## All crafting costs materials from EconomyManager.
## The output of crafting is always an ability unlock or stat upgrade — not items.
## (Item shops handle consumables; crafting produces the boy's ultimate power components.)
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal recipe_registered(recipe_id: String)
signal craft_succeeded(recipe_id: String, output_id: String)
signal craft_failed(recipe_id: String, reason: String)


# ── Recipe registry ────────────────────────────────────────────────────────────
# recipe_id → CraftingRecipe resource
var _registry: Dictionary = {}


# ── Register ──────────────────────────────────────────────────────────────────
func register_recipe(recipe: CraftingRecipe) -> void:
	if recipe.recipe_id in _registry:
		return
	_registry[recipe.recipe_id] = recipe
	recipe_registered.emit(recipe.recipe_id)


func register_all_from_path(dir_path: String = "res://resources/crafting/") -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".tres"):
			var r: CraftingRecipe = load(dir_path + file_name)
			if r != null:
				register_recipe(r)
		file_name = dir.get_next()
	dir.list_dir_end()


# ── Craft ─────────────────────────────────────────────────────────────────────
func try_craft(recipe_id: String) -> void:
	if not recipe_id in _registry:
		craft_failed.emit(recipe_id, "Recipe not found.")
		return

	var recipe: CraftingRecipe = _registry[recipe_id]

	if not EconomyManager.has_materials(recipe.material_costs):
		craft_failed.emit(recipe_id, "Missing materials.")
		return

	if not recipe.output_ability_id.is_empty() and PlayerProfile.has_ability(recipe.output_ability_id):
		craft_failed.emit(recipe_id, "Ability already unlocked.")
		return

	EconomyManager.consume_recipe(recipe.material_costs)

	if not recipe.output_ability_id.is_empty():
		PlayerProfile.unlock_ability(recipe.output_ability_id)

	craft_succeeded.emit(recipe_id, recipe.output_ability_id)


# ── Queries ───────────────────────────────────────────────────────────────────
func get_all_recipes() -> Array:
	return _registry.values()


func can_craft(recipe_id: String) -> bool:
	if not recipe_id in _registry:
		return false
	var recipe: CraftingRecipe = _registry[recipe_id]
	return EconomyManager.has_materials(recipe.material_costs)
