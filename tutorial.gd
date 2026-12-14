extends VBoxContainer
## Four disposable stories, driven through the same Run.choose() as a campaign.
## The rewind button rebuilds our fixed deal and plays only this lesson's inputs.
const Gallery := preload("res://gallery.gd")
const Etching := preload("res://table_etching.gd")
const Run := preload("res://core/run.gd")
const Battle := preload("res://core/battle.gd")
const Table := preload("res://core/wager_table.gd")
const Items := preload("res://core/table_items.gd")
const Cards := preload("res://core/table_cards.gd")
const Board := preload("res://tutorial_board.gd")
const TOPICS := [["路线","Routes"],["事件","Encounters"],["赌博","Wagers"],["战斗","Combat"]]
const LENGTHS := [11,8,12,15]
const GOLD := Color("#f0c68a")
const WEAR := "wear:sheriff:sheriff:"+Run.Chapters.WATCH
const LINE := "line:scavenger,sheriff,thief"
const INK := Color("#f4e8db")

enum Lesson { ROAD, ENCOUNTER, TABLE, FIGHT }
var compact := false
var topic := Lesson.ROAD
var step := 0
var finished := false
var prefs
var sample: Run
var duel: Table
var combat: Battle
var tabs: Array[Button] = []
var picture := Board.new()
var message := Label.new()
var feedback := Label.new()
var counter := Label.new()
var actions := HFlowContainer.new()
var completed := {}
var history: Array[String] = []
var bookmarks := {}
var previous := Button.new()
var primary: Button
var host_layer
var dock_top := 0.
var revision := 0
var waiting := ""
var tip := ""
var shortcut := ""
var practice_panel: Control

class Badge extends Button:
	func _get_drag_data(_at: Vector2) -> Variant:
		var preview := TextureRect.new()
		preview.texture = Gallery.item("警徽")
		preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size = Vector2(68,68)
		set_drag_preview(preview)
		return get_instance_id()

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	host_layer = get_parent()
	while host_layer and not host_layer is CanvasLayer:
		host_layer = host_layer.get_parent()
	# Borrow enough height to run exactly the same exercises in the pause menu.
	if compact and host_layer and "panel" in host_layer:
		practice_panel = host_layer.panel
		dock_top = practice_panel.anchor_top
		practice_panel.anchor_top = .06
	add_theme_constant_override("separation",7)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var topics := HBoxContainer.new()
	topics.add_theme_constant_override("separation",8)
	add_child(topics)
	for i in TOPICS.size():
		var tab := Button.new()
		tab.text = prefs.t(TOPICS[i][0],TOPICS[i][1])
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y = 37
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.pressed.connect(resume_lesson.bind(i))
		topics.add_child(tab)
		tabs.append(tab)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	counter.add_theme_color_override("font_color",GOLD)
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(counter)
	previous.text = prefs.t("上一步","Back one step")
	previous.pressed.connect(rewind)
	row.add_child(previous)
	var reset := Button.new()
	reset.text = prefs.t("重练本课","Restart lesson")
	reset.pressed.connect(func(): show_lesson(topic))
	row.add_child(reset)
	add_child(row)
	picture.guide = self
	picture.custom_minimum_size.y = 228
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.clip_contents = true
	picture.set_drag_forwarding(Callable(),can_show_badge,drop_badge)
	add_child(picture)
	for line in [message,feedback]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size",19 if line==message else 16)
		line.add_theme_color_override("font_color",INK if line==message else GOLD)
		add_child(line)
	actions.alignment = FlowContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("h_separation",9)
	add_child(actions)
	show_lesson(Lesson.ROAD)

func _exit_tree() -> void:
	if is_instance_valid(practice_panel): practice_panel.anchor_top = dock_top
	picture.guide = null

func begin() -> void:
	if is_instance_valid(primary) and is_visible_in_tree(): primary.grab_focus()

func scenario() -> void:
	duel = null
	combat = null
	# Seed 3 gives a regular guard opener. Only the exercise's starting inventory,
	# roster and two demonstration hands are prepared, never hits or scores.
	sample = Run.new(3,"",true)
	sample.choose("pick_origin")
	sample.choose("origin:scavenger" if topic==Lesson.FIGHT else "origin:sheriff")
	match topic:
		Lesson.ENCOUNTER:
			sample.members.thief = Run.Characters.make("thief",sample.rng)
			sample.choose("speak:thief")
			visit("cart")
		Lesson.TABLE:
			visit("cart")
		Lesson.FIGHT:
			sample.members.sheriff = Run.Characters.make("sheriff",sample.rng)
			sample.members.thief = Run.Characters.make("thief",sample.rng)
			sample.receive("thief",[Run.Chapters.WATCH])
			sample.choose("wear:thief:thief:"+Run.Chapters.WATCH)
			visit("gate")

func place_at(area,stop: String) -> void:
	area.set_point(area.site(stop))

func visit(stop: String) -> bool:
	place_at(sample.road.fork_map if stop=="fork_out" else sample.road,stop)
	return sample.choose("visit:"+stop)

func show_lesson(index: int) -> void:
	topic = index
	history.clear()
	scenario()
	refresh()

func resume_lesson(index: int) -> void:
	if index==topic and waiting.is_empty():
		begin()
		return
	topic = index
	history.assign(bookmarks.get(index,[]))
	rebuild()

func rewind() -> void:
	if history.is_empty() and waiting.is_empty(): return
	if waiting.is_empty(): history.pop_back()
	rebuild()

func rebuild() -> void:
	scenario()
	for command in history:
		if not apply_command(command):
			show_lesson(topic)
			return
	refresh()

func apply_command(id: String) -> bool:
	match id:
		"@walk": place_at(sample.road,"cabinet")
		"@left": sample.road.heading = -PI/8.
		"@right": sample.road.heading = PI/8.
		"@fork":
			# Skip the three roadside encounters taught in the other lessons.
			sample.road.progress = 2
			for stop in ["gate","toll","bell_warden"]:
				sample.road.creatures.resolve(stop,false)
			return visit("boss")
		_:
			if id.begins_with("@"): return true
			if id.begins_with("visit:"): return visit(id.trim_prefix("visit:"))
			if not sample.choose(id): return false
			if id=="gate_battle": combat = sample.battle
			if id=="sheriff":
				duel = sample.table
				# The rival cannot skip, so the teaching hand always shows the suit rule.
				duel.passes[1] = 0
				duel.hands = [[27,25,26,24,37,0],[26,1,4,6,9,45]]
				duel.trays[0] = [Items.STAMP,Items.COIN,Items.KISS,Items.FILE]
			if id.begins_with("take_"):
				# All four are legal offers. Nothing changes a pass or the rival's heart.
				duel.trays[1] = [Items.SCOPE,Items.TICKET,Items.GLOVE,Items.FILE]
				duel.choices[1] = 0
			if id=="skip": duel.trays[0] = [Items.COIN,Items.FILE,Items.OBIT,Items.VEIL]
	return true

func submit(id: String, version: int = -1) -> void:
	if (version != -1 and version != revision) or not waiting.is_empty(): return
	if id=="@again": show_lesson(topic); return
	if id=="@next":
		var next := (topic+1)%TOPICS.size()
		while completed.has(next) and completed.size()<TOPICS.size(): next = (next+1)%TOPICS.size()
		resume_lesson(next)
		return
	if id=="@close":
		if host_layer and host_layer.has_method("back"): host_layer.back()
		return
	if topic==Lesson.ROAD and id in ["@walk","visit:watch","visit:fork_out"]:
		var target := "cabinet" if id=="@walk" else id.trim_prefix("visit:")
		waiting = id
		feedback.text = prefs.t("正在前往地标。路上若被拦下，先处理遭遇。","Walking to the landmark. A blockade interrupts travel.")
		for b in actions.get_children(): b.disabled = true
		previous.disabled = false
		picture.walk(target)
		return
	commit(id)

func arrived() -> void:
	if waiting.is_empty(): return
	var id := waiting
	waiting = ""
	commit(id)

func commit(id: String) -> void:
	if not apply_command(id):
		refresh()
		warn(prefs.t("这一步无法结算。请退回上一步重试。","That action is unavailable. Go back one step to retry."))
		return
	history.append(id)
	refresh()

func refresh() -> void:
	revision += 1
	waiting = ""
	shortcut = ""
	bookmarks[topic] = history.duplicate()
	step = history.size()
	finished = step==LENGTHS[topic]
	previous.disabled = history.is_empty()
	primary = null
	for node in actions.get_children():
		actions.remove_child(node)
		node.queue_free()
	if finished: completed[topic] = true
	for i in TOPICS.size():
		tabs[i].text = ("✓  " if completed.has(i) else "")+prefs.t(TOPICS[i][0],TOPICS[i][1])
		tabs[i].add_theme_color_override("font_color",GOLD if i==topic else INK)
		if i==topic:
			var active := tabs[i].get_theme_stylebox("hover").duplicate()
			tabs[i].add_theme_stylebox_override("normal",active)
		else: tabs[i].remove_theme_stylebox_override("normal")
	feedback.add_theme_color_override("font_color",GOLD)
	message.add_theme_color_override("font_color",INK)
	match topic:
		Lesson.ROAD: route_prompt()
		Lesson.ENCOUNTER: encounter_prompt()
		Lesson.TABLE: table_prompt()
		Lesson.FIGHT: battle_prompt()
	if finished:
		if completed.size()==TOPICS.size():
			option(prefs.t("结束练习","Finish practice"),"@close")
		else:
			var next := (topic+1)%TOPICS.size()
			while completed.has(next): next = (next+1)%TOPICS.size()
			option(prefs.t("下一课 · ","Next · ")+prefs.t(TOPICS[next][0],TOPICS[next][1]),"@next")
		option(prefs.t("再试一次","Try again"),"@again")
	picture.present()
	begin()

func explain(title: String, task: String, result: String) -> void:
	var progress := "%02d / %02d" % [mini(step+1,LENGTHS[topic]),LENGTHS[topic]]
	if finished: progress = prefs.t("完成  %d / 4","Done  %d / 4") % completed.size()
	counter.text = progress+"    ·    "+title
	message.text = task
	tip = result
	feedback.text = tip

func warn(line: String) -> void:
	feedback.text = line
	feedback.add_theme_color_override("font_color",Color("#ffa89c"))
	begin()

func option(caption: String, id: String, reason := "", icon := "") -> Button:
	var b := Badge.new() if id=="badge" else Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(90,40)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.set_meta("practice_action",id)
	if icon!="": Gallery.emblem(b,icon,24)
	if id=="badge" or id==WEAR:
		b.icon = Gallery.item("警徽" if id=="badge" else Run.Chapters.WATCH)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_constant_override("icon_max_width",30)
	if reason.is_empty():
		b.pressed.connect(submit.bind(id,revision))
		b.add_theme_color_override("font_color",GOLD)
		if primary==null: primary = b
	else:
		b.pressed.connect(warn.bind(reason))
		b.tooltip_text = reason
	actions.add_child(b)
	return b

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or finished or not waiting.is_empty(): return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.is_action_pressed("ui_cancel"): return
	if topic==Lesson.ROAD and step==3 and event.keycode in [KEY_Q,KEY_R]:
		get_viewport().set_input_as_handled()
		submit("@left" if event.keycode==KEY_Q else "@right")
	elif shortcut!="" and event.is_action_pressed("journey_"+shortcut):
		get_viewport().set_input_as_handled()
		primary.pressed.emit()

func can_show_badge(_at: Vector2,data: Variant) -> bool:
	return topic==Lesson.ENCOUNTER and step==5 and data is int and data==primary.get_instance_id()

func drop_badge(at: Vector2,data: Variant) -> void:
	if can_show_badge(at,data): submit("badge")

func route_prompt() -> void:
	var road := sample.road
	var cabinet: String = prefs.word(road.stop_name("cabinet"))
	match step:
		0:
			shortcut = "walk_right"
			var key: String = prefs.key_text(shortcut)
			if prefs.language=="zh": key = key.replace("Right","→").replace("Left","←")
			explain(prefs.t("走近地标","Approach a landmark"),prefs.t("按 %s 或点「向前走」，让警长靠近%s。","Press %s or choose Walk to approach %s.")%[key,cabinet],prefs.t("练习不影响正式旅程。按住移动键左右走，W / S 控制远近。","Practice is separate from your journey. Use your movement keys for left and right, W / S for depth."))
			option(prefs.t("向前走","Walk"),"@walk")
		1:
			shortcut = "interact"
			explain(prefs.t("停下互动","Interact"),prefs.t("到了。按 %s 或点「查看橱窗」。","You’re close. Press %s or inspect the case.")%prefs.key_text(shortcut),prefs.t("走近时才可以互动。直接点场景里的地标，也能自动走过去。","You must be close to interact. Clicking a landmark also walks you there."))
			option(prefs.t("查看橱窗","Inspect case"),"visit:cabinet")
		2:
			explain(prefs.t("先看再买","Look before buying"),prefs.t("三件只能拿一件。这次先把橱窗合上。","Only one item is yours to take. Close the case for now."),prefs.t("不花钱就能离开，再回来时货物和价格都不变。","Leave for free. Both stock and prices stay the same."))
			option(prefs.t("合上橱窗","Close case"),"shut_case")
		3:
			explain(prefs.t("环视","Orbit"),prefs.t("按 Q 或 R，转动镜头看看这条路。","Press Q or R to rotate the view."),prefs.t("正式探索还可以按住鼠标中键拖动，用滚轮调远近。","In the field, drag with the middle mouse button or scroll to zoom."))
			option(prefs.t("向左转","Orbit left"),"@left")
			option(prefs.t("向右转","Orbit right"),"@right")
		4:
			shortcut = "map"
			explain(prefs.t("找目的地","Find a destination"),prefs.t("按 %s 打开地图，找一块被人遗落的怀表。","Press %s to open the map. Look for the lost watch.")%prefs.key_text(shortcut),prefs.t("镜头转动不会改变人物位置。","The camera turned. Your party stayed put."))
			option(prefs.t("地图","Map"),"@map")
		5:
			explain(prefs.t("选择目的地","Set a destination"),prefs.t("选「遗落的怀表」，让警长自己走过去。","Choose Lost Watch to walk there automatically."),prefs.t("进入章末岔路后，留在地上的怀表会消失。","A watch left behind disappears when you reach the chapter fork."))
			for stop in ["cart","watch","gate"]:
				option(prefs.word(road.stop_name(stop)),"visit:"+stop,"" if stop=="watch" else prefs.t("这次先找怀表。进了章末岔路，就来不及捡了。","Find the watch first. It won’t wait past the fork."))
		6:
			shortcut = "inventory"
			explain(prefs.t("收好失物","Inspect your find"),prefs.t("怀表已经收好。按 %s 打开行囊。","Got it! Press %s to open the bag.")%prefs.key_text(shortcut),prefs.t("捡到技能道具后，还要给一个人装备它。","Finding a skill item is the first step. Equip it on a party member."))
			option(prefs.t("行囊","Bag"),"@bag")
		7:
			explain(prefs.t("技能道具","Skill item"),prefs.t("把怀表放进警长的技能道具栏。","Equip the watch in the sheriff’s skill slot."),prefs.t("每人有一个技能道具栏和两个配饰栏。配饰被动生效。","One skill slot and two accessory slots per person. Accessories are passive."))
			option(prefs.t("装备怀表","Equip watch"),WEAR)
		8:
			explain(prefs.t("通过本章","Reach the fork"),prefs.t("下一段从守关者让路后开始。进入章末岔路。","Skip ahead to the cleared road. Enter the chapter fork."),prefs.t("已学会「此刻归你」。战斗课会教你怎样用怀表把回合交给队友。","Turn Gift unlocked. You’ll use the watch to give an ally a turn in Combat."))
			option(prefs.t("前往岔路","Go to fork"),"@fork")
		9:
			explain(prefs.t("岔路","At the fork"),prefs.t("这里没有强制遭遇。走向出口，看看下一章能去哪。","Nothing here is mandatory. Walk to the exit to see the next chapters."),prefs.t("有时能遇见驿站或酒馆。想赌一次代价，也可以去祭坛。","An inn or tavern may appear here. The shrine offers riskier deals."))
			option(prefs.t("走向出口","Walk to exit"),"visit:fork_out")
		10:
			explain(prefs.t("前进或回访","Forward or back"),prefs.t("选一章前进，或增加 5 点队长怯懦，翻回旧章。","Choose a new chapter or return at the cost of 5 leader fear."),prefs.t("新章敌人更强。回访保留买卖与生死，偶尔能捡到撤销上一步的悔笔。","Enemies grow stronger in later chapters. Old chapters remember trades and deaths, and may hold an undo item."))
			for region in sample.chapters.offered: option(prefs.word(region),"chapter:"+region)
			option(prefs.t("翻回旧章","Revisit"),"return_chapter")
		_:
			var result: String = prefs.t("你回到了%s，队长怯懦升到 %d。","Back in %s. Leader fear is now %d.")%[prefs.word(road.chapter),sample.members.sheriff.fear] if road.revisited else prefs.t("你进入了第二章「%s」。","You reached chapter two, %s.")%prefs.word(road.chapter)
			explain(prefs.t("路线完成","Routes complete"),result,prefs.t("旅程从随机章节开始。走完三或四个普通章节，最后在两个终章中选一个。","Start in a random chapter. After three or four regular chapters, choose one of two finales."))

func doors(expected: String,reason: String) -> void:
	for row in [["cart_fight","战斗","Fight","attack"],["trade","交易","Trade","trade"],["talk","交流","Talk","talk"],["cart_wager","赌博","Wager","wager"],["road_leave","离开","Leave","escape"]]:
		option(prefs.t(row[1],row[2]),row[0],"" if row[0]==expected else reason,row[3])

func encounter_prompt() -> void:
	var patience: int = sample.road.patience.cart
	match step:
		0:
			explain(prefs.t("火车上的生意","On the train"),prefs.t("扒手和警长遇到了走私犯。先由扒手「交流」。","The pickpocket and sheriff meet a smuggler. Choose Talk as the pickpocket."),prefs.t("这次的目标是过岗哨，全程不动武、不花钱。","Get through the checkpoint without fighting or spending coins."))
			doors("talk",prefs.t("先点交流打听消息。一旦打伤对方，就没有耐心再谈了。","Talk first. Injuring your host ends negotiations."))
		1:
			explain(prefs.t("收集情报","Gather intel"),prefs.t("问清楚守卫什么时候换班。","Ask when the watch changes."),prefs.t("情报会作为物品留在打听消息的人身上。","Intel stays in the bag of the person who learned it."))
			option(prefs.t("聊聊晚饭","Ask about supper"),"meal",prefs.t("晚饭可能引出别的机会。这次我们要的是交班消息。","Supper opens other opportunities. We need the watchword."))
			option(prefs.t("打听交班","Ask about the watch"),"tip")
		2:
			explain(prefs.t("换一种谈法","Change tack"),prefs.t("暗号已放进扒手的行囊。现在点「交易」。","The pickpocket has the watchword. Choose Trade."),prefs.t("交流能套出情报，交易才能让走私犯把货摆上桌。","Talk uncovers clues. Trade puts the cargo on the table."))
			option(prefs.t("交易","Trade"),"trade","","trade")
		3:
			explain(prefs.t("换人出面","Switch speakers"),prefs.t("扒手没有警徽。换警长出面，再看对方的耐心。","The pickpocket has no badge. Switch to the sheriff and watch patience."),prefs.t("目前耐心 %d。交流或交易时，每次换人消耗 1 点耐心。","Patience %d. Each speaker change during talk or trade costs 1.")%patience)
			option(prefs.t("换警长出面","Switch to sheriff"),"speak:sheriff")
		4:
			shortcut = "inventory"
			explain(prefs.t("检查行囊","Check the bag"),prefs.t("现在轮到警长。按 %s 从行囊取出警徽。","The sheriff is speaking. Press %s to find the badge.")%prefs.key_text(shortcut),prefs.t("换人后耐心从 %d 降到 %d。开行囊不会扣耐心。","Patience fell from %d to %d. Opening the bag is free.")%[patience+1,patience])
			option(prefs.t("行囊","Bag"),"@bag")
		5:
			explain(prefs.t("出示身份","Show your authority"),prefs.t("点「出示警徽」，也可以把警徽拖到桌上。","Select Show badge or drag the badge onto the table."),prefs.t("用物消耗 1 点耐心。如果用光最后一点，先结算这件物品再收桌。","Items cost 1 patience. An item resolves before the last point closes the table."))
			option(prefs.t("出示警徽","Show badge"),"badge")
		6:
			explain(prefs.t("检查战果","Check the haul"),prefs.t("走私犯被捕。带上没收的铜钥匙，去无声岗哨。","Smuggler arrested. Take the confiscated brass key to the checkpoint."),prefs.t("警长收下整箱货，没花一分钱。耐心剩 %d。","The sheriff took the whole crate for free. %d patience left.")%patience)
			option(prefs.t("前往岗哨","Visit checkpoint"),"visit:gate")
		7:
			explain(prefs.t("物品开路","A key fits the lock"),prefs.t("守卫不肯说话。警长有钥匙，试试侧门。","The guard is silent. Use the sheriff’s key at the side gate."),prefs.t("同一关有多种解法。换成带着交班暗号的扒手，也能通过这里。","The pickpocket’s watchword would also work here."))
			option(prefs.t("战斗","Fight"),"gate_battle",prefs.t("打赢也能过，但钥匙可以避免战损。","A fight works, but the key avoids injuries."),"attack")
			option(prefs.t("用铜钥匙开侧门","Unlock side gate"),"side_gate")
		_:
			explain(prefs.t("事件完成","Encounters complete"),prefs.t("你绕过守卫，全员毫发无伤。","Everyone passed unharmed."),prefs.t("遇到新人物，先看谁在谈、行囊里有什么、对方还剩多少耐心。","At each encounter, check who is speaking, what they carry and how patient the host is."))

func table_prompt() -> void:
	match step:
		0:
			explain(prefs.t("换一种结局","Another outcome"),prefs.t("回到那列火车。这次先选「赌博」。","Back on the train. This time choose Wager."),prefs.t("先选怎样解决这次遭遇，进了牌局再选谁上桌。","Choose how to approach the encounter before choosing a player."))
			doors("cart_wager",prefs.t("想和对手比牌，要先点「赌博」。","Choose Wager to challenge your host."))
		1:
			explain(prefs.t("谁来上桌","Take a seat"),prefs.t("请队长警长上桌。这场谁先得 1 分谁赢。","Seat the sheriff. The first player to score one point wins."),prefs.t("选人不扣耐心。队员可能因怯懦拒绝，队长可以自己上。","Seating costs no patience. Allies may refuse out of fear. The leader can play."))
			option(prefs.t("警长","Sheriff"),"sheriff")
		2,6:
			var first := step==2
			if first:
				explain(prefs.t("练习选物","Practice draft"),prefs.t("正式对局每轮四选二。练习先只拿「黑桃印章」。","In play, pick two of four. For practice, take just the Spade Stamp."),prefs.t("普通赌局每人 6 张手牌，最多 3 轮，各有 1 次跳过。练习用固定牌。","Normal wagers deal 6 cards each, with up to 3 rounds and 1 pass each. This deal is prepared."))
			else:
				explain(prefs.t("留住了印章","The stamp survived"),prefs.t("练习第二轮也只选一件。拿垫底铜板备用。","Round two. Take the Copper Shim for later."),prefs.t("双方各弃 1 张，没有得分。印章还在，跳过次数用完了。","Each discarded a card. No points. You kept the stamp but spent your pass."))
			for i in 4:
				var item: String = duel.trays[0][i]
				var hint := Etching.item_hint(item,prefs)
				var b := option(prefs.word(item),"take_%d"%i,"" if i==0 else hint+prefs.t(" 试试左边第一件。"," Try the leftmost item."))
				b.tooltip_text = hint
		3,7:
			explain(prefs.t("观察对家","Read your rival"),prefs.t("这四件是对方的候选。看完点「出牌」。","These four belong to your rival’s offer. Select Play cards."),prefs.t("能看见候选，不代表知道对方拿了哪一件。","You can see the offer, but the pick stays secret.") if step==3 else prefs.t("普通牌先比点数。相同点数时，黑桃 ＞ 红桃 ＞ 方片 ＞ 梅花。","Rank first. Ties break by spades, hearts, diamonds, then clubs."))
			option(prefs.t("出牌","Play cards"),"cards")
		4,8:
			var cheap := step==4
			if cheap:
				explain(prefs.t("先扣一张","Play face down"),prefs.t("这轮准备跳过，先扣下最小的梅花 2。","Plan to pass this round. Play your lowest card, the two of clubs."),prefs.t("双方先各出 1 张暗牌，再决定要不要比大小。","Each player commits one face-down card before deciding whether to compare."))
			else:
				explain(prefs.t("主动设局","Set up the stamp"),prefs.t("这次扣下方片 8，准备给它换花色。","Now play the eight of diamonds to set up your stamp."),prefs.t("如果点数和花色完全相同，双方各补一张，重比这一轮。","Identical cards mean a tie. Each player draws one card and replays that round."))
			for i in duel.hands[0].size():
				var card: int = duel.hands[0][i]
				var reason: String = prefs.t("跳过也会弃牌，别浪费大牌。选梅花 2。","Passing costs the card too. Save high cards and use ♣2.") if cheap else prefs.t("印章只能改变方片。选方片 8。","The stamp only changes diamonds. Choose ♦8.")
				option(Cards.label(card),duel.slot_action(i),"" if card==(0 if cheap else 25) else reason)
		5:
			explain(prefs.t("让对方白出一张","Burn a rival card"),prefs.t("梅花 2 已经扣下。点「跳过」，留下印章。","Your ♣2 is down. Pass now and save the stamp."),prefs.t("正常跳过不比大小，双方仍消耗本轮出的牌和已用道具。","A normal pass avoids comparison, but both cards and used items are spent."))
			option(prefs.t("开牌","Reveal"),"compare",prefs.t("梅花 2 风险太高。留印章，点跳过。","♣2 is risky. Keep the stamp and pass."))
			option(prefs.t("跳过","Pass"),"skip")
		9:
			explain(prefs.t("开牌前用物","Before the reveal"),prefs.t("方片 8 已扣下。开牌前用掉第一轮留下的黑桃印章。","Your ♦8 is down. Use the stamp you saved before revealing."),prefs.t("铜板只提高 2 至 6 的点数，对 8 无效。","The coin only affects ranks 2 to 6. Your 8 won’t benefit."))
			option(prefs.t("开牌","Reveal"),"compare",prefs.t("先用印章。开牌后就来不及了。","Stamp first. It’s too late after revealing."))
			option(prefs.word(Items.STAMP),"reveal:"+Items.STAMP)
		10:
			explain(prefs.t("揭晓","Reveal"),prefs.t("印章已盖好。点「开牌」看结果。","Stamped. Reveal both cards."),prefs.t("练习对手没有跳过机会。真正的对手也可能让你白花一件道具。","This rival has no pass left. In a real wager a pass can waste your item."))
			option(prefs.t("开牌","Reveal"),"compare")
		11:
			explain(prefs.t("同点看花色","Spades win the tie"),prefs.t("方片 8 变成了黑桃 8，压过红桃 8。选一份回报。","♦8 became ♠8 and beat ♥8. Choose one reward."),prefs.t("货物、情报或同伴只能选一项。","Take goods, intel or a new ally. Choose just one."))
			option(prefs.t("拿铜钥匙","Take key"),"prize:"+Run.Road.KEY)
			option(prefs.t("打听暗号","Ask for intel"),"prize_tip")
			option(prefs.t("邀请入队","Recruit"),"prize_recruit")
		_:
			var gain: String = prefs.t("铜钥匙已入袋。","You pocketed the key.")
			if history.back()=="prize_tip": gain = prefs.t("你记住了暗号。","You learned the watchword.")
			if history.back()=="prize_recruit": gain = prefs.t("走私犯加入了队伍。","The smuggler joined your party.")
			explain(prefs.t("赌博完成","Wagers complete"),gain+prefs.t("更难的赌局要抢先赢 2 分或 3 分。"," Harder wagers require 2 or 3 points."),prefs.t("败局可赌一次骰子。掷出 6 整场重开，否则数值惩罚乘 1.2。","One appeal per match. A six restarts the match. Other rolls multiply numeric penalties by 1.2."))

func battle_prompt() -> void:
	match step:
		0:
			explain(prefs.t("拦路的守卫","At the checkpoint"),prefs.t("如果没有钥匙，就试着带三人小队打过岗哨。","With no key, fight through the checkpoint as a party of three."),prefs.t("正式旅程从单人开始。这里借给你两位队友，演练整队配合。","Real journeys start solo. Two allies join you for this drill."))
			option(prefs.t("战斗","Fight"),"gate_battle","","attack")
		1:
			explain(prefs.t("排阵","Formation"),prefs.t("选拾荒者在前的阵型，给全力石击留出空间。","Put the scavenger in front for a clear stone throw."),prefs.t("怯懦超过 50 通常不能站最前，傲慢超过 50 通常不能站最后。","Fear over 50 normally rules out the front. Pride over 50 normally rules out the rear."))
			option(prefs.t("拾荒者 → 警长 → 扒手","Scavenger → Sheriff → Pickpocket"),LINE)
			option(prefs.t("警长 → 拾荒者 → 扒手","Sheriff → Scavenger → Pickpocket"),"line:sheriff,scavenger,thief",prefs.t("这样也能开战，但投石时有机会砸到前方的警长。","Legal, but the scavenger might hit the sheriff in front."))
		2:
			explain(prefs.t("读懂行动点","Action points"),prefs.t("前排先手。确认阵型，开始战斗。","The front goes first. Confirm this formation."),prefs.t("前排 3 点，中排 4 点，最后一人 5 点。独行也有 5 点。","Front 3 AP, middle 4, rear 5. A solo fighter gets 5 AP too."))
			option(prefs.t("按此阵容开战","Begin"),"begin")
		3:
			explain(prefs.t("先防御","Raise a guard"),prefs.t("拾荒者有 3 点行动。花 1 点防御，观察蓝色护盾。","Spend 1 of the scavenger’s 3 AP on defense. Watch the blue guard."),prefs.t("行动点够就能连续出招。护盾先抵伤害，到自己下次行动时清空。","Act repeatedly while AP remains. Guard absorbs damage until your next turn."))
			option(prefs.t("防御","Defend"),"defend","","defend")
		4:
			explain(prefs.t("职业技能","Class skill"),prefs.t("还剩 2 点。选择「全力石击」。","2 AP left. Select Stone Throw."),prefs.t("护盾 +%d。只有一名敌人时，他也是末位，投石仍有三倍威力。","Guard +%d. A lone enemy counts as the rear target and takes triple power.")%combat.units.scavenger.guard)
			option(prefs.t("攻击","Attack"),"basic:boss",prefs.t("普攻只需 1 点，但没有末位加成。试试全力石击。","A basic attack costs 1 AP but lacks the rear bonus. Try Stone Throw."),"attack")
			option(prefs.t("全力石击","Stone Throw"),"@aim","","skill2")
		5:
			explain(prefs.t("选中目标","Target the enemy"),prefs.t("点画面里的守卫，或点下方的「岗哨守卫」。","Click the watchman in the scene or select Watchman below."),prefs.t("前方没有同伴，投石不会误伤。点数耗尽后，敌人会自动行动。","No ally stands in the way. The enemy acts automatically when your AP runs out."))
			option(prefs.t("岗哨守卫","Watchman"),"skill0:boss")
		6:
			explain(prefs.t("看清敌我轮次","Read turn order"),prefs.t("守卫已还击。轮到中排的警长，用 1 点普攻。","The guard struck back. Spend 1 AP on the sheriff’s basic attack."),prefs.t("石击打掉 6 生命。拾荒者还剩 %d 生命。警长手里有两发。","Stone Throw dealt 6. The scavenger has %d HP left. The sheriff has two shots.")%combat.units.scavenger.hp)
			option(prefs.t("攻击","Attack"),"basic:boss","","attack")
		7:
			explain(prefs.t("连续行动","Act again"),prefs.t("警长还剩 3 点。再普攻一次。","The sheriff has 3 AP left. Attack again."),prefs.t("首击扣掉 4 生命。平时也可以花 2 点缴械，减少对方下一回合的行动点。","The hit dealt 4. Disarm costs 2 AP and removes 2 AP from the enemy’s next turn."))
			option(prefs.t("攻击","Attack"),"basic:boss","","attack")
		8:
			explain(prefs.t("提前收手","End early"),prefs.t("守卫还剩 %d 生命。试着收手，让后排接棒。","The guard has %d HP. End your turn and let the rear act.")%combat.units.boss.hp,prefs.t("还剩 2 点，可以装填，也能提前交棒。剩下的点数不会转给队友。","You have 2 AP. Reload or end early. Spare points don’t transfer to an ally."))
			option(prefs.t("收手","End turn"),"end_turn")
		9:
			explain(prefs.t("道具技能","Item skill"),prefs.t("扒手装备着怀表。选「此刻归你」，花掉整整 5 点。","The pickpocket wears the watch. Select Turn Gift for 5 AP."),prefs.t("两招职业技能，一招随机通用技能。装备技能道具后才有第四招。","Two class skills, one random shared skill. A skill item adds a fourth."))
			option(prefs.t("此刻归你","Turn Gift"),"@watch","","skill2")
		10:
			explain(prefs.t("把回合交给同伴","Give away a turn"),prefs.t("点击拾荒者，让他额外行动一次。","Select the scavenger for a bonus turn."),prefs.t("他拿到自己完整的一回合，原本的出手顺序也会保留。","He gets his own full turn and keeps his original place in the queue."))
			option(prefs.t("拾荒者","Scavenger"),"skill3:scavenger")
			option(prefs.t("警长","Sheriff"),"skill3:sheriff",prefs.t("警长还得装填。先把这回合给能立刻投石的拾荒者。","The sheriff would need to reload. The scavenger can throw immediately."))
		11:
			explain(prefs.t("额外回合","Bonus turn"),prefs.t("拾荒者又有 3 点。先花 2 点全力石击。","The scavenger gets 3 AP. Spend 2 on Stone Throw."),prefs.t("怀表给前排的是 3 点的回合，并不会把后排的 5 点直接搬过去。","A front fighter gets a 3 AP turn, even when the watch costs 5."))
			option(prefs.t("全力石击","Stone Throw"),"skill0:boss","","skill2")
		12:
			explain(prefs.t("用掉最后一点","One point left"),prefs.t("守卫剩 %d 生命。花最后 1 点普攻。","The guard has %d HP. Use your last point to attack.")%combat.units.boss.hp,prefs.t("不够再用一次石击了。用普攻补伤害或防御保命，都只花 1 点。","Too few points for another throw. Attack or defend for 1 AP."))
			option(prefs.t("攻击","Attack"),"basic:boss","","attack")
		13:
			explain(prefs.t("新的回合","A new round"),prefs.t("第二轮开始。拾荒者再次先手，全力石击结束战斗。","Round two. The scavenger acts first again. Finish with Stone Throw."),prefs.t("守卫仅剩 %d 生命。抢在他行动之前击败他，就能省下战损。","Only %d HP left. Defeat the guard before he can hit back.")%combat.units.boss.hp)
			option(prefs.t("全力石击","Stone Throw"),"skill0:boss","","skill2")
		14:
			explain(prefs.t("战后裁决","The verdict"),prefs.t("守卫倒下了。选择放过他，或取走他的余物。","The watchman is down. Spare him or take his remaining goods."),prefs.t("主动杀害会累积嗜血。即使放过他，挨过打的守卫也不会继续交涉。","Killing builds bloodlust. Even if spared, someone you injured won’t negotiate again."))
			option(prefs.t("放过守卫","Spare"),"mercy")
			option(prefs.t("杀死并取走余物","Kill and loot"),"execute")
		_:
			var line: String = prefs.t("你放过了守卫，这次没有增加杀害数。","You spared the guard. Your kill count stayed put.") if sample.killed.is_empty() else prefs.t("你拿走了余物，主动杀害数增加了 1。","You took the loot and added one kill.")
			explain(prefs.t("战斗完成","Combat complete"),line,prefs.t("也可以尝试逃走。连续逃跑会更快增加怯懦，疾速敌人和最终首领无法逃过。","You can also flee. Repeated flights cost more fear. Swift foes and the final boss block escape."))
