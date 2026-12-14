extends Control
## The scene keeps its camera, foot positions and ambient motion while the
## conversation below it changes. Only a transition or a palette swap rebuilds it.
const Gallery = preload("res://gallery.gd")
const Foley = preload("res://night_foley.gd")
const Story = preload("res://core/fourth_knock.gd")
const ICONS := {
	"chapel_fight":"attack", "chapel_talk":"talk", "chapel_wager":"wager",
	"leave_chapel":"out", "wake":"candle", "descend":"candle", "answer":"quill"
}
const AMBER := Color("#efd099")
const MARK_COLORS := [Color("#ffce7f"),Color("#9acbff"),Color("#fa9792")]
var journey
var state: Story
var walk
var rhythm: Control
var cue: AudioStreamPlayer
var next_hit := 0
var remaining := .0
var clock := .0
var lit := -1
var actions := {}
var controls: HFlowContainer

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	cue = AudioStreamPlayer.new()
	cue.stream = Foley.sound("guard")
	cue.bus = "SFX"
	cue.volume_db = -2.
	add_child(cue)
	build_walk()
	refresh()
	if state.opening: play_phrase()

func build_walk() -> void:
	if is_instance_valid(walk):
		state.pose = walk.save_pose()
		remove_child(walk)
		walk.queue_free()
	walk = preload("res://chapel_walk.gd").new()
	walk.name = "ChapelWalk"
	var game = journey.game
	walk.party = game.members.keys()
	walk.party.erase(game.leader)
	walk.party.push_front(game.leader)
	walk.inside = state.inside
	walk.pixel = state.pixel
	walk.warden_gone = state.warden_gone
	walk.cellar_open = state.route != ""
	walk.resume_pose = state.pose
	walk.investigated.connect(investigate)
	add_child(walk)
	walk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	walk.set_blocked(not state.topic.is_empty())

func switch_palette() -> void:
	state.pixel = not state.pixel
	build_walk()
	journey.draw_screen()

func investigate(id: String) -> void:
	if journey.game.chapel != state or not state.topic.is_empty(): return
	if not walk.can_reach(id,walk.at): return
	state.pose = walk.save_pose()
	journey.act("see:"+id)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("journey_interact") and state.page in ["result","inspect"] and actions.has("step_away"):
		get_viewport().set_input_as_handled()
		journey.act("step_away")

func _text(words: String, parent: Control, pixels := 17, color := Color("#e3d5c6")) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _button(caption: String, callback: Callable, icon: String = "") -> Button:
	var button: Button = journey.button_line(caption,callback,controls)
	button.custom_minimum_size = Vector2(92,39)
	if not icon.is_empty(): Gallery.emblem(button,icon,23)
	return button

func refresh() -> void:
	var game = journey.game
	walk.warden_gone = state.warden_gone
	walk.cellar_open = state.route != ""
	walk.set_blocked(not state.topic.is_empty())
	journey.scroll.scroll_vertical = 0
	journey.notes.scroll_vertical = 0
	var heading: String = Story.STATIONS.get(state.topic,"守夜礼拜堂")
	journey.heading.text = heading+"　·　"+Story.TITLE
	var entry: String = game.history.back() if not game.history.is_empty() else ""
	var caption := state.message
	if state.topic.is_empty():
		if state.stock.is_empty(): caption = "棺木静了。你听见屋檐开始滴水，像有人踮着脚回家。"
		elif state.route != "": caption = "锁开了。顺着红线，去看看礼拜堂里的地下入口。"
		else: caption = "午夜。礼拜堂里只有三口棺材，可你听见了四声敲门。"
	elif state.page == "rhythm" and not state.beat.is_empty():
		var sounds := PackedStringArray()
		for index in state.beat: sounds.append(Story.MARKS[index])
		caption += "　　" + "　·　".join(sounds)
	_text(caption,journey.box,17)
	controls = HFlowContainer.new()
	controls.add_theme_constant_override("h_separation",9)
	journey.box.add_child(controls)
	actions = game.options()
	if state.topic.is_empty():
		_button("换成手绘" if state.pixel else "换成像素",switch_palette,"quill").tooltip_text = "原地换画风，保留位置与所有选择。"
		if not state.stock.is_empty(): _button("听第四声",play_phrase,"candle")
	for key in actions:
		var button := _button(actions[key],journey.act.bind(key),ICONS.get(key,""))
		if key.begins_with("beat:"): button.add_theme_color_override("font_color",MARK_COLORS[int(key.right(1))])
		match key:
			"chapel_fight": button.tooltip_text = Story.WARNING
			"chapel_talk":
				if game.Curses.has(game.members[game.road.speaker],"色欲"):
					button.tooltip_text = "色欲 · 需付 %d 生命" % game.Curses.BLOOD_PRICE
			"wake": button.tooltip_text = "会用掉一枚亡铃的舌头。"
			"step_away":
				if state.page in ["result","inspect"]: button.tooltip_text = journey.prefs.key_text("interact")
	if not state.stock.is_empty():
		rhythm = Control.new()
		rhythm.name = "KnockSequence"
		rhythm.custom_minimum_size = Vector2(100,24)
		journey.details.add_child(rhythm)
		rhythm.draw.connect(draw_phrase)
		_text(state.clues(),journey.details,16,AMBER)
	else:
		rhythm = null
		_text("第四声已息",journey.details,17,AMBER)
	if not state.notice.is_empty():
		if state.page != "result" or state.notice != state.message: _text(state.notice,journey.details,15)
	elif state.topic == "warden" and state.page == "meet":
		if not game.blood_lock and game.Curses.has(game.members[game.road.speaker],"色欲"):
			_text("色欲 · 交流将扣 %d 生命" % game.Curses.BLOOD_PRICE,journey.details,15,Color("#f7ab90"))
		else: _text(Story.WARNING,journey.details,15)
	elif state.topic.is_empty():
		_text("%s 调查　·　Q / R 环视　·　滚轮缩放\n可点击菱形标记前往。" % journey.prefs.key_text("interact"),journey.details,15)
	if entry.begins_with("beat:") or entry.begins_with("see:coffin_"):
		remaining = 0.
		hit(Story.ORDER.find(int(entry.right(1))))
	elif entry in ["wake","descend"]: hit(3)

func play_phrase() -> void:
	next_hit = 0
	remaining = .1

func hit(index: int) -> void:
	lit = index
	clock = .38
	if DisplayServer.get_name() != "headless":
		cue.pitch_scale = [.95,.82,1.23,.54][index]
		cue.play()
	if is_instance_valid(rhythm): rhythm.queue_redraw()

func _process(delta: float) -> void:
	if remaining > 0.:
		remaining -= delta
		if remaining <= 0.:
			hit(next_hit)
			next_hit += 1
			if next_hit < 4: remaining = .74 if next_hit == 3 else .37
	if clock > 0.:
		clock = maxf(0.,clock-delta)
		if is_instance_valid(rhythm): rhythm.queue_redraw()

func draw_phrase() -> void:
	var extent: float = minf(292.,rhythm.size.x-16.)
	var center := 12.
	rhythm.draw_line(Vector2(8,center),Vector2(8+extent,center),Color("#81624c"),1.,true)
	for i in 4:
		var p := Vector2(8.+extent*[.09,.29,.49,.91][i],center)
		var pulse := clock/.38 if i == lit else 0.
		var tint := Color("#856d61")
		if i == 3: tint = Color("#cd645b") if state.route != "" else Color("#a94248")
		elif state.heard.has(Story.ORDER[i]): tint = MARK_COLORS[Story.ORDER[i]]
		var size_px := 5.+pulse*4.
		var points := PackedVector2Array([p+Vector2.UP*size_px,p+Vector2.RIGHT*size_px*.66,p+Vector2.DOWN*size_px,p+Vector2.LEFT*size_px*.66])
		rhythm.draw_colored_polygon(points,tint.lerp(Color.WHITE,pulse))
		if pulse>0.: rhythm.draw_arc(p,9.+4.*(1.-pulse),0.,TAU,28,Color(1.,.8,.55,pulse),1.,true)

func _exit_tree() -> void:
	if is_instance_valid(cue): cue.stop()
