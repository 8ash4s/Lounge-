## EconomyManager.gd — Autoload
## Manages crafting materials inventory and shop catalogues.
## Gold itself lives on PlayerProfile (single source of truth for player wealth).
## EconomyManager wraps the gold spend/gain calls so shops go through one system.
##
## MATERIAL IDs must match the filenames of .tres resources under
## res://resources/items/ — e.g. "rare_forge_mineral", "prismatic_compound".
##
## SHOP CATALOGUES are registered at zone load time; each is a Dictionary:
##   { "item_id": gold_price, ... }
##
## SIGNALS OUT → crafting UI, shop UI, HUD material tracker.
## DEPENDS ON  → PlayerProfile (gold), resources/items/*.tres (Phase 12).
extends Node


# ── Signals ───────────────────────────────────────────────────────────────────
signal material_added(material_id: String, amount: int, new_total: int)
signal material_spent(material_id: String, amount: int, new_total: int)
signal purchase_succeeded(shop_id: String, item_id: String, gold_spent: int)
signal transaction_failed(reason: String)


# ── Material inventory ────────────────────────────────────────────────────────
# Keys: material_id strings.  Values: integer quantities (always ≥ 0).
# Zone-specific materials (from Section 6 city dilemmas):
#   Volcanic Forge → "rare_forge_mineral", "ignite_compound"
#   Cavern Republic → "crystal_resonance_core", "psychic_amplifier"
#   Plains Confederacy → "prismatic_compound", "refined_light_metal"
#   Mountain Sept → "high_grade_alloy", "ancient_machine_part"
#   Aetherholm → "gravitite_ore", "spatial_resonance_crystal"
var materials: Dictionary = {}


# ── Shop catalogues ───────────────────────────────────────────────────────────
# shop_id (String) → Dictionary{ item_id: price }
var _shop_catalogues: Dictionary = {}


# ── Material management ───────────────────────────────────────────────────────
func add_material(material_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	materials[material_id] = materials.get(material_id, 0) + amount
	material_added.emit(material_id, amount, materials[material_id])


## Returns false if the player does not have enough, emitting transaction_failed.
func spend_material(material_id: String, amount: int = 1) -> bool:
	var current: int = materials.get(material_id, 0)
	if current < amount:
		transaction_failed.emit(
			"Need %d×%s but only have %d." % [amount, material_id, current]
		)
		return false
	materials[material_id] -= amount
	if materials[material_id] <= 0:
		materials.erase(material_id)
	material_spent.emit(material_id, amount, materials.get(material_id, 0))
	return true


func get_material_count(material_id: String) -> int:
	return materials.get(material_id, 0)


## Check whether all materials in a recipe Dictionary are available.
## recipe format: { "material_id": required_amount, ... }
func has_materials(recipe: Dictionary) -> bool:
	for mat_id: String in recipe:
		if get_material_count(mat_id) < recipe[mat_id]:
			return false
	return true


## Deduct all materials in a recipe at once.  Returns false if any are missing.
func consume_recipe(recipe: Dictionary) -> bool:
	if not has_materials(recipe):
		transaction_failed.emit("Missing materials for recipe.")
		return false
	for mat_id: String in recipe:
		spend_material(mat_id, recipe[mat_id])
	return true


# ── Shop management ───────────────────────────────────────────────────────────
## Register a shop's catalogue when its zone loads.
func register_shop(shop_id: String, catalogue: Dictionary) -> void:
	_shop_catalogues[shop_id] = catalogue


func get_shop_catalogue(shop_id: String) -> Dictionary:
	return _shop_catalogues.get(shop_id, {})


## Attempt a purchase: validates item exists in shop, deducts gold via PlayerProfile.
## Returns true on success. On failure emits transaction_failed with a reason.
func buy_item(shop_id: String, item_id: String) -> bool:
	var catalogue: Dictionary = _shop_catalogues.get(shop_id, {})
	if not item_id in catalogue:
		transaction_failed.emit(
			"Item '%s' not in shop '%s'." % [item_id, shop_id]
		)
		return false
	var price: int = catalogue[item_id]
	if not PlayerProfile.spend_gold(price):
		transaction_failed.emit(
			"Not enough gold for '%s' (cost %d, have %d)." \
			% [item_id, price, PlayerProfile.gold]
		)
		return false
	purchase_succeeded.emit(shop_id, item_id, price)
	return true


## Sell a material for gold. Price is set by the shop's sell list (optional).
## If sell_price is 0 or not provided, uses a flat default.
func sell_material(material_id: String, amount: int = 1, sell_price: int = 5) -> bool:
	if not spend_material(material_id, amount):
		return false
	PlayerProfile.add_gold(sell_price * amount)
	return true


# ── Serialization ─────────────────────────────────────────────────────────────
func serialize() -> Dictionary:
	return {
		"materials": materials.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	materials = data.get("materials", {})
