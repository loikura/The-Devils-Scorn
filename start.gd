extends CenterContainer

const JOURNEY := preload("res://Main.tscn")
const Panels := preload("res://game_panels.gd")
var panels

func _ready() -> void:
	var prefs = get_node("/root/Preferences")
	panels = Panels.new()
	add_child(panels)
	$Menu/Settings.pressed.connect(panels.open_page.bind("settings"))
	$Menu/StartGame.pressed.connect(start_game)
	$Menu/ExitGame.pressed.connect(get_tree().quit)
	prefs.language_changed.connect(refresh_text)
	refresh_text()
	$Menu/StartGame.grab_focus()

func refresh_text() -> void:
	var prefs = get_node("/root/Preferences")
	$Menu/Title.text = prefs.word("恶魔的唾弃")
	$Menu/StartGame.text = prefs.word("开始游戏")
	$Menu/Settings.text = prefs.word("设置")
	$Menu/ExitGame.text = prefs.word("退出游戏")

func start_game() -> void:
	get_node("/root/Preferences").preview()
	get_tree().change_scene_to_packed(JOURNEY)
