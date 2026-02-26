## DialogueBox.gd — Renders dialogue lines and player choice buttons.
## Silent protagonist: choice nodes show buttons only (no player text line).
extends CanvasLayer

@onready var speaker_label: Label      = $Panel/SpeakerLabel
@onready var text_label:    RichTextLabel = $Panel/TextLabel
@onready var choice_container: VBoxContainer = $Panel/Choices
@onready var panel: PanelContainer     = $Panel

func _ready() -> void:
    panel.visible = false
    DialogueManager.dialogue_started.connect(_on_started)
    DialogueManager.line_advanced.connect(_on_line)
    DialogueManager.choices_presented.connect(_on_choices)
    DialogueManager.dialogue_ended.connect(_on_ended)

func _on_started(_id: String) -> void:
    panel.visible = true

func _on_line(speaker: String, text: String) -> void:
    _clear_choices()
    speaker_label.text = speaker
    text_label.text = text

func _on_choices(choices: Array) -> void:
    _clear_choices()
    speaker_label.text = ""
    text_label.text = ""
    for i: int in range(choices.size()):
        var btn: Button = Button.new()
        btn.text = choices[i].get("label", "...")
        var idx: int = i
        btn.pressed.connect(func() -> void: DialogueManager.select_choice(idx))
        choice_container.add_child(btn)

func _on_ended(_id: String) -> void:
    panel.visible = false
    _clear_choices()

func _clear_choices() -> void:
    for child in choice_container.get_children():
        child.queue_free()

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_just_pressed("interact") and panel.visible:
        if choice_container.get_child_count() == 0:
            DialogueManager.advance()
