## SceneManager.gd — Autoload
## Handles all zone transitions with a fade-to-black.
## Zones are instanced into ZoneContainer (set by Main.gd via set_zone_container).
## This keeps persistent UI (HUD, DialogueBox, PauseMenu) alive across zone changes.
extends Node


const ZONE_SCENES: Dictionary = {
	"prologue_school":    "res://scenes/zones/prologue_school.tscn",
	"dungeon_of_ithicar": "res://scenes/zones/dungeon_of_ithicar.tscn",
	"valley_of_passage":  "res://scenes/zones/valley_of_passage.tscn",
	"reverie":            "res://scenes/zones/reverie.tscn",
	"volcanic_forge":     "res://scenes/zones/volcanic_forge.tscn",
	"cavern_republic":    "res://scenes/zones/cavern_republic.tscn",
	"plains_confederacy": "res://scenes/zones/plains_confederacy.tscn",
	"mountain_sept":      "res://scenes/zones/mountain_sept.tscn",
	"aetherholm":         "res://scenes/zones/aetherholm.tscn",
	"imperium_centrum":   "res://scenes/zones/imperium_centrum.tscn",
}


# ── Signals ───────────────────────────────────────────────────────────────────
signal zone_load_started(zone_id: String)
signal zone_load_completed(zone_id: String)


# ── Runtime references (given by Main.gd) ─────────────────────────────────────
var _zone_container: Node      = null
var _fade:           ColorRect = null


## Called once by Main.gd after it is ready.
func set_zone_container(container: Node, fade_rect: ColorRect) -> void:
	_zone_container = container
	_fade           = fade_rect
	# Start fully faded; Main.gd fades in after boot.
	if _fade:
		_fade.color = Color(0, 0, 0, 1)


# ── Travel ────────────────────────────────────────────────────────────────────
func travel_to(zone_id: String, spawn_tag: String = "default") -> void:
	if not zone_id in ZONE_SCENES:
		push_error("SceneManager: unknown zone '%s'." % zone_id)
		return

	zone_load_started.emit(zone_id)
	GameState.set_zone(zone_id)
	await _fade_out()
	_clear_zone()
	var packed: PackedScene = load(ZONE_SCENES[zone_id])
	if packed == null:
		push_error("SceneManager: failed to load scene for zone '%s'." % zone_id)
		return
	var zone_node: Node = packed.instantiate()
	if _zone_container:
		_zone_container.add_child(zone_node)
	else:
		get_tree().root.add_child(zone_node)
	await get_tree().process_frame
	_position_player_at_spawn(spawn_tag, zone_node)
	await _fade_in()
	zone_load_completed.emit(zone_id)


func _clear_zone() -> void:
	if _zone_container == null:
		return
	for child in _zone_container.get_children():
		child.queue_free()


func _position_player_at_spawn(spawn_tag: String, zone_node: Node) -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	for child in zone_node.get_children():
		if child is Marker3D and child.name.to_lower().contains(spawn_tag.to_lower()):
			player.global_position = child.global_position
			return


# ── Fade helpers ──────────────────────────────────────────────────────────────
var _tween: Tween = null


func _fade_out() -> void:
	if _fade == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fade, "color:a", 1.0, 0.4)
	await _tween.finished


func _fade_in() -> void:
	if _fade == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fade, "color:a", 0.0, 0.4)
	await _tween.finished
