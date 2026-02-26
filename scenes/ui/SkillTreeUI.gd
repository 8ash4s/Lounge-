## SkillTreeUI.gd — Displays the player's 25-ability skill tree.
## Organises abilities into T1/T2/T3/T4 columns.
## Gold cost and time-gate status shown per ability.
extends CanvasLayer

@onready var root_panel:  Control    = $SkillTreePanel
@onready var branch_label: Label    = $SkillTreePanel/BranchLabel
@onready var tier_columns: HBoxContainer = $SkillTreePanel/TierColumns
@onready var close_btn:   Button    = $SkillTreePanel/CloseBtn

func _ready() -> void:
    root_panel.visible = false
    close_btn.pressed.connect(hide_tree)
    SkillTreeManager.tree_loaded.connect(_on_tree_loaded)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_just_pressed("skill_tree"):
        if root_panel.visible:
            hide_tree()
        else:
            show_tree()

func show_tree() -> void:
    SkillTreeManager.load_branch()
    root_panel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_tree() -> void:
    root_panel.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_tree_loaded(branch: String, abilities: Array) -> void:
    branch_label.text = branch
    for col in tier_columns.get_children():
        col.queue_free()
    for tier: int in [1, 2, 3, 4]:
        var col: VBoxContainer = VBoxContainer.new()
        col.name = "Tier%d" % tier
        tier_columns.add_child(col)
        var header: Label = Label.new()
        header.text = "T%d" % tier
        col.add_child(header)
        for ab: Ability in abilities:
            if ab.tier == tier:
                var btn: Button = Button.new()
                var owned: bool = PlayerProfile.has_ability(ab.ability_id)
                btn.text = "%s\n%dG" % [ab.display_name, ab.gold_cost]
                btn.disabled = owned or not ab.is_purchasable()
                btn.tooltip_text = ab.description
                if owned:
                    btn.modulate = Color(0.5, 1.0, 0.5)
                btn.pressed.connect(func() -> void:
                    SkillTreeManager.try_purchase(ab.ability_id)
                    _on_tree_loaded(branch, abilities)
                )
                col.add_child(btn)
