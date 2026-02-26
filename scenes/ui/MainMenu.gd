## MainMenu.gd — Title screen with New Game / Load / Quit.
extends Control

func _ready() -> void:
    $VBox/NewGameBtn.pressed.connect(_on_new_game)
    $VBox/QuitBtn.pressed.connect(get_tree().quit)

func _on_new_game() -> void:
    GameState.game_started = true
    PlayerProfile.add_party_member("boy")
    SceneManager.travel_to("prologue_school")
