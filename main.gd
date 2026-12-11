extends MarginContainer

const Run = preload("res://core/run.gd")
const RoadView = preload("res://road_view.gd")
const Surface = preload("res://encounter_view.gd")
const EncounterActions = preload("res://encounter_actions.gd")
const Panels := preload("res://game_panels.gd")
const TITLES := ["无声岗哨", "恶魔的礼物", "终点的胆小鬼", "谁来出战？", "指定继任者", "旅程结算", "牌桌", "守门首领战"]
const Cards = preload("res://core/table_cards.gd")
const DESCRIPTIONS := ["岗哨里一点声音也没有。守卫坚持要听你说明来意。", "祭坛上摆着一枚骰子、一架天秤、一只金手和一瓶晃动的未来。", "胆小鬼握着门闩，眼睛一直瞟向逃生门。", "被选中的伙伴可以拒绝。所有伙伴都拒绝时，由主角上场。", "主角阵亡。选一位幸存者接过背包，继续带队。"]
const PawnLedger = preload("res://core/pawn_ledger.gd")
var pawn_path := "user://pawn.cfg"
var combat_category := ""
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
		var button := button_line(prefs.t(entry[1],entry[2]),panels.open_page.bind(entry[0]),toolbar)
		button.tooltip_text = prefs.t("快捷键 ","Shortcut: ") + prefs.key_text(entry[0])
	if game: draw_screen()

func new_run() -> void:
	run_seed = Time.get_ticks_usec()
	game = Run.new(run_seed,PawnLedger.read_item(pawn_path),true)
	combat_category = ""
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

func label_line(words: String, size: int = 17) -> Label:
	var line := Label.new()
	line.text = prefs.word(words)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", size)
	box.add_child(line)
	return line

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
	if game.rules_version >= 15:
		var phase_name := ["四件取一","观察对面","选一张扣下","开牌或跳过","最后的申诉","结算"]
		label_line(phase_name[game.table.phase],22)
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
	elif not game.chapters and game.wager_source == Run.Stage.BOSS and game.wager_target != "steal_hook":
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
	if game.rules_version < 15 or game.table.phase != game.Table.Phase.PICK: label_line("手牌　" + "　".join(faces))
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

func show_cabinet() -> void:
	var site: Array = game.Road.Goods.CASES[game.road.chapter]
	label_line(site[0],30)
	var scene := preload("res://cabinet_view.gd").new()
	scene.chapter = game.road.chapter
	box.add_child(scene)
	label_line(site[1])
	label_line("一人伸手，三格合拢。只能取一件。身上有 %d 枚金币。" % game.coins)
	for item in game.road.goods.offers:
		var row := HBoxContainer.new()
		box.add_child(row)
		var button := button_line("%s　%d 金" % [item,game.Road.Goods.price(item)],act.bind("claim:"+item),row)
		button.custom_minimum_size = Vector2(160,40)
		button.disabled = not game.can_choose("claim:"+item)
		var detail := Label.new()
		detail.text = game.Road.Goods.DESCRIPTIONS[item]
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(detail)
	var deal: Dictionary = game.road.goods.side_offer(game)
	var alternative := button_line("%s　·　%s换%s" % [site[2],deal.cost,deal.item],act.bind("keep_vigil"))
	alternative.disabled = not game.can_choose("keep_vigil")
	button_line("合上橱窗",act.bind("shut_case"))

func show_road() -> void:
	var in_fork: bool = game.stage == Run.Stage.FORK
	var road = game.road.fork_map if in_fork else game.road
	label_line("岔路" if in_fork else game.chapters.heading() if game.chapters else "借火驿道",30)
	var map := RoadView.new()
	map.road = road
	map.party_size = game.members.size()
	var interact := Button.new()
	map.prompt_changed.connect(func(value: String):
		var stop: String = road.nearby()
		interact.text = value
		interact.disabled = stop.is_empty())
	map.entered.connect(act)
	box.add_child(map)
	box.add_child(interact)
	if game.rules_version >= 15:
		var shortcuts := HFlowContainer.new()
		box.add_child(shortcuts)
		var stops: Array = ["fork_shrine","fork_rest","fork_out"] if in_fork else ["cabinet","cart","gate","toll","bell_warden","boss"]
		var shown := 0
		for stop in stops:
			if not road.accessible(stop) or road.STOPS[stop] < road.x-76.: continue
			var travel := button_line("走向"+road.stop_name(stop),map.walk_to.bind(stop),shortcuts)
			travel.tooltip_text = "沿路走近并互动。途中可用方向键接管。"
			shown += 1
			if shown == 3: break
	interact.pressed.connect(map.interact)
	label_line(prefs.t("出面者　%s　·　金币 %d","Speaker    %s    ·    Gold %d") % [prefs.word(game.members[game.road.speaker].name), game.coins])
	var row := HBoxContainer.new()
	box.add_child(row)
	var actions: Dictionary = game.options()
	for id in actions:
		if id.begins_with("speak:"): button_line(action_caption(id, actions[id]), act.bind(id), row)
	if not game.events.is_empty() and (not game.chapters or game.events.back() != game.chapters.heading()): label_line(game.events.back())

func show_surface() -> Control:
	var board := Surface.new()
	board.game = game
	if game.rules_version >= 15 and game.stage == Run.Stage.BATTLE:
		board.set_targets(game.options(),"basic" if combat_category.is_empty() else combat_category)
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
		return "Seat %s (%s)" % [member_name,"table will close" if left == 0 else "%d patience left" % left]
	if id == "slip_past":
		var place: String = game.road.npc
		return "50%% chance to get past. %s gains %d fear. Failure starts a fight." % [prefs.word(game.members[game.road.speaker].name),game.road.creatures.fear_cost(game.members[game.road.speaker],place)]
	if game.stage == Run.Stage.CART and id in ["talk","trade"] and game.Curses.has(game.members[game.road.speaker],"色欲"):
		return "Trade (pay 3 HP, goods cost no gold)" if id == "trade" else "Talk (pay 3 HP)"
	if id == "buy" and game.stage == Run.Stage.CART:
		return "Collect the crate (blood paid)" if game.Curses.has(game.members[game.road.speaker],"色欲") else "Buy the crate (%d gold)" % game.road.price(game)
	return prefs.word(caption)

func show_wager_seating(actions: Dictionary) -> void:
	show_surface()
	if game.wager_target == "duel" and game.chapters and game.wager_source == Run.Stage.BOSS:
		label_line(prefs.t("赢则弩手退场；输则出牌者阵亡。","Win and the archer withdraws. Lose and the seated player dies."))
	elif game.wager_target == "duel": label_line(prefs.t("赌注：通行权；输掉整场，出牌者阵亡。","Stake: passage. A final loss kills the seated player."))
	elif game.wager_target == "demon": label_line(prefs.t("赌注：全队的灵魂。","Stake: the souls of your party."))
	if not game.refused.is_empty():
		var names := PackedStringArray()
		for id in game.refused: names.append(prefs.word(game.members[id].name))
		label_line(prefs.t("已拒绝入座　","Declined    ") + " / ".join(names))
	for id in actions:
		var detail := action_caption(id,actions[id])
		var button := button_line(prefs.word(game.members[id].name),act.bind(id))
		button.tooltip_text = detail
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
		pick.tooltip_text = game.Items.HELP.get(item,game.Items.SHORT.get(item,""))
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
	if game.stage == Run.Stage.CABINET:
		show_cabinet()
		return
	if game.stage in [Run.Stage.ROAD,Run.Stage.FORK]:
		show_road()
		return
	var title: String
	match game.stage:
		Run.Stage.SELECT_FIGHTER: title = prefs.t("选择谁上赌桌","Choose a player") if game.selects_wager_player() else TITLES[game.stage]
		Run.Stage.ALTAR: title = game.road.fork_map.NAMES.fork_rest if game.road and game.road.fork_map and game.road.fork_map.nearby() == "fork_rest" else "岔路祭坛"
		Run.Stage.CREATURE: title = game.road.stop_name(game.road.npc)
		Run.Stage.LETTER: title = game.road.NAMES[game.road.mail_case.site]
		Run.Stage.WAYPOINT: title = game.waypoint.title
		Run.Stage.CART: title = "熄火的蒸汽列车"
		Run.Stage.CHAPTER_CHOICE: title = "魔人故事 · 章节岔路"
		Run.Stage.BOSS: title = "终章门楼" if game.chapters else TITLES[game.stage]
		Run.Stage.SPOILS: title = "决定走私犯的命运" if game.spared else "选择一项回报"
		Run.Stage.SHOP: title = game.road.NAMES[game.road.npc]
		Run.Stage.VERDICT: title = "被告的去留" if game.verdict_target == "defendant" else "决定对方的命运"
		Run.Stage.PURCHASE: title = "贪婪索债"
		Run.Stage.BATTLE: title = game.road.stop_name(game.battle.creature) if game.battle.creature != "" else game.road.NAMES[game.battle.merchant] if game.battle.merchant != "" else "昨日法庭 · 先判官" if game.battle.trial else "镜像队伍" if game.battle.mirror else ("驿道交锋" if game.battle.cart_fight or game.battle.gate_fight or game.battle.merchant != "" else "守门首领战")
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
	var encounter: bool = game.stage in [Run.Stage.CART,Run.Stage.GATE,Run.Stage.BOSS,Run.Stage.SHOP,Run.Stage.LETTER,Run.Stage.CREATURE,Run.Stage.ALTAR,Run.Stage.WAYPOINT]
	if game.road and game.stage in [Run.Stage.CART, Run.Stage.GATE, Run.Stage.BOSS]:
		label_line(prefs.t("出面者　%s　·　对方傲慢 %d　·　耐心 %d/%d　·　金币 %d","Speaker %s    ·    NPC pride %d    ·    Patience %d/%d    ·    Gold %d") % [prefs.word(game.members[game.road.speaker].name), game.road.PRIDE[game.road.npc], game.road.patience[game.road.npc], game.road.initial_patience(game,game.road.npc), game.coins])
	var show_roster: bool = not encounter and game.stage not in [Run.Stage.TABLE,Run.Stage.BATTLE,Run.Stage.CHAPTER_CHOICE]
	if show_roster:
		var roster := PackedStringArray()
		for id in game.members:
			var person: Dictionary = game.members[id]
			var hp: int = game.battle.units[id].hp if game.battle != null and game.battle.units.has(id) else person.hp
			roster.append(prefs.t("%s%s（生命 %d/%d、傲慢 %d、怯懦 %d%%）","%s%s (HP %d/%d, pride %d, fear %d%%)") % ["★" if id == game.leader else "", prefs.word(person.name), hp, person.max_hp, person.pride, person.fear])
		label_line(prefs.t("队伍　","Party    ") + "　".join(roster))
	if show_roster and game.members.has(game.leader):
		var who: String = game.leader
		var inventory := PackedStringArray()
		for item in game.members[who].items: inventory.append(prefs.word(item))
		label_line(prefs.t("%s的背包　%s","%s’s inventory    %s") % [prefs.word(game.members[who].name),prefs.t("、",", ").join(inventory)])
	if game.wager_is_fatal() if game.stage == Run.Stage.TABLE else game.fatal_wager:
		label_line("生效契约　赌局最终判负，旅程结束。")
	if game.stage == Run.Stage.CART:
		var line := "锅炉已经熄火。走私犯推开车厢侧门。「整箱卖。」"
		if game.road.tab == "talk": line = "「问吧。你想知道什么？」"
		if game.rules_version >= 13 and game.road.distracted: line = "走私犯正用双手撑着自己的货运图。桌角的铜钥匙无人看管。"
		if game.road.refuses(): line = "「你们到底谁说了算？今天到此为止。」"
		label_line(line)
	elif game.road and game.stage in [Run.Stage.GATE,Run.Stage.BOSS] and game.road.refuses():
		label_line("对方收起桌上的东西，示意你们离开。")
	elif game.stage == Run.Stage.CREATURE:
		if game.road.npc == "imp": label_line("小鬼蹲在路边，专心数着口袋里的 %d 件东西。它没有拦你。" % game.road.creatures.lots.imp.size())
		elif game.road.npc == "bell_warden": label_line("「末班钟少了一只铃。」收钟人扯紧钟绳，堵住出口。")
		else: label_line("差役把验票杆横在路上。「说出这班守卫的交接暗号，我就放行。」" if not game.road.assaulted.has("toll") else "差役认出了你，只肯动手。")
		if game.road.creatures.swift.has(game.road.npc): label_line("疾速：对方比你快，无法逃过。")
	elif game.stage == Run.Stage.SHOP:
		if game.rules_version >= 12: label_line(game.Battle.shop_warning(game.road.npc))
		label_line("队伍 %d 金币　·　商人现钱 %d　·　耐心 %d" % [game.coins,game.market.cash[game.road.npc],game.road.patience[game.road.npc]])
		if game.road.npc == "pawn": label_line("隔世当票可寄存一件配饰。下一局来赎，团灭也认票。")
		if game.road.tab == "trade":
			var actor: Dictionary = game.members[game.road.speaker]
			for item in actor.items:
				var offer: int = game.market.price(game.road.npc,item,true)
				if offer > game.market.cash[game.road.npc] and item not in game.Items.GIFTS: label_line("%s 收价 %d，商人现钱不足。" % [item,offer])
	elif game.stage == Run.Stage.VERDICT:
		label_line("被告还活着。是否让他离开？" if game.verdict_target == "defendant" else "取走战利品，还是留他一命？")
	elif game.stage == Run.Stage.SPOILS:
		label_line("你赢得了决定权。")
	elif game.stage == Run.Stage.PURCHASE:
		label_line("%s必须完成一次交易。" % game.members[game.buyer].name)
	elif game.stage == Run.Stage.LETTER:
		label_line(game.road.mail_case.description())
	elif game.stage == Run.Stage.WAYPOINT:
		label_line(game.waypoint.description())
	elif game.stage == Run.Stage.BATTLE:
		if game.rules_version >= 15 and game.battle.phase == game.battle.Phase.ACTIVE:
			var b = game.battle
			label_line("第 %d 轮　%s　行动点 %d / %d" % [b.round_no,b.units[b.turn].name,b.ap,b.units[b.turn].max_ap],21)
			if b.trial or b.mirror: label_line(b.summary())
			elif not b.journal.is_empty(): label_line(b.journal.back())
		else: label_line(game.battle.summary())
	elif game.stage == Run.Stage.ALTAR and game.road and game.road.fork_map:
		label_line("屋内有可以休整的床铺。" if game.road.fork_map.nearby() == "fork_rest" else "碑前留着旧契约。你可以查看，也可以直接离开。")
	elif game.stage == Run.Stage.BOSS and game.road and game.road.creatures:
		label_line("前方是本局的最终门楼，无法逃离。守门人握紧了门闩。")
	elif game.stage == Run.Stage.TABLE:
		table_info()
	elif game.stage == Run.Stage.CHAPTER_CHOICE:
		label_line(game.chapters.heading())
	elif game.stage == Run.Stage.END:
		label_line(game.ending, 23)
	else:
		label_line(DESCRIPTIONS[game.stage], 21)
	if encounter:
		var menu := EncounterActions.new()
		box.add_child(menu)
		menu.submitted.connect(act)
		menu.seated_bet.connect(func(action: String, member: String):
			if game.choose(action) and game.stage == Run.Stage.SELECT_FIGHTER and game.can_choose(member): game.choose(member)
			draw_screen())
		menu.build(game,prefs,actions,board,action_caption)
		if not game.events.is_empty():
			var latest := label_line(game.events.back(),15)
			latest.mouse_filter = Control.MOUSE_FILTER_PASS
			latest.tooltip_text = "\n".join(game.events.slice(maxi(0,game.events.size()-4)))
		return
	var drafting: bool = game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.DRAFT
	if drafting: draft_cards(actions)
	var parent: Control = box
	if game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.PICK:
		var grid := GridContainer.new()
		grid.columns = 5
		box.add_child(grid)
		parent = grid
	var combat_bar: bool = game.stage == Run.Stage.BATTLE and game.battle.modern and game.battle.phase == game.Battle.Phase.ACTIVE
	if combat_bar: show_combat_actions(actions)
	for id in actions:
		if combat_bar: continue
		if game.rules_version >= 15 and game.stage == Run.Stage.BATTLE and game.members.size() == 1 and id.begins_with("line:"): continue
		if drafting and id.begins_with("take_"): continue
		var detail := action_caption(id, actions[id])
		var caption := detail
		if game.stage == Run.Stage.TABLE and id in ["future","skip","die"]:
			caption = detail.get_slice("（",0).get_slice(" (",0)
		var button := button_line(caption, act.bind(id), parent)
		if game.rules_version >= 15 and id.begins_with("play_"):
			var face: int = int(id.trim_prefix("play_"))
			button.text = Cards.label(face)
			button.custom_minimum_size = Vector2(58,61)
			button.add_theme_font_size_override("font_size",23)
			button.add_theme_color_override("font_color",Color("#ffa9a1") if Cards.color(face) == "red" else Color("#ebdfc8"))
			button.tooltip_text = "扣下这张牌"
		elif id.begins_with("reveal:"):
			button.tooltip_text = game.Items.SHORT[id.trim_prefix("reveal:")]
		elif caption != detail: button.tooltip_text = detail
	if game.stage == Run.Stage.END:
		button_line("再来一局", new_run)
		button_line("返回首页", return_to_menu)
	if game.rules_version >= 15 and game.stage in [Run.Stage.TABLE,Run.Stage.BATTLE]: return
	for entry in game.events.slice(maxi(0, game.events.size() - 4)):
		label_line(entry, 15)

func show_combat_actions(actions: Dictionary) -> void:
	var battle = game.battle
	var unit: Dictionary = battle.units[battle.turn]
	var bar := HFlowContainer.new()
	box.add_child(bar)
	var entries := {"basic":"攻击","defend":"防御"}
	var skills: Array = battle.Skills.names(unit)
	for i in skills.size(): entries["skill%d"%i] = skills[i]
	entries["items"] = "道具"
	entries["escape"] = "逃跑"
	var selections := {}
	for key in actions:
		var group: String = key.get_slice(":",0)
		if group in ["heal","eat","bolt_door","relic"]: group = "items"
		if group == "reload": group = "basic"
		if not selections.has(group): selections[group] = []
		selections[group].append(key)
	for group in entries:
		var options: Array = selections.get(group,[])
		var handler := toggle_combat.bind(group)
		if options.size() == 1 and group in ["defend","escape"]: handler = act.bind(options[0])
		var button := button_line(entries[group],handler,bar)
		button.disabled = options.is_empty()
		if group == "escape" and battle.flight != null:
			button.tooltip_text = str(actions.get("escape","最终首领无路可逃。" if battle.contact == "boss" else "对方具有疾速，无法逃跑。"))
		if group.begins_with("skill"):
			var data: Array = battle.Skills.DATA[entries[group]]
			button.tooltip_text = "%d 点 · %s" % [data[0],data[2]]
	for action in selections.get(combat_category,[]):
		button_line(actions[action],act.bind(action))
	button_line(actions.end_turn,act.bind("end_turn"))

func toggle_combat(group: String) -> void:
	combat_category = "" if combat_category == group else group
	draw_screen()

func act(id: String) -> void:
	if id.begins_with("pledge:") or id == "redeem":
		if not game.can_choose(id): return
		var next := id.get_slice(":",1) if id != "redeem" else ""
		if not PawnLedger.replace_item(pawn_path,game.pledge,next):
			game.events.append("当铺账簿未能保存，物品和金币仍在原处。")
			draw_screen()
			return
	combat_category = ""
	if game.choose(id):
		prefs.preview()
		draw_screen()

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://Start.tscn")
