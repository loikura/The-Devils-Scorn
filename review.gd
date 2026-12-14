extends Control
## --review entry. No Start or live journey exists behind the browser.
const Catalog = preload("res://review_catalog.gd")
const F = preload("res://review_fixtures.gd")
const Session = preload("res://review_session.tscn")
var catalog
var session
var quick: HBoxContainer
var blocker: ColorRect
var last := {}
var pause_button: Button
var summary: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catalog = Catalog.new()
	add_child(catalog)
	catalog.launch.connect(open)
	resized.connect(_fit)
	_fit()
	blocker = ColorRect.new()
	blocker.color = Color("17132125")
	add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.hide()
	quick = HBoxContainer.new()
	quick.add_theme_constant_override("separation",6)
	add_child(quick)
	quick.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quick.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quick.offset_right = -12.
	quick.offset_top = 9.
	summary = Label.new()
	summary.add_theme_font_size_override("font_size",14)
	summary.add_theme_constant_override("outline_size",5)
	summary.add_theme_color_override("font_outline_color",Color("17111c"))
	summary.add_theme_color_override("font_color",Color("f3d7a9"))
	quick.add_child(summary)
	pause_button = quick_button("暂停  P",toggle_pause)
	quick_button("重演  F2",restart)
	quick_button("目录  F1",back)
	quick.hide()

func _fit() -> void:
	if not is_instance_valid(catalog): return
	var k := minf(size.x/catalog.size.x,size.y/catalog.size.y)
	catalog.scale = Vector2.ONE*k
	catalog.position = ((size - catalog.size*k)*.5).round()

func quick_button(words:String,callback:Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.pressed.connect(callback)
	button.custom_minimum_size = Vector2(87,36)
	button.add_theme_font_size_override("font_size",14)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE
	quick.add_child(button)
	return button

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if session:
		match event.keycode:
			KEY_F1, KEY_ESCAPE: back()
			KEY_F2: restart()
			KEY_P: toggle_pause()
			KEY_F4: quick.visible = not quick.visible
			_: return
	elif event.keycode == KEY_F2 and not last.is_empty(): restart()
	else: return
	get_viewport().set_input_as_handled()

func freeze(value: bool) -> void:
	get_tree().paused = value
	blocker.visible = value
	pause_button.text = "继续  P" if value else "暂停  P"
	if value: quick.show()

func toggle_pause() -> void:
	if session: freeze(not get_tree().paused)

func clear_session() -> void:
	freeze(false)
	if session:
		remove_child(session)
		session.queue_free()
		session = null

func back() -> void:
	clear_session()
	quick.hide()
	catalog.rebuild()
	catalog.show()
	_fit()

func restart() -> void:
	if not last.is_empty(): open(last.duplicate())

func open(opt: Dictionary) -> void:
	clear_session()
	var chapter: String = F.GRAVE
	match opt.kind:
		"walk": chapter = opt.region
		"table": chapter = F.RAIL
		"boss": chapter = F.chapter_for(opt.rival)
		"skill","relic": chapter = F.chapter_for(F.Run.Finale.KING)
		"site": chapter = F.chapter_for(opt.site)
	var game = F.start(opt.leader,opt.count,chapter)
	var shown := chapter
	var ok := true
	var move := ""
	match opt.kind:
		"walk":
			if chapter == F.FORK: game.stage = F.Run.Stage.FORK
			shown += "  ·  免战"
		"chapel":
			ok = F.chapel(game,opt.pixel,opt.inside,opt.provision)
			shown = ("B  像素" if opt.pixel else "A  手绘")+"  ·  守夜礼拜堂"
		"watch_wager":
			ok = F.chapel(game,opt.pixel,true,opt.provision) and game.choose("see:warden") and game.choose("chapel_wager")
			shown = "守夜人的赌局"
		"table":
			ok = F.table(game,opt.goal,opt.item)
			shown = opt.item if opt.item != "" else "牌局"
		"boss":
			ok = F.start_fight(game,opt.rival,opt.pixel)
			shown = opt.rival
		"skill","relic":
			move = F.pose(game,opt.skill if opt.kind == "skill" else "",opt.relic if opt.kind == "relic" else "")
			ok = not move.is_empty()
			shown = opt[opt.kind]
		"site":
			ok = F.site(game,F.SITES[opt.site],opt.pixel)
			shown = opt.site
	if not ok:
		catalog.notice = "本次预演未能进入，请切换其他选项。"
		back()
		return
	last = opt.duplicate()
	catalog.hide()
	session = Session.instantiate()
	session.game = game
	session.queued_move = move
	if not move.is_empty(): session.rehearsal = shown
	session.reset_requested.connect(restart)
	session.return_requested.connect(back)
	add_child(session)
	move_child(session,0)
	summary.text = shown+"    "
	quick.show()
	quick.reset_size()
	quick.offset_right = -12.
	quick.position.x = size.x-quick.size.x-12.

func _exit_tree() -> void:
	if get_tree() and get_tree().paused: get_tree().paused = false
