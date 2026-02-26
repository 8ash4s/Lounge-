## PauseMenu.gd — Pause screen: Resume, Skill Tree, Map, Save, Quit.
extends CanvasLayer

@onready var panel: PanelContainer = $PausePanel

func _ready() -> void:
    panel.visible = false
    $PausePanel/Buttons/ResumeBtn.pressed.connect(resume)
    $PausePanel/Buttons/QuitBtn.pressed.connect(quit_game)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_just_pressed("pause"):
        if panel.visible:
            resume()
        else:
            pause()

func pause() -> void:
    get_tree().paused = true
    panel.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    TimeManager.pause_time()

func resume() -> void:
    get_tree().paused = false
    panel.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    TimeManager.resume_time()

func quit_game() -> void:
    get_tree().quit()
