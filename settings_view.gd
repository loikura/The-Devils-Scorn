extends VBoxContainer
signal done
const ACTIONS := {
	"walk_left":["向左走","Walk left"], "walk_right":["向右走","Walk right"],
	"interact":["互动","Interact"], "inventory":["行囊","Inventory"],
	"map":["地图","Map"], "menu":["旅途菜单","Journey menu"]
}
const TABS := [["操作说明","Controls"],["更改按键","Key bindings"],["画面","Display"],["声音","Audio"],["语言","Language"]]
var shared_scroll := false
var prefs
var page := 0
var capturing := ""
var slot := 0
var body: VBoxContainer
var hint: Label
var tabs: HFlowContainer
var heading: Label
var close_button: Button

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	add_theme_constant_override("separation",12)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size",21 if shared_scroll else 32)
	heading.add_theme_color_override("font_color",Color("#efc594"))
	add_child(heading)
	tabs = HFlowContainer.new()
	add_child(tabs)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	if shared_scroll:
		add_child(body)
	else:
		var area := ScrollContainer.new()
		area.size_flags_vertical = Control.SIZE_EXPAND_FILL
		area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		add_child(area)
		area.add_child(body)
	hint = Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
	close_button = button("",func(): finish(),self)
	build()

func button(caption: String, fn: Callable, parent: Control) -> Button:
	var b := Button.new()
	b.text = caption
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func label(caption: String, parent: Control = body) -> Label:
	var l := Label.new()
	l.text = caption
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func finish() -> void:
	if prefs.save_preferences() == OK: done.emit()
	else: hint.text = prefs.t("无法保存设置，请检查本机游戏数据目录。","Couldn't save settings. Check the game's local data folder.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and prefs and is_visible_in_tree():
		prefs.save_preferences()

func build() -> void:
	capturing = ""
	hint.text = ""
	heading.text = prefs.t("设置","Settings")
	close_button.text = prefs.t("完成并保存","Save and return")
	clear(tabs)
	clear(body)
	for i in TABS.size():
		var b := button(prefs.t(TABS[i][0],TABS[i][1]), select_page.bind(i), tabs)
		b.toggle_mode = true
		b.custom_minimum_size=Vector2(112,34)
		b.button_pressed = i == page
		if i == page: b.grab_focus()
	match page:
		0:
			for action in ACTIONS:
				var names: Array = ACTIONS[action]
				label("%s    %s" % [prefs.key_text(action), prefs.t(names[0],names[1])])
			label(prefs.t("W / S 前后移动，Q / R 或按住鼠标中键拖动可环视。","Use W / S for depth and Q / R or a middle-button drag to orbit."))
			label(prefs.t("鼠标点地面行走，靠近地点再点击互动。桌上道具可以点按或拖放。","Click the ground to walk. Click a nearby landmark to interact. Click or drag a prop onto the table."))
			label(prefs.t("菜单中用方向键移动焦点，回车确认，Esc 返回。查看行囊或地图不会推进旅程。","Use the arrow keys and Enter in menus. Esc goes back. Checking inventory or map does not advance the run."))
		1:
			label(prefs.t("固定按键　W / S 前后移动　Q / R 转动视角","Fixed controls    W / S move in depth    Q / R orbit the camera"))
			for action in ACTIONS:
				var row := HBoxContainer.new()
				body.add_child(row)
				var names: Array = ACTIONS[action]
				var l := label(prefs.t(names[0],names[1]),row)
				l.custom_minimum_size.x = 145
				for i in prefs.keys[action].size():
					var key := button(OS.get_keycode_string(prefs.keys[action][i]), capture.bind(action,i),row)
					key.custom_minimum_size.x = 100
			button(prefs.t("恢复默认按键","Restore default keys"),func(): prefs.restore_keys(); build(),body)
		2:
			var screen := CheckButton.new()
			screen.text = prefs.t("全屏","Fullscreen")
			screen.button_pressed = prefs.fullscreen
			screen.toggled.connect(func(value: bool): prefs.fullscreen = value; prefs.apply_video())
			body.add_child(screen)
			var sync := CheckButton.new()
			sync.text = prefs.t("垂直同步","Vertical sync")
			sync.button_pressed = prefs.vsync
			sync.toggled.connect(func(value: bool): prefs.vsync = value; prefs.apply_video())
			body.add_child(sync)
			label(prefs.t("帧率上限","Frame rate limit"))
			var rates := OptionButton.new()
			for v in prefs.RATES:
				rates.add_item(prefs.t("不限制","Unlimited") if v == 0 else "%d FPS" % v)
			rates.select(prefs.RATES.find(prefs.fps))
			rates.item_selected.connect(func(i: int): prefs.fps = prefs.RATES[i]; prefs.apply_video())
			body.add_child(rates)
		3:
			var titles := {"Master":prefs.t("主音量","Master volume"), "Music":prefs.t("音乐","Music"), "SFX":prefs.t("音效","Sound effects")}
			for bus in prefs.VOLUMES:
				var value_label := label("%s    %d%%" % [titles[bus],prefs.volumes[bus]])
				var row := HBoxContainer.new()
				body.add_child(row)
				var slider := HSlider.new()
				slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slider.max_value = 100
				slider.step = 1
				slider.value = prefs.volumes[bus]
				slider.value_changed.connect(func(v: float):
					prefs.volumes[bus] = int(v)
					prefs.apply_volume(bus)
					value_label.text = "%s    %d%%" % [titles[bus],int(v)])
				row.add_child(slider)
				button(prefs.t("试听","Preview"),prefs.preview.bind(bus),row)
		4:
			label(prefs.t("界面语言","Interface language"))
			for code in ["zh","en"]:
				var b := button("简体中文" if code == "zh" else "English",func(): prefs.set_language(code); build(),body)
				b.toggle_mode = true
				b.button_pressed = prefs.language == code
			label(prefs.t("菜单、行囊、地图和探索操作支持中英文。当前试玩的事件叙事、牌面详述和战斗记录以中文呈现。","Menus, inventory, map and exploration controls are bilingual. This prototype’s narrative, detailed card text and combat log are in Chinese."))

func select_page(index: int) -> void:
	page = index
	build()

func capture(action: String, position: int) -> void:
	capturing = action
	slot = position
	hint.text = prefs.t("请按新键。Esc 取消。","Press a new key. Esc cancels.")

func capture_input(event: InputEventKey) -> void:
	if event.keycode == KEY_ESCAPE:
		capturing = ""
		hint.text = prefs.t("已取消改键。","Binding cancelled.")
	elif event.keycode in prefs.ROAD_KEYS or event.physical_keycode in [KEY_W,KEY_S]:
		hint.text = prefs.t("W / S 用于前后移动，Q / R 用于转动视角。请换一个键。","W / S and Q / R are reserved for movement and camera controls. Choose another key.")
	elif event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed or not prefs.rebind(capturing,slot,event.keycode):
		hint.text = prefs.t("该键已占用或保留。请换一个键，或按 Esc 取消。","Key in use or reserved. Try another key, or Esc to cancel.")
	else:
		build()
		hint.text = prefs.t("按键已更新。","Binding updated.")
