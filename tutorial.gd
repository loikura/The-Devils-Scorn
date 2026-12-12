extends VBoxContainer
## Four disposable rehearsal scenes. None receives a reference to the active journey.
const Gallery := preload("res://gallery.gd")
const Etching := preload("res://table_etching.gd")
const Run := preload("res://core/run.gd")
const Battle := preload("res://core/battle.gd")
const Table := preload("res://core/wager_table.gd")
const Items := preload("res://core/table_items.gd")
const Cards := preload("res://core/table_cards.gd")
const TOPICS := [["路线","Routes"],["事件","Encounters"],["赌博","Wagers"],["战斗","Combat"]]
const GOLD := Color("#f0c68a")
const SPADES_EIGHT := 27
const HEARTS_EIGHT := 26

enum Lesson { ROAD, ENCOUNTER, TABLE, FIGHT }
var compact := false
var topic := Lesson.ROAD
var step := 0
var finished := false
var prefs
var sample: Run
var duel: Table
var combat: Battle
var final_pair: Array = []
var tabs: Array[Button] = []
var picture := Control.new()
var live
var message := Label.new()
var actions := HFlowContainer.new()
var completed := {}
var badge_ready := false
var face_areas: Array[Rect2] = []
var face_down := -1
var face_hover := -1

class Badge extends Button:
	func _get_drag_data(_position: Vector2) -> Variant:
		var preview := TextureRect.new()
		preview.texture = Gallery.item("警徽")
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size = Vector2(68,68)
		set_drag_preview(preview)
		return get_instance_id()

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	var owner_layer := get_parent()
	while owner_layer and not owner_layer is CanvasLayer:
		owner_layer = owner_layer.get_parent()
	if owner_layer and "journey" in owner_layer: compact = owner_layer.journey != null
	add_theme_constant_override("separation",4 if compact else 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var selection := ButtonGroup.new()
	var topics := HBoxContainer.new()
	topics.add_theme_constant_override("separation",8)
	add_child(topics)
	for i in TOPICS.size():
		var tab := Button.new()
		tab.text = prefs.t(TOPICS[i][0],TOPICS[i][1])
		tab.toggle_mode = true
		tab.button_group = selection
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 30 if compact else 40
		tab.pressed.connect(show_lesson.bind(i))
		topics.add_child(tab)
		tabs.append(tab)
	if not compact:
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		picture.custom_minimum_size.y = 230
		picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		picture.clip_contents = true
		picture.draw.connect(paint)
		picture.gui_input.connect(select_face)
		picture.mouse_exited.connect(highlight.bind(-1))
		picture.set_drag_forwarding(Callable(),can_show_badge,drop_badge)
	else:
		picture.hide()
	add_child(picture)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.custom_minimum_size.y = 22 if compact else 48
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size",16 if compact else 18)
	add_child(message)
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("h_separation",10)
	add_child(actions)
	show_lesson(Lesson.ROAD)

func begin() -> void:
	if actions.get_child_count() > 0 and is_visible_in_tree():
		actions.get_child(0).grab_focus()

func action(caption: String,handler: Callable,icon: Texture2D = null) -> Button:
	var button := Badge.new() if icon else Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(92 if compact else 103,32 if compact else 44)
	if icon:
		button.icon = icon
		button.add_theme_constant_override("icon_max_width",32)
	button.pressed.connect(handler)
	actions.add_child(button)
	return button

func show_lesson(index: int) -> void:
	topic = index
	step = 0
	finished = false
	final_pair.clear()
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i==index)
	badge_ready = false
	sample = Run.new(42,"",true)
	match topic:
		Lesson.ROAD, Lesson.ENCOUNTER:
			sample.choose("pick_origin")
			sample.choose("origin:sheriff")
			if topic == Lesson.ENCOUNTER:
				sample.road.x = sample.road.STOPS.cart
				sample.choose("visit:cart")
		Lesson.TABLE:
			duel = Table.new(sample.rng,1,{},{},false,true)
			# A prepared deal with no remaining rival pass. The outcome still goes
			# through the same item, card and tie rules as a regular comparison.
			duel.passes[1] = 0
			duel.hands = [[SPADES_EIGHT,25,HEARTS_EIGHT,24,37,0],[HEARTS_EIGHT,1,4,6,9,15]]
			duel.trays[0] = [Items.STAMP,Items.COIN,Items.KISS,Items.FILE]
		Lesson.FIGHT:
			combat = Battle.new(sample.members,sample.leader,false,sample.rng)
			combat.gate_fight = true
			combat.choose("line:scavenger,sheriff,thief")
			combat.choose("begin")
	if not compact:
		var place: String = sample.road.chapter if sample.road and topic==Lesson.ROAD else "借火驿道"
		var set_name := "train" if topic in [Lesson.ENCOUNTER,Lesson.TABLE] else "battle" if topic==Lesson.FIGHT else "encounter"
		live = preload("res://paper_stage.gd").acquire(picture,place,set_name)
	redraw_practice()

func redraw_practice() -> void:
	face_areas.clear()
	face_down = -1
	highlight(-1)
	for node in actions.get_children():
		actions.remove_child(node)
		node.queue_free()
	if not compact: picture.queue_redraw()
	message.add_theme_color_override("font_color",GOLD if finished else Color("#f2e5d1"))
	if finished:
		completed[topic] = true
		tabs[topic].text = "✓  " + prefs.t(TOPICS[topic][0],TOPICS[topic][1])
		var next := (topic+1)%TOPICS.size()
		if completed.size() < TOPICS.size():
			while completed.has(next): next = (next+1)%TOPICS.size()
			action(prefs.t("继续练习  ·  ","Next  ·  ")+prefs.t(TOPICS[next][0],TOPICS[next][1]),show_lesson.bind(next))
		action(prefs.t("再试一次","Try again"),show_lesson.bind(topic))
	else:
		match topic:
			Lesson.ROAD: route_prompt()
			Lesson.ENCOUNTER: badge_prompt()
			Lesson.TABLE: table_prompt()
			Lesson.FIGHT: battle_prompt()
	begin()

func finish(result: String) -> void:
	message.text = result
	finished = true
	redraw_practice()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or finished or not event is InputEventKey or not event.pressed or event.echo: return
	if topic == Lesson.ROAD:
		if step==0 and event.is_action_pressed("journey_walk_right") or step==1 and event.is_action_pressed("journey_interact"):
			get_viewport().set_input_as_handled()
			advance()
	elif topic == Lesson.ENCOUNTER and step==1 and event.is_action_pressed("journey_inventory"):
		get_viewport().set_input_as_handled()
		badge_ready = true
		redraw_practice()

func advance() -> void:
	step += 1
	redraw_practice()

func highlight(index: int) -> void:
	if face_hover == index: return
	face_hover = index
	picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index>=0 else Control.CURSOR_ARROW
	picture.queue_redraw()

func select_face(event: InputEvent) -> void:
	if face_areas.is_empty() or not event is InputEventMouse: return
	var index := -1
	for i in face_areas.size():
		if face_areas[i].has_point(event.position):
			index = i
			break
	highlight(index)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			face_down = index
		elif index>=0 and index==face_down:
			picture.accept_event()
			actions.get_child(index).pressed.emit()

func route_prompt() -> void:
	match step:
		0:
			var key: String = prefs.key_text("walk_right")
			if prefs.language == "zh": key = key.replace("Right","→")
			message.text = prefs.t("第一章由系统选定。按 %s 向右走，靠近章末岔路。","The first chapter is drawn for you. Press %s to approach the fork.")%key
			action(prefs.t("走向岔路","Approach fork"),advance)
		1:
			message.text = prefs.t("探索时可用中键拖动或 Q / R 环视。现在按 %s 互动。","Orbit with the middle mouse or Q / R during exploration. Press %s to interact now.")%prefs.key_text("interact")
			action(prefs.t("查看路牌","Read sign"),advance)
		2:
			sample.stage = Run.Stage.CHAPTER_CHOICE
			message.text = prefs.t("继续前行，还是折回去看看？","Press on or double back?")
			action(prefs.t("翻回旧章","Revisit"),travel.bind("return_chapter"))
			for region in sample.chapters.offered:
				action(prefs.word(region),travel.bind("chapter:"+region))

func travel(choice: String) -> void:
	var before: int = sample.members[sample.leader].fear
	if not sample.choose(choice): return
	if choice == "return_chapter":
		var gain: int = sample.members[sample.leader].fear-before
		finish(prefs.t("队长怯懦 +%d。旧章记得交易和生死，遗落的怀表却已消失。","Leader fear +%d. Past trades and deaths persist. The lost watch is gone.")%gain)
	else:
		finish(prefs.t("踏入%s。每推进一章，敌人都会变强。","You enter %s. Enemies grow stronger with each chapter.")%prefs.word(sample.road.chapter))

func badge_prompt() -> void:
	if step==0:
		message.text = prefs.t("车门开了。你是警长，先让走私犯把货摆上桌。","You are the sheriff. Get the smuggler to show her goods.")
		action(prefs.t("交易","Trade"),trade)
	else:
		var shortcut: String = prefs.key_text("inventory")
		if badge_ready:
			message.text = prefs.t("行囊里有一枚警徽。点它出示身份。","There is a badge in your bag. Select it to identify yourself.")
		elif compact:
			message.text = prefs.t("点警徽，或按 %s 从行囊取出它。","Select the badge, or press %s to find it in your bag.")%shortcut
		else:
			message.text = prefs.t("把警徽拖上桌，或按 %s 从行囊使用。","Drag your badge onto the counter or press %s to find it in your bag.")%shortcut
		action(prefs.t("出示警徽" if badge_ready else "警徽","Show badge" if badge_ready else "Badge"),show_badge,Gallery.item("警徽"))

func trade() -> void:
	if sample.choose("trade"): advance()

func can_show_badge(_at: Vector2,data: Variant) -> bool:
	return topic==Lesson.ENCOUNTER and step==1 and not finished and data is int and actions.get_child_count()>0 and data==actions.get_child(0).get_instance_id()

func drop_badge(at: Vector2,data: Variant) -> void:
	if can_show_badge(at,data): show_badge()

func show_badge() -> void:
	if sample.choose("badge"):
		finish(prefs.t("走私犯交出整箱货。用物耗尽最后一点耐心时，先结算再收桌。","The smuggler hands over the crate. An item resolves before the last point of patience ends a meeting."))

func table_prompt() -> void:
	match duel.phase:
		Table.Phase.DRAFT:
			message.text = prefs.t("每轮四件选一。想把方片变成黑桃，就拿印章。","Choose one of four items each round. The stamp turns diamonds into spades.")
			for i in 4:
				var item: String = duel.trays[0][i]
				var pick := action(prefs.word(item),take_item.bind(i))
				pick.tooltip_text = Items.SHORT[item]
		Table.Phase.PICK:
			message.text = prefs.t("选一张扣下。试试黑桃 8，或用方片 8 配印章。","Play one card face down. Try the eight of spades or pair the eight of diamonds with the stamp.")
			for card in duel.hands[0]:
				action(Cards.label(card),play_card.bind(card))
		Table.Phase.COMPARE:
			message.text = prefs.t("已扣下 %s。对方没机会跳过，你可以开牌，或消耗一次跳过。","You played %s. Your rival has no passes. Reveal the cards or spend a pass.")%Cards.label(duel.selected[0])
			action(prefs.t("开牌","Reveal"),resolve.bind(false))
			for item in duel.bags[0]:
				if duel.can_choose("reveal:"+item):
					var tool := action(prefs.t("使用","Use ")+prefs.word(item),use_item.bind(item))
					tool.tooltip_text = Items.SHORT[item]
			action(prefs.t("跳过","Pass"),resolve.bind(true))

func take_item(index: int) -> void:
	if not duel.choose("take_%d"%index): return
	duel.trays[1][duel.choices[1]] = Items.SCOPE
	duel.choose("cards")
	redraw_practice()

func play_card(face: int) -> void:
	if duel.choose("play_%d"%face): redraw_practice()

func use_item(item: String) -> void:
	if duel.choose("reveal:"+item):
		redraw_practice()
		message.text = prefs.word(item)+"   "+Items.SHORT[item]

func resolve(skip: bool) -> void:
	if not skip: final_pair = [duel.revealed_card(0),duel.revealed_card(1)]
	if not duel.choose("skip" if skip else "compare"): return
	if skip:
		finish(prefs.t("双方各弃一张，谁也没得分。你只剩五张牌，跳过次数已经用完。","Both cards are discarded. Neither side scores. Five cards remain and you are out of passes."))
	elif duel.ties:
		finish(prefs.t("同为红桃 8，平局。双方各补一张，重比这一轮。","Two eights of hearts. Each player draws a card and replays the round."))
	else:
		var verdict: String = prefs.t("你赢了","You win") if duel.won else prefs.t("对方赢了","Opponent wins")
		finish(prefs.t("%s 对 %s，%s。先比点数，同点看黑桃、红桃、方片、梅花。","%s vs %s. %s. Rank first, then spades, hearts, diamonds and clubs.")%[Cards.label(final_pair[0]),Cards.label(final_pair[1]),verdict])

func battle_prompt() -> void:
	if step==0:
		message.text = prefs.t("三人列阵。前排有 3 点行动，先花 1 点防御。","In a party of three, the front fighter starts with 3 AP. Spend one to defend.")
		action(prefs.t("防御一次","Defend"),defend)
	else:
		message.text = prefs.t("护盾 +%d，剩余 %d 点。可以连续出手，也能提前结束。","Gained %d guard. %d AP left. Act again or end your turn early.")%[combat.units.scavenger.guard,combat.ap]
		action(prefs.t("攻击一次","Attack"),end_turn.bind("basic:boss"))
		action(prefs.t("收手","End turn"),end_turn.bind("end_turn"))

func defend() -> void:
	if combat.choose("defend"): advance()

func end_turn(choice: String) -> void:
	if not combat.choose(choice): return
	var result: String = prefs.t("已交棒。","Turn ended. ") if choice=="end_turn" else prefs.t("普攻后还剩 %d 点。","%d AP left after attacking. ")%combat.ap
	finish(result+prefs.t("前排 3 点，中排 4 点，后排或独行 5 点。","Front 3 AP, middle 4 AP, rear or solo 5 AP."))

func paint() -> void:
	face_areas.clear()
	var size_ := picture.size
	var portrait_height := minf(size_.y,size_.x*.4)
	var center := size_*.5
	var art := Etching.new(picture,1.)
	if not live: return
	var ground := 1.-31./size_.y if topic==Lesson.FIGHT else .904
	var span := clampf(size_.x/size_.y*4.6,8.5,14.5)
	live.scene(picture,span,ground,.16)
	match topic:
		Lesson.ROAD:
			var gate: Node3D = live.scenery("gate")
			var factor := clampf(live.focal_height*.204,.55,1.26)
			gate.position=Vector3(.191*span,0,6.27*factor)
			gate.scale=Vector3.ONE*factor
			var x := .27 if step==0 or (finished and sample.road.revisited) else .52
			live.puppet("hero","sheriff",size_*Vector2(x,ground),portrait_height*.69,.64)
		Lesson.ENCOUNTER:
			live.puppet("host","smuggler",size_*Vector2(.48,ground),portrait_height*.831,-.1)
			if step==1:
				picture.draw_rect(Rect2(0,size_.y-52,size_.x,52),Color("#241821e6"))
				var symbol := Gallery.item("警徽") if finished or badge_ready else Gallery.texture("cache")
				Gallery.standing(picture,symbol,size_*Vector2(.70,.985),portrait_height*.45)
		Lesson.TABLE:
			picture.draw_rect(Rect2(Vector2.ZERO,size_),Color("#15252bd8"))
			if finished and final_pair.is_empty():
				art.eye(center,48,GOLD)
			elif finished or duel.phase==Table.Phase.COMPARE:
				var first: int = final_pair[0] if finished else duel.selected[0]
				art.playing_card(Rect2(center+Vector2(-132,-84),Vector2(116,168)),first,true,false)
				var back := Rect2(center+Vector2(16,-84),Vector2(116,168))
				if finished: art.playing_card(back,final_pair[1],true,false)
				else: art.card_back(back)
			elif duel.phase==Table.Phase.DRAFT:
				var pitch := minf(184.,(size_.x-16)/4.)
				for i in 4:
					var name_: String = duel.trays[0][i]
					var area := Rect2(center+Vector2((i-2.)*pitch+5,-72),Vector2(pitch-10,144))
					face_areas.append(area)
					art.item_plate(area,name_,prefs.word(name_),i==face_hover,false)
			else:
				var pitch := minf(117.,(size_.x-16)/6.)
				for i in 6:
					var area := Rect2(center+Vector2((i-3.)*pitch+5,-81),Vector2(pitch-10,162))
					face_areas.append(area)
					if face_hover==i: area.position.y-=6
					art.playing_card(area,duel.hands[0][i],true,i==face_hover)
		Lesson.FIGHT:
			for i in 3:
				var id: String = combat.formation[i]
				var x := size_.x*(.43-.14*i)
				live.puppet(id,id,Vector2(x,size_.y-31),minf(portrait_height*.76,size_.x*.174),.64)
				var points: int = combat.ap if id == combat.turn else combat.units[id].max_ap
				for pip in points:
					art.diamond(Vector2(x+15*(pip-(points-1)*.5),size_.y-16),5,8,GOLD)
			live.puppet("guard","guard",size_*Vector2(.71,ground),portrait_height*.789,-.64)
	picture.draw_rect(Rect2(Vector2.ZERO,size_),Color("#8b6d50"),false,1.6)
