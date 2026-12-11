extends MarginContainer

const Run = preload("res://core/run.gd")
const RoadView = preload("res://road_view.gd")
const Surface = preload("res://encounter_view.gd")
const Panels := preload("res://game_panels.gd")
const TITLES := ["无声岗哨", "恶魔的礼物", "终点的胆小鬼", "谁来出战？", "指定继任者", "旅程结算", "牌桌", "守门首领战"]
const Cards = preload("res://core/table_cards.gd")
const DESCRIPTIONS := ["岗哨里一点声音也没有。守卫坚持要听你说明来意。", "祭坛上摆着一枚骰子、一架天秤、一只金手和一瓶晃动的未来。", "胆小鬼握着门闩，眼睛一直瞟向逃生门。", "被选中的伙伴可以拒绝。所有伙伴都拒绝时，由主角上场。", "主角阵亡。选一位幸存者接过背包，继续带队。"]
var game
var box := VBoxContainer.new()
var origin_preview := ""
var run_seed := 0
var scroll := ScrollContainer.new()
var last_stage := -1
var panels
var toolbar := HFlowContainer.new()
@onready var prefs = get_node("/root/Preferences")

func _ready() -> void:
	var layout := VBoxContainer.new()
	add_child(layout)
	layout.add_child(toolbar)
	layout.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(box)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	panels = Panels.new()
	panels.journey = self
	add_child(panels)
	prefs.bindings_changed.connect(refresh_interface)
	prefs.language_changed.connect(refresh_interface)
	refresh_interface()
	new_run()

func refresh_interface() -> void:
	for child in toolbar.get_children():
		toolbar.remove_child(child)
		child.queue_free()
	for entry in [["inventory","行囊","Inventory"],["map","地图","Map"],["menu","菜单","Menu"]]:
		button_line("%s  [%s]" % [prefs.t(entry[1],entry[2]),prefs.key_text(entry[0])],panels.open_page.bind(entry[0]),toolbar)
	if game: draw_screen()

func new_run() -> void:
	run_seed = Time.get_ticks_usec()
	game = Run.new(run_seed)
	origin_preview = ""
	game.choose("pick_origin")
	draw_screen()

func show_origins() -> void:
	label_line(prefs.t("选择你的开局角色","Choose your starting character"),30)
	var list := GridContainer.new()
	list.columns = 2
	box.add_child(list)
	for id in Run.Characters.ORIGINS:
		var role: Array = Run.Characters.ORIGINS[id]
		var choice := button_line(prefs.t(role[0],role[1]),preview_role.bind(id),list)
		if id == "scavenger" and origin_preview.is_empty(): choice.grab_focus()
	if not origin_preview.is_empty():
		var role: Array = Run.Characters.ORIGINS[origin_preview]
		label_line(prefs.t(role[0],role[1]),23)
		label_line(prefs.t(role[2],role[3]))
		button_line(prefs.t("以此身份独自出发","Set out alone"),act.bind("origin:"+origin_preview)).grab_focus()
	button_line(prefs.t("返回首页","Return to title"),return_to_menu)

func preview_role(id: String) -> void:
	origin_preview = id
	draw_screen()

func label_line(words: String, size: int = 17) -> void:
	var line := Label.new()
	line.text = prefs.word(words)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", size)
	box.add_child(line)

func button_line(words: String, handler: Callable, parent: Control = box) -> Button:
	var button := Button.new()
	button.text = prefs.word(words)
	if words.begins_with("选取 "):
		var item := words.trim_prefix("选取 ")
		var row := HBoxContainer.new()
		parent.add_child(row)
		row.add_child(button)
		var effect := Label.new()
		effect.text = game.Items.SHORT.get(item, "试玩样品，无主动效果。")
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		row.add_child(effect)
		button.tooltip_text = game.Items.HELP.get(item, "")
	else:
		parent.add_child(button)
	button.pressed.connect(handler)
	return button

func table_info() -> void:
	var view: Dictionary = game.table.visible()
	label_line("第 %d / %d 轮　抢 %d 胜　比分 %d : %d　剩余跳过 %d : %d" % [view.round, view.limit, view.goal, view.scores[0], view.scores[1], view.passes[0], view.passes[1]])
	var stake := "罚金 25，怯懦 +5，傲慢 −5"
	if view.ties > 0:
		label_line("本场已出现 %d 次同牌加赛" % view.ties)
	if view.forced_prefix > 0:
		label_line("左手还锁着 %d 张牌。只能出最左一张，不能跳过。" % view.forced_prefix)
	elif view.color != "":
		label_line("舞约生效。有%s牌时须从中出一张。" % ("红" if view.color == "red" else "黑"))
	if view.targeting == game.Items.GLASS:
		label_line("勾选至多一张自己的牌及任意数量的对手牌背，再确认翻转。")
	elif view.targeting == game.Items.LEFT_HAND:
		label_line("从左起几张变成大王？从本轮起必须依次打出，期间不能跳过。")
	if not view.forecast.is_empty():
		var tools: Array = view.forecast.tools
		label_line("瓶中所见　对手出 %s　用具：%s" % [Cards.label(view.forecast.card), "无" if tools.is_empty() else "、".join(tools)])
	if game.wager_target == "demon":
		stake = "全队灵魂"
	elif game.wager_is_fatal():
		stake = "契约生效，旅程结束"
	elif game.wager_target == "duel":
		stake = "%s阵亡" % game.members[game.challenger].name
	elif game.wager_source == Run.Stage.BOSS and game.wager_target != "steal_hook":
		stake += "，失去通关资格"
	label_line("败局代价　" + stake)
	var stock := PackedStringArray()
	for item in view.bag:
		if view.bag[item] > 0:
			stock.append("%s ×%d" % [item, view.bag[item]])
	label_line("手中道具　" + ("无" if stock.is_empty() else "　".join(stock)))
	var faces := PackedStringArray()
	for card in view.hand:
		faces.append(Cards.label(card))
	label_line("手牌　" + "　".join(faces))
	if view.selected_card >= 0:
		label_line("已扣下 " + Cards.label(view.selected_card))
	if not view.opponent_tray.is_empty():
		label_line("对手候选　" + "／".join(view.opponent_tray))
	elif game.table.hidden_tray:
		label_line("对手遮住了候选道具。")
	if not view.observed_pick.is_empty():
		label_line("望远镜里看到　" + view.observed_pick)
	if not view.note.is_empty():
		label_line(view.note)

func show_road() -> void:
	var road = game.road
	label_line("借火驿道", 30)
	var map := RoadView.new()
	map.road = road
	map.party_size = game.members.size()
	var interact := Button.new()
	map.prompt_changed.connect(func(value: String):
		var stop: String = road.nearby()
		var who: String = road.seated.get(stop,road.speaker)
		interact.text = value + (" · " + prefs.word(game.members[who].name) if not stop.is_empty() and game.members.has(who) else "")
		interact.disabled = stop.is_empty())
	map.entered.connect(act)
	box.add_child(map)
	box.add_child(interact)
	interact.pressed.connect(map.interact)
	label_line(prefs.t("%s 向左，%s 向右，%s 互动。也可以点地面行走，再点身旁的地点。","%s left, %s right, %s interact. Or click the ground to walk, then click a nearby landmark.") % [prefs.key_text("walk_left"),prefs.key_text("walk_right"),prefs.key_text("interact")], 16)
	label_line(prefs.t("出面者　%s　·　金币 %d","Speaker    %s    ·    Gold %d") % [prefs.word(game.members[road.speaker].name), game.coins])
	var row := HBoxContainer.new()
	box.add_child(row)
	var actions: Dictionary = game.options()
	for id in actions:
		if id.begins_with("speak:"): button_line(action_caption(id, actions[id]), act.bind(id), row)
	if not game.events.is_empty(): label_line(game.events.back())

func show_surface() -> Control:
	var board := Surface.new()
	board.game = game
	board.submitted.connect(act)
	box.add_child(board)
	return board

func action_caption(id: String, caption: String) -> String:
	if prefs.language != "en": return caption
	if game.stage == Run.Stage.SELECT_FIGHTER and game.selects_wager_player():
		var member: Dictionary = game.members[id]
		return "%s takes the seat" % prefs.word(member.name) if id == game.leader else "Invite %s (%d%% chance to refuse)" % [prefs.word(member.name),member.fear]
	if id.begins_with("speak:"):
		var member_name: String = prefs.word(game.members[id.trim_prefix("speak:")].name)
		if game.stage == Run.Stage.ROAD: return "Speak as " + member_name
		var left: int = game.road.patience[game.road.npc] - 1
		return "Seat %s · %s" % [member_name,"table will close" if left == 0 else "%d patience left" % left]
	if id == "buy" and game.stage == Run.Stage.CART:
		return "Collect the crate (blood paid)" if game.Curses.has(game.members[game.road.speaker],"色欲") else "Buy the crate (%d gold)" % game.road.price(game)
	return prefs.word(caption)

func show_wager_seating(actions: Dictionary) -> void:
	show_surface()
	label_line(prefs.t("选定后发牌，本场由同一人打完。选人和拒绝都不扣耐心。","Cards are dealt after seating. One player plays the match. Choosing or refusing costs no patience."))
	if game.members.size() > 1 and game.can_choose(game.leader):
		label_line(prefs.t("队友都拒绝时，由队长上桌。","If all companions refuse, the leader takes the seat."))
	if game.wager_target == "duel": label_line(prefs.t("赌注：通行权；输掉整场，出牌者阵亡。","Stake: passage. A final loss kills the seated player."))
	elif game.wager_target == "demon": label_line(prefs.t("赌注：全队的灵魂。","Stake: the souls of your party."))
	if not game.refused.is_empty():
		var names := PackedStringArray()
		for id in game.refused: names.append(prefs.word(game.members[id].name))
		label_line(prefs.t("已拒绝入座　","Declined    ") + " / ".join(names))
	for id in actions:
		var button := button_line(action_caption(id,actions[id]),act.bind(id))
		if id == actions.keys()[0]: button.grab_focus()

func draft_cards(actions: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for i in 4:
		var id := "take_%d" % i
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var pick := Button.new()
		pick.text = prefs.t("选取 ","Take ") + prefs.word(game.table.trays[0][i])
		pick.pressed.connect(act.bind(id))
		card.add_child(pick)
		var item: String = game.table.trays[0][i]
		pick.tooltip_text = game.Items.HELP.get(item,"")
		var detail := Label.new()
		detail.text = game.Items.SHORT.get(item,"试玩样品，无主动效果。")
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(detail)

func draw_screen() -> void:
	for node in box.get_children():
		box.remove_child(node)
		node.queue_free()
	if last_stage != game.stage:
		scroll.scroll_vertical = 0
		last_stage = game.stage
	toolbar.visible = game.stage != Run.Stage.ORIGIN
	if game.stage == Run.Stage.ORIGIN:
		show_origins()
		return
	if game.stage == Run.Stage.ROAD:
		show_road()
		return
	var title: String
	match game.stage:
		Run.Stage.SELECT_FIGHTER: title = prefs.t("选择谁上赌桌","Choose a player") if game.selects_wager_player() else TITLES[game.stage]
		Run.Stage.WAYPOINT: title = game.waypoint.title
		Run.Stage.CART: title = "走私货车"
		Run.Stage.SPOILS: title = "决定走私犯的命运" if game.spared else "选择一项回报"
		Run.Stage.PURCHASE: title = "贪婪索债"
		Run.Stage.BATTLE: title = "驿道交锋" if game.battle.cart_fight or game.battle.gate_fight else "守门首领战"
		_: title = TITLES[game.stage]
	label_line(title, 30)
	var actions: Dictionary = game.options()
	if game.stage == Run.Stage.SELECT_FIGHTER and game.selects_wager_player():
		show_wager_seating(actions)
		return
	var board
	if game.stage in [Run.Stage.CART, Run.Stage.BATTLE, Run.Stage.TABLE]:
		board = show_surface()
	if game.stage == Run.Stage.TABLE and game.selects_wager_player():
		label_line(prefs.t("本场出牌者　%s","At the table    %s") % prefs.word(game.members[game.wager_actor].name))
	if game.stage == Run.Stage.CART:
		for id in ["badge","curse","lift","bluff"]:
			if actions.has(id): box.add_child(board.prop(id, action_caption(id, actions[id])))
	if game.road and game.stage in [Run.Stage.CART, Run.Stage.GATE, Run.Stage.BOSS]:
		label_line(prefs.t("出面者　%s　·　对方傲慢 %d　·　耐心 %d/%d　·　金币 %d","Speaker %s    ·    NPC pride %d    ·    Patience %d/%d    ·    Gold %d") % [prefs.word(game.members[game.road.speaker].name), game.road.PRIDE[game.road.npc], game.road.patience[game.road.npc], game.road.initial_patience(game,game.road.npc), game.coins])
	var roster := PackedStringArray()
	for id in game.members:
		var person: Dictionary = game.members[id]
		var hp: int = game.battle.units[id].hp if game.battle != null and game.battle.units.has(id) else person.hp
		roster.append(prefs.t("%s%s（生命 %d/%d、傲慢 %d、怯懦 %d%%）","%s%s (HP %d/%d, pride %d, fear %d%%)") % ["★" if id == game.leader else "", prefs.word(person.name), hp, person.max_hp, person.pride, person.fear])
	label_line(prefs.t("队伍　","Party    ") + "　".join(roster))
	if game.members.has(game.leader):
		var who: String = game.road.speaker if game.road and game.stage in [Run.Stage.CART,Run.Stage.GATE,Run.Stage.BOSS] else game.leader
		if game.stage == Run.Stage.TABLE: who = game.wager_actor
		var inventory := PackedStringArray()
		for item in game.members[who].items: inventory.append(prefs.word(item))
		label_line(prefs.t("%s的背包　%s","%s’s inventory    %s") % [prefs.word(game.members[who].name),prefs.t("、",", ").join(inventory)])
	if game.wager_is_fatal() if game.stage == Run.Stage.TABLE else game.fatal_wager:
		label_line("生效契约　赌局最终判负，旅程结束。")
	if game.stage == Run.Stage.CART:
		var line := "他把货箱推过来。「整箱卖。」"
		if game.road.tab == "talk": line = "「问吧。你想知道什么？」"
		if game.road.refuses(): line = "「你们到底谁说了算？今天到此为止。」"
		label_line(line)
	elif game.road and game.stage in [Run.Stage.GATE,Run.Stage.BOSS] and game.road.refuses():
		label_line("对方收起桌上的东西，示意你们离开。")
	elif game.stage == Run.Stage.SPOILS:
		label_line("你赢得了决定权。")
	elif game.stage == Run.Stage.PURCHASE:
		label_line("%s必须完成一次交易。" % game.members[game.buyer].name)
	elif game.stage == Run.Stage.WAYPOINT:
		label_line(game.waypoint.description())
	elif game.stage == Run.Stage.BATTLE:
		label_line(game.battle.summary())
	elif game.stage == Run.Stage.TABLE:
		table_info()
	elif game.stage == Run.Stage.END:
		label_line(game.ending, 23)
	else:
		label_line(DESCRIPTIONS[game.stage], 21)
	var drafting: bool = game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.DRAFT
	if drafting: draft_cards(actions)
	var parent: Control = box
	if game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.PICK:
		var grid := GridContainer.new()
		grid.columns = 5
		box.add_child(grid)
		parent = grid
	for id in actions:
		if drafting and id.begins_with("take_"): continue
		if game.stage == Run.Stage.CART and id in ["badge","curse","lift","bluff"]: continue
		button_line(action_caption(id, actions[id]), act.bind(id), parent)
	if game.stage == Run.Stage.END:
		button_line("再来一局", new_run)
		button_line("返回首页", return_to_menu)
	for entry in game.events.slice(maxi(0, game.events.size() - 4)):
		label_line(entry, 15)

func act(id: String) -> void:
	if game.choose(id):
		prefs.preview()
		draw_screen()

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://Start.tscn")
