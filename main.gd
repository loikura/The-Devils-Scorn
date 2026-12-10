extends MarginContainer

const Run = preload("res://core/run.gd")
const TITLES := ["无声岗哨", "恶魔的礼物", "终点的胆小鬼", "谁来出战？", "牌桌", "指定继任者", "旅程结算", "对局"]
const Cards = preload("res://core/table_cards.gd")
const DESCRIPTIONS := ["岗哨里一点声音也没有。守卫坚持要听你说明来意。", "恶魔推来一枚骰子，六面都刻着同一个数字。", "胆小鬼握着门闩，眼睛一直瞟向逃生门。", "被选中的伙伴可以拒绝。所有伙伴都拒绝时，由主角上场。", "", "主角阵亡。选一位幸存者接过背包，继续带队。", ""]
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
	button.pressed.connect(handler)
	parent.add_child(button)

func table_info() -> void:
	var view: Dictionary = game.table.visible()
	label_line("第 %d / %d 轮　抢 %d 胜　比分 %d : %d　剩余跳过 %d : %d" % [view.round, view.limit, view.goal, view.scores[0], view.scores[1], view.passes[0], view.passes[1]])
	var stake := "罚金 25，怯懦 +5，傲慢 −5"
	if game.wager_target == "demon":
		stake = "全队灵魂"
	elif game.fatal_wager:
		stake = "契约生效，旅程结束"
	elif game.wager_source == Run.Stage.BOSS:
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
	label_line(TITLES[game.stage], 30)
	var roster := PackedStringArray()
	for id in game.members:
		var person: Dictionary = game.members[id]
		roster.append("%s%s（傲慢 %d、怯懦 %d%%）" % ["★" if id == game.leader else "", person.name, person.pride, person.fear])
	label_line("队伍　" + "　".join(roster))
	if game.members.has(game.leader):
		label_line("主角背包　" + "、".join(game.members[game.leader].items))
	if game.fatal_wager:
		label_line("生效契约　赌局最终判负，旅程结束。")
	if game.stage == Run.Stage.TABLE:
		table_info()
	elif game.stage == Run.Stage.DUEL:
		label_line("%s的手牌　%d　　对方　盖牌" % [game.members[game.challenger].name, game.own_card], 23)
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
