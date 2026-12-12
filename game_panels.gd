extends CanvasLayer
const SettingsPage = preload("res://settings_view.gd")
const JourneyPages = preload("res://journey_pages.gd")
var prefs
var journey
var page := ""
var content: VBoxContainer
var settings
var pane_scroll: ScrollContainer
var panel: PanelContainer
var previous_focus: Control
var already_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	prefs = get_node("/root/Preferences")
	panel = preload("res://night_dock.gd").new() if journey else PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	if not journey:
		var scrim := ColorRect.new()
		scrim.color = Color("#080910b8")
		scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(scrim)
		move_child(scrim,0)
		scrim.hide()
		panel.visibility_changed.connect(func(): scrim.visible=panel.visible)
		panel.anchor_left=.15
		panel.anchor_right=.85
		panel.anchor_top=.083
		panel.anchor_bottom=.917
		var frame := StyleBoxFlat.new()
		frame.bg_color=Color("#19161ff7")
		frame.set_border_width_all(2)
		frame.border_color=Color("#997653")
		frame.shadow_size=14
		frame.shadow_color=Color("#040207b8")
		panel.add_theme_stylebox_override("panel",frame)
	var margin := MarginContainer.new()
	for edge in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,12 if journey else 28)
	panel.add_child(margin)
	pane_scroll = ScrollContainer.new()
	pane_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane_scroll.follow_focus = true
	margin.add_child(pane_scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",12)
	pane_scroll.add_child(content)
	panel.hide()

func open_page(next: String) -> void:
	if page.is_empty():
		already_paused = get_tree().paused
		previous_focus = get_viewport().gui_get_focus_owner()
		if is_instance_valid(previous_focus): previous_focus.release_focus()
		get_tree().paused = true
		panel.show()
	if journey:
		panel.anchor_top = journey.world.anchor_bottom
		journey.dock.hide()
	pane_scroll.scroll_vertical = 0
	page = next
	settings = null
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	match page:
		"tutorial":
			var row := HBoxContainer.new()
			content.add_child(row)
			var guide := Label.new()
			guide.text = prefs.t("新手引导","Tutorial")
			guide.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			guide.add_theme_font_size_override("font_size",21 if journey else 31)
			guide.add_theme_color_override("font_color",Color("#edcb97"))
			if prefs.language=="zh": guide.add_theme_font_override("font",preload("res://gallery.gd").display_font())
			row.add_child(guide)
			var back_button := Button.new()
			back_button.text=prefs.t("返回","Back")
			back_button.pressed.connect(back)
			row.add_child(back_button)
			var lesson = preload("res://tutorial.gd").new()
			lesson.compact = journey != null
			content.add_child(lesson)
			lesson.begin()
		"settings":
			settings = SettingsPage.new()
			settings.shared_scroll = journey != null
			settings.size_flags_vertical = Control.SIZE_EXPAND_FILL
			content.add_child(settings)
			settings.done.connect(back)
		"menu":
			title(prefs.t("旅途菜单","Journey menu"))
			button(prefs.t("继续游戏","Resume"),close_page).grab_focus()
			button(prefs.t("行囊","Inventory"),open_page.bind("inventory"))
			button(prefs.t("地图","Map"),open_page.bind("map"))
			button(prefs.t("新手引导","Tutorial"),open_page.bind("tutorial"))
			button(prefs.t("设置","Settings"),open_page.bind("settings"))
			button(prefs.t("返回主页面","Return to title"),open_page.bind("leave"))
		"leave":
			title(prefs.t("返回主页面将结束本局。","Returning to the title ends this run."))
			button(prefs.t("继续旅程","Keep playing"),close_page).grab_focus()
			button(prefs.t("结束本局并返回","End run and return"),func(): close_page(); journey.return_to_menu())
		"map","inventory":
			var back_row := HBoxContainer.new()
			content.add_child(back_row)
			var drawer_title := Label.new()
			drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			drawer_title.text = prefs.t("行囊","Inventory") if page == "inventory" else prefs.t("驿道地图","Road map")
			drawer_title.add_theme_font_size_override("font_size",21)
			back_row.add_child(drawer_title)
			var return_button := Button.new()
			return_button.text = prefs.t("返回游戏","Back to game")
			return_button.pressed.connect(close_page)
			back_row.add_child(return_button)
			return_button.grab_focus()
			var view := JourneyPages.new()
			view.shared_scroll = true
			view.game = journey.game
			view.section = page
			view.changed.connect(journey.draw_screen)
			view.destination_picked.connect(func(stop: String):
				if page!="map" or journey.game.stage not in [journey.Run.Stage.ROAD,journey.Run.Stage.FORK]: return
				for area in journey.world.get_children():
					if area.get_script() == journey.RoadView and area.road.accessible(stop):
						close_page()
						area.walk_to(stop)
						return)
			view.item_used.connect(func(action: String, owner: String):
				if action == "undo":
					var restored = journey.game.undo_as(owner)
					if restored == null: return
					if restored.pledge != journey.game.pledge and not journey.PawnLedger.replace_item(journey.pawn_path,journey.game.pledge,restored.pledge): return
					close_page()
					journey.game = restored
					journey.combat_category = ""
					journey.draw_screen()
				elif journey.game.stage == journey.Run.Stage.CART and owner == journey.game.road.speaker and journey.game.can_choose(action):
					close_page()
					journey.act(action))
			view.size_flags_vertical = Control.SIZE_EXPAND_FILL
			content.add_child(view)

func title(value: String) -> void:
	var l := Label.new()
	l.add_theme_font_size_override("font_size",21 if journey else 30)
	l.add_theme_color_override("font_color",Color("#f1d09f"))
	l.text = value
	content.add_child(l)

func button(caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.pressed.connect(callback)
	content.add_child(b)
	return b

func close_page() -> void:
	page = ""
	settings = null
	panel.hide()
	if journey: journey.dock.show()
	get_tree().paused = already_paused
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null

func back() -> void:
	if journey and page in ["settings","leave","tutorial"]: open_page("menu")
	else: close_page()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if settings and not settings.capturing.is_empty():
		get_viewport().set_input_as_handled()
		settings.capture_input(event)
		return
	if event.keycode == KEY_ESCAPE and not page.is_empty():
		get_viewport().set_input_as_handled()
		if settings: settings.finish()
		else: back()
		return
	if not journey or journey.game.stage == journey.Run.Stage.ORIGIN or page in ["settings","leave","tutorial"]: return
	if event.ctrl_pressed or event.alt_pressed or event.shift_pressed or event.meta_pressed: return
	for action in ["inventory","map","menu"]:
		if not event.is_action_pressed("journey_" + action): continue
		get_viewport().set_input_as_handled()
		if page == action: close_page()
		else: open_page(action)
		return

func _exit_tree() -> void:
	if not page.is_empty() and get_tree(): get_tree().paused = already_paused
