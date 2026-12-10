extends MarginContainer

const Run = preload("res://core/run.gd")
const TITLES := ["无声岗哨", "恶魔的礼物", "终点的胆小鬼", "谁来出战？", "指定继任者", "旅程结算", "牌桌", "守门首领战"]
const Cards = preload("res://core/table_cards.gd")
const DESCRIPTIONS := ["岗哨里一点声音也没有。守卫坚持要听你说明来意。", "祭坛上摆着一枚骰子、一架天秤、一只金手和一瓶晃动的未来。", "胆小鬼握着门闩，眼睛一直瞟向逃生门。", "被选中的伙伴可以拒绝。所有伙伴都拒绝时，由主角上场。", "主角阵亡。选一位幸存者接过背包，继续带队。"]
var game
var box := VBoxContainer.new()
var run_seed := 0

func _ready() -> void:
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.add_child(box)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	new_run()

func new_run() -> void:
	run_seed = Time.get_ticks_usec()
	game = Run.new(run_seed)
	draw_screen()

func label_line(words: String, size: int = 17) -> void:
	var line := Label.new()
	line.text = words
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", size)
	box.add_child(line)

func button_line(words: String, handler: Callable, parent: Control = box) -> void:
	var button := Button.new()
	button.text = words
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

func draw_screen() -> void:
	for node in box.get_children():
		box.remove_child(node)
		node.queue_free()
	label_line(game.waypoint.title if game.stage == Run.Stage.WAYPOINT else TITLES[game.stage], 30)
	var roster := PackedStringArray()
	for id in game.members:
		var person: Dictionary = game.members[id]
		var hp: int = game.battle.units[id].hp if game.battle != null and game.battle.units.has(id) else person.hp
		roster.append("%s%s（生命 %d/%d、傲慢 %d、怯懦 %d%%）" % ["★" if id == game.leader else "", person.name, hp, person.max_hp, person.pride, person.fear])
	label_line("队伍　" + "　".join(roster))
	if game.members.has(game.leader):
		label_line("主角背包　" + "、".join(game.members[game.leader].items))
	if game.fatal_wager and (game.stage != Run.Stage.TABLE or game.wager_is_fatal()):
		label_line("生效契约　赌局最终判负，旅程结束。")
	if game.stage == Run.Stage.WAYPOINT:
		label_line(game.waypoint.description())
	elif game.stage == Run.Stage.BATTLE:
		label_line(game.battle.summary())
	elif game.stage == Run.Stage.TABLE:
		table_info()
	elif game.stage == Run.Stage.END:
		label_line(game.ending, 23)
	else:
		label_line(DESCRIPTIONS[game.stage], 21)
	var actions: Dictionary = game.options()
	var parent: Control = box
	if game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.PICK:
		var grid := GridContainer.new()
		grid.columns = 5
		box.add_child(grid)
		parent = grid
	for id in actions:
		button_line(actions[id], act.bind(id), parent)
	if game.stage == Run.Stage.END:
		button_line("再来一局", new_run)
		button_line("返回首页", return_to_menu)
	for entry in game.events.slice(maxi(0, game.events.size() - 4)):
		label_line(entry, 15)

func act(id: String) -> void:
	if game.choose(id):
		draw_screen()

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://Start.tscn")
