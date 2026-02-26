## Main.gd — Root scene. Persists for the entire game session.
## Contains:
##   - ZoneContainer: where the current zone scene lives (swapped by SceneManager)
##   - FadeOverlay: the black transition rect SceneManager animates
##   - All persistent UI CanvasLayers (HUD, DialogueBox, SkillTreeUI, PauseMenu)
## Zone scenes are instanced INTO ZoneContainer — not via change_scene_to_file.
## This means the HUD/dialogue/pause always stay alive.
extends Node


# ── Nodes ─────────────────────────────────────────────────────────────────────
@onready var zone_container: Node        = $ZoneContainer
@onready var fade_overlay:   ColorRect   = $FadeOverlay
@onready var hud:            CanvasLayer = $HUD
@onready var dialogue_box:   CanvasLayer = $DialogueBox
@onready var skill_tree_ui:  CanvasLayer = $SkillTreeUI
@onready var pause_menu:     CanvasLayer = $PauseMenu


# ── _ready ────────────────────────────────────────────────────────────────────
func _ready() -> void:
	# Hand the fade overlay reference to SceneManager.
	SceneManager.set_zone_container(zone_container, fade_overlay)

	# Boot to main menu on first launch, or directly into saved zone.
	if not GameState.game_started:
		_show_main_menu()
	else:
		SceneManager.travel_to(GameState.current_zone)


func _show_main_menu() -> void:
	var menu: PackedScene = load("res://scenes/ui/MainMenu.tscn")
	if menu:
		var node: Node = menu.instantiate()
		zone_container.add_child(node)
