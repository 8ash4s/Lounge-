## HUD.gd — Heads-up display: HP bars, gold counter, ability cooldown slots,
## in-game clock, and interaction prompt.
## Connects to PlayerProfile and CombatManager signals.
extends CanvasLayer

@onready var gold_label:    Label = $TopBar/GoldLabel
@onready var time_label:    Label = $TopBar/TimeLabel
@onready var hp_bar:        ProgressBar = $BottomLeft/HPBar
@onready var prompt_label:  Label = $Center/InteractPrompt
@onready var ability_slots: HBoxContainer = $BottomCenter/AbilitySlots

func _ready() -> void:
    PlayerProfile.gold_changed.connect(_on_gold_changed)
    TimeManager.time_updated.connect(_on_time_updated)
    prompt_label.visible = false

func _on_gold_changed(new_total: int) -> void:
    gold_label.text = "G %d" % new_total

func _on_time_updated(_normalized: float) -> void:
    time_label.text = TimeManager.get_time_string()

func show_interact_prompt(text: String = "[F] Interact") -> void:
    prompt_label.text = text
    prompt_label.visible = true

func hide_interact_prompt() -> void:
    prompt_label.visible = false
