extends CenterContainer

const JOURNEY := preload("res://Main.tscn")

func _ready() -> void:
	$Menu/StartGame.pressed.connect(start_game)
	$Menu/ExitGame.pressed.connect(get_tree().quit)
	$Menu/StartGame.grab_focus()

func start_game() -> void:
	get_tree().change_scene_to_packed(JOURNEY)
