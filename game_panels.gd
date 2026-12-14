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

# Positions come from the actual walkable encounter map, not the old
# horizontal-road coordinates. No path line implies travel through a wall.
class AtlasDiagram extends Control:
	signal picked(id: String)
	var pins: Dictionary
	var here: Vector2
	var highlight := ""
	var extent:=Vector2(12,10)
	var geography
	var route:=PackedVector2Array()

	func point(at: Vector2) -> Vector2:
		var scale_px := minf((size.x-22.)/(2.*extent.x),(size.y-18.)/(2.*extent.y))
		return size*.5+at*scale_px

	func focus_stop(id: String) -> void:
		highlight = id
		if geography:route=geography.route(here,pins[id]) if id in pins else PackedVector2Array()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
		var hit := ""
		var range_sq := 81.
		for id in pins:
			var distance := point(pins[id]).distance_squared_to(event.position)
			if distance < range_sq:
				hit = id
				range_sq = distance
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hit != "" else CURSOR_ARROW
		if highlight != hit: focus_stop(hit)
		if hit != "" and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			accept_event()
			picked.emit(hit)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("120f1d"))
		draw_rect(Rect2(Vector2.ZERO,size),Color("75583e"),false,1.)
		for x in [-.667,0.,.667]:
			draw_line(point(Vector2(x,-1)*extent),point(Vector2(x,1)*extent),Color("312a34"),1.)
		for z in [-.7,0.,.7]:
			draw_line(point(Vector2(-1,z)*extent),point(Vector2(1,z)*extent),Color("312a34"),1.)
		if geography:
			for r:Rect2 in geography.solids:
				var area:=Rect2(point(r.position),point(r.end)-point(r.position))
				draw_rect(area,Color("493648"))
				if area.get_area()>300.:draw_rect(area,Color("8a6455"),false,1.)
			var prev:=point(here)
			for p in route:
				draw_line(prev,point(p),Color("cca663"),1.6,true)
				prev=point(p)
		var index := 0
		var focus_center := Vector2.ZERO
		for id in pins:
			index += 1
			var p := point(pins[id])
			var bright: bool = highlight == id or (highlight.is_empty() and index == 1)
			draw_circle(p,6.,Color("f0c580") if bright else Color("afa2ae"))
			draw_string(ThemeDB.fallback_font,p+Vector2(-9,4),str(index),HORIZONTAL_ALIGNMENT_CENTER,18,11,Color("1b121b"))
			if highlight == id: focus_center = p
		var player := point(here)
		draw_arc(player,8.5,0.,TAU,24,Color("8ce7cd"),2.)
		if highlight in pins: draw_arc(focus_center,10.,0.,TAU,24,Color("f7c784"),1.5)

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
		var field:bool=journey.has_method("roaming") and journey.roaming()
		panel.anchor_top = (.22 if next in ["map","inventory","settings","tutorial"] else .4) if field else minf(.75,journey.world.anchor_bottom)
		journey.dock.hide()
		if journey.has_method("roaming"):journey.note.hide()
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
		"invitation":
			title("小鬼摊开双手，一边是铃舌，一边是喜钱。")
			for key in ["gift_bell","gift_coin","gift_hand"]:
				if journey.game.can_choose(key):
					var offer:=Button.new()
					offer.text=journey.game.options()[key]
					offer.tooltip_text=preload("res://core/bell_invitation.gd").HINTS[key]
					offer.pressed.connect(field_action.bind(key))
					content.add_child(offer)
			button("离开",close_page)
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
			if page == "map" and journey.game.rules_version >= 18 and journey.game.chapters:
				show_atlas_map(drawer_title)
				return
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

func show_atlas_map(header: Label) -> void:
	var game = journey.game
	var map = journey.atlas_view
	if game.stage==game.Stage.CHAPEL and is_instance_valid(journey.chapel_view):
		var hall=journey.chapel_view
		header.text="守夜礼拜堂"
		if game.chapel.topic!="":
			title("结束当前交谈或调查后可导航。")
			return
		for site in ["aisle","grave","coffin_0","coffin_1","coffin_2","warden","altar","cellar"]:
			if site=="warden" and game.chapel.warden_gone:continue
			if site=="cellar" and game.chapel.route=="":continue
			var name_:String="走入礼拜堂" if site=="aisle" else game.chapel.STATIONS.get(site,site)
			button(name_,hall_action.bind(site))
		button("重听敲门声",hall_action.bind("listen"))
		if game.can_choose("leave_chapel"):button("回到墓园主路",field_action.bind("leave_chapel"))
		return
	header.text = prefs.word(game.chapters.heading())
	if not is_instance_valid(map) or game.stage == game.Stage.YARD:
		title(prefs.t("回到探索时可选择目的地。","Choose a destination when exploring."))
		return
	if game.stage == game.Stage.FORK: header.text += prefs.t("　·　岔路","    ·    Fork")
	elif map.place != game.road.chapter: header.text = prefs.word(map.place)
	header.text += prefs.t("　　青色圆环是队伍位置","    Your party is the green ring")
	if game.stage==game.Stage.ROAD and game.members.size()>1:
		var party:=HFlowContainer.new()
		content.add_child(party)
		for id in game.members:
			var key:="speak:"+str(id)
			if id==game.road.speaker or not game.can_choose(key):continue
			var switcher:=Button.new()
			switcher.text=journey.action_caption(key,"由%s出面"%game.members[id].name)
			switcher.pressed.connect(field_action.bind(key))
			party.add_child(switcher)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(row)
	var compass := AtlasDiagram.new()
	compass.name = "AtlasDiagram"
	compass.pins = {}
	compass.here = map.at
	compass.extent=map.paths.bounds
	if map.yard:
		compass.geography=map.paths
		compass.custom_minimum_size=Vector2(462,378)
	else:compass.custom_minimum_size = Vector2(172,104)
	compass.picked.connect(walk_from_map)
	compass.mouse_exited.connect(compass.focus_stop.bind(""))
	row.add_child(compass)
	var picks := HFlowContainer.new()
	picks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picks.add_theme_constant_override("h_separation",8)
	picks.add_theme_constant_override("v_separation",6)
	row.add_child(picks)
	for id in map.stops:
		if not map.targets.has(id): continue
		compass.pins[id] = map.targets[id]
		var jump := Button.new()
		jump.text = "%d　%s" % [compass.pins.size(),map.stops[id]]
		jump.set_meta("atlas_stop",id)
		jump.custom_minimum_size = Vector2(100,39)
		if map.yard:jump.custom_minimum_size.y=36
		jump.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		jump.add_theme_font_size_override("font_size",16)
		if compass.pins.size() == 1: jump.add_theme_color_override("font_color",Color("f5c588"))
		jump.pressed.connect(walk_from_map.bind(id))
		jump.mouse_entered.connect(compass.focus_stop.bind(id))
		jump.focus_entered.connect(compass.focus_stop.bind(id))
		jump.mouse_exited.connect(compass.focus_stop.bind(""))
		jump.focus_exited.connect(compass.focus_stop.bind(""))
		picks.add_child(jump)

func field_action(key:String)->void:
	close_page()
	if journey.game.can_choose(key):journey.act(key)

func hall_action(site:String)->void:
	close_page()
	if site=="listen":journey.chapel_view.play_phrase()
	else:journey.chapel_view.go(site)

func walk_from_map(id: String) -> void:
	var map = journey.atlas_view
	if page != "map" or not is_instance_valid(map) or id not in map.stops: return
	close_page()
	map.walk_to(id)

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
	if journey:
		if journey.has_method("restore_field"):journey.restore_field()
		else:journey.dock.show()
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
	if page.is_empty() and event.is_action_pressed("journey_interact") and journey.has_method("roaming") and journey.roaming() and journey.game.stage==journey.Run.Stage.CHAPEL and journey.chapel_view.at_gate():
		get_viewport().set_input_as_handled()
		open_page("invitation")
		return
	for action in ["inventory","map","menu"]:
		if not event.is_action_pressed("journey_" + action): continue
		get_viewport().set_input_as_handled()
		if page == action: close_page()
		else: open_page(action)
		return

func _exit_tree() -> void:
	if not page.is_empty() and get_tree(): get_tree().paused = already_paused
