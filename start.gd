extends CenterContainer

const JOURNEY := preload("res://Main.tscn")
const Panels := preload("res://game_panels.gd")
var panels

func _draw() -> void:
	preload("res://woodcut.gd").skyline(self,0.3,"借火驿道")
	var frame: Rect2 = $Menu.get_rect().grow(22)
	draw_rect(frame,Color("#231f2ced"))
	draw_rect(frame,Color("#766455"),false,1.5)

func _ready() -> void:
	$Menu.item_rect_changed.connect(queue_redraw)
	var prefs = get_node("/root/Preferences")
	panels = Panels.new()
	add_child(panels)
	$Menu/Tutorial.pressed.connect(panels.open_page.bind("tutorial"))
	$Menu/Settings.pressed.connect(panels.open_page.bind("settings"))
	$Menu/StartGame.pressed.connect(start_game)
	$Menu/ExitGame.pressed.connect(get_tree().quit)
	prefs.language_changed.connect(refresh_text)
	refresh_text()
	$Menu/StartGame.grab_focus()

func refresh_text() -> void:
	var prefs = get_node("/root/Preferences")
	$Menu/Tutorial.text = prefs.t("新手教程","Tutorial")
	$Menu/Title.text = prefs.word("恶魔的唾弃")
	$Menu/StartGame.text = prefs.word("开始游戏")
	$Menu/Settings.text = prefs.word("设置")
	$Menu/ExitGame.text = prefs.word("退出游戏")

func start_game() -> void:
	get_node("/root/Preferences").preview()
	get_tree().change_scene_to_packed(JOURNEY)
