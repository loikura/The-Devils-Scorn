extends Control

const JOURNEY := preload("res://Main.tscn")
const Panels := preload("res://game_panels.gd")
const Mark := preload("res://title_mark.gd")
const PORTRAIT := "res://assets/title/vespers.png"
const LETTERING := "res://assets/title/title-brush.ttf"

var panels
var choosing := false
var storm: Tween
var brush := FontFile.new()

func open_review() -> void:
	var directory: Control = load("res://review.gd").new()
	get_tree().root.add_child(directory)
	get_tree().current_scene = directory
	queue_free()

func open_survey() -> void:
	var survey: Control = load("res://future/survey.gd").new()
	get_tree().root.add_child(survey)
	get_tree().current_scene = survey
	queue_free()

func _ready() -> void:
	if ("--grave" in OS.get_cmdline_user_args() or "--rehearse" in OS.get_cmdline_user_args()) and not get_tree().has_meta("grave_started"):
		get_tree().set_meta("grave_started",true)
		hide()
		get_tree().change_scene_to_packed.call_deferred(JOURNEY)
		return
	if "--survey" in OS.get_cmdline_user_args() or "--survey" in OS.get_cmdline_args():
		hide()
		open_survey.call_deferred()
		return
	if "--knock" in OS.get_cmdline_user_args() and not get_tree().has_meta("knock_played"):
		get_tree().set_meta("knock_played",true)
		get_tree().set_meta("play_knock",true)
		hide()
		get_tree().change_scene_to_packed.call_deferred(JOURNEY)
		return
	if "--review" in OS.get_cmdline_user_args():
		hide()
		open_review.call_deferred()
		return
	var illustration := Image.new()
	var portrait := PORTRAIT
	if illustration.load_png_from_buffer(FileAccess.get_file_as_bytes(portrait)) == OK:
		illustration.generate_mipmaps()
		$Zack.texture = ImageTexture.create_from_image(illustration)
		$Zack.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	brush.data = FileAccess.get_file_as_bytes(LETTERING)
	$Menu/Title.add_theme_color_override("font_color",Color("#f1dcba"))
	$Menu/Title.add_theme_color_override("font_outline_color",Color("#170d0b"))
	$Menu/Title.add_theme_color_override("font_shadow_color",Color("#6e1119"))
	$Menu/Title.add_theme_constant_override("outline_size",3)
	$Menu/Title.add_theme_constant_override("shadow_offset_y",3)
	for button in $Menu.get_children():
		if not button is Button: continue
		button.custom_minimum_size = Vector2(306, 54)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var mark := Mark.new()
		mark.name = "InkMark"
		button.add_child(mark)
		button.mouse_entered.connect(focus_choice.bind(button))
		button.pressed.connect(confirm_choice.bind(button))
	panels = Panels.new()
	add_child(panels)
	get_node("/root/Preferences").language_changed.connect(refresh_text)
	resized.connect(layout_title)
	refresh_text()
	$Menu/StartGame.grab_focus()
	get_node("/root/Preferences").album.open()
	set_light(0.0)
	storm = create_tween().set_loops()
	storm.tween_interval(1.15)
	storm.tween_method(set_light, 0.0, 1.0, 0.19).set_trans(Tween.TRANS_SINE)
	storm.tween_interval(0.09)
	storm.tween_method(set_light, 1.0, 0.43, 0.09)
	storm.tween_method(set_light, 0.43, 1.0, 0.11)
	storm.tween_method(set_light, 1.0, 0.0, 0.93).set_trans(Tween.TRANS_SINE)
	storm.tween_interval(5.4)

func set_light(strength: float) -> void:
	$Zack.material.set_shader_parameter("lightning", strength)

func layout_title() -> void:
	# Preserve facial proportions and keep the reaching hands on screen on ultrawide displays.
	var art_size := Vector2(1672, 941)
	if $Zack.texture: art_size = $Zack.texture.get_size()
	var zoom := minf(maxf(size.x / art_size.x, size.y / art_size.y), 1.04 * size.y / art_size.y)
	var span := art_size.x*zoom
	$Zack.size = Vector2(maxf(span,size.x),art_size.y*zoom)
	$Zack.material.set_shader_parameter("frame_width",$Zack.size.x/span)
	$Zack.position = Vector2(roundf((size.x - $Zack.size.x) * 0.5), 0)
	var menu: VBoxContainer = $Menu
	menu.size = menu.get_combined_minimum_size()
	var top := minf(maxf(size.y * 0.485, $Zack.size.y * 0.438), size.y - menu.size.y - 20.0)
	menu.position = Vector2(roundf((size.x - menu.size.x) * 0.5), roundf(top))

func refresh_text() -> void:
	var prefs = get_node("/root/Preferences")
	$Menu/Title.text = prefs.t("恶魔的唾弃", "The Devil’s Scorn")
	var en: bool = prefs.language == "en"
	for entry in $Menu.get_children():
		entry.add_theme_font_override("font",ThemeDB.fallback_font if en else brush)
		entry.add_theme_font_size_override("font_size",26 if en else 34)
	$Menu/Title.add_theme_font_size_override("font_size",48 if en else 74)
	$Menu/StartGame.text = prefs.word("开始游戏")
	$Menu/Tutorial.text = prefs.t("新手引导", "Tutorial")
	$Menu/Settings.text = prefs.word("设置")
	$Menu/ExitGame.text = prefs.word("退出游戏")
	layout_title()
	layout_title.call_deferred()

func focus_choice(button: Button) -> void:
	if not choosing and panels and panels.page.is_empty():
		button.grab_focus()

func confirm_choice(button: Button) -> void:
	if choosing or not panels.page.is_empty(): return
	choosing = true
	get_node("/root/Preferences").play_action("ink")
	button.grab_focus()
	var ink := create_tween()
	var mark = button.get_node("InkMark")
	ink.tween_property(mark, "progress", 1.0, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ink.tween_interval(0.12)
	ink.tween_callback(enter_choice.bind(button))

func enter_choice(button: Button) -> void:
	match button.name:
		&"StartGame":
			get_node("/root/Preferences").preview()
			get_tree().change_scene_to_packed(JOURNEY)
		&"ExitGame":
			get_tree().quit()
		_:
			button.grab_focus()
			button.get_node("InkMark").progress = 0.0
			panels.open_page("tutorial" if button == $Menu/Tutorial else "settings")
			choosing = false
