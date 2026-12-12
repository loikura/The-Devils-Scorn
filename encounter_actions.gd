extends VBoxContainer
## Presentation only. Every submitted ID comes from the current encounter's options.
signal submitted(action: String)
signal seated_bet(action: String, player_id: String)

const FIGHTS := ["cart_fight","gate_battle","shop_fight","creature_fight","trial_battle","battle"]
const BETS := {
	"cart_wager":["赌博","Wager"], "fight":["赌通行权","Wager for passage"],
	"wager_1":["赌岗哨印记","Wager for the checkpoint seal"], "wager_2":["赌精英印记","Wager for the elite seal"],
	"wager_3":["赌首领印记","Wager for the boss seal"], "steal_hook":["赌送葬钩","Wager for the hook"],
	"demon":["与恶魔对赌","Wager with the devil"]
}
const NAMES := {
	"talk":["交流","Talk"], "trade":["交易","Trade"], "slip_past":["逃走","Flee"],
	"ring_bell":["抛出铜铃","Throw the bell"], "rubble":["走碎石坡","Take the rubble path"],
	"sign":["打手语","Sign"], "write":["写下理由","Write a note"],
	"return_bell":["归还失铃","Return the bell"], "toll_password":["出示暗号","Give the watchword"],
	"map":["请他摊开地图","Ask for directions"], "tip":["打听交班","Ask about the watch"],
	"meal":["聊聊晚饭","Ask about supper"], "taunt":["嘲讽","Taunt"],
	"intimidate":["叫出真名","Call the true name"], "call_witness":["出示证人席牌","Present the witness pass"],
	"read_letter":["拆信","Open the letter"], "open_letter":["拆信","Open the letter"],
	"deliver_letter":["请被告签收","Ask for a signature"], "file_notice":["提交判词","File the ruling"],
	"challenge_signature":["核验笔迹","Check the signature"], "trace_name":["拓下真名","Take a rubbing"],
	"case_leave":["返回驿道","Return to the road"], "back_fork":["返回岔路","Return to the fork"]
}
static var PROPS := preload("res://core/night_goods.gd").TABLE_ACTIONS.merged({
	"badge":"警徽","curse":"寂宴印","lift":"盗贼手套","bluff":"职业骗子手册"
})
const EXITS := ["leave","decline","back_fork","case_leave","road_leave","slip_past"]

var keyboard_hint := Label.new()

func row() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",8)
	add_child(flow)
	return flow

func place(flow: Control, button: Button, id: String, title: String, hint: String) -> void:
	button.text = title
	button.tooltip_text = hint
	button.set_meta("encounter_action",id)
	var stamp := ""
	if id in FIGHTS: stamp="attack"
	elif id in ["trade","talk"]: stamp=id
	elif id in BETS or id=="wagers": stamp="wager"
	elif id in EXITS: stamp="escape"
	elif id=="final_answer": stamp="skill2"
	if not stamp.is_empty():
		preload("res://gallery.gd").emblem(button,stamp,26)
	elif PROPS.has(id):
		var art := preload("res://gallery.gd").item(PROPS[id])
		if art:
			button.icon=art
			button.add_theme_constant_override("icon_max_width",24)
			button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.custom_minimum_size = Vector2(110,44) if stamp!="" else Vector2(80,36)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	flow.add_child(button)
	button.focus_entered.connect(func():
		keyboard_hint.text = button.tooltip_text
		keyboard_hint.visible = not button.is_hovered() and not button.tooltip_text.is_empty())
	button.focus_exited.connect(keyboard_hint.hide)
	button.mouse_entered.connect(keyboard_hint.hide)

func wager_hint(game, prefs, member: String, key: String) -> String:
	if key == "demon": return prefs.t("赢则解除赌约，输则献祭全队。","Win to break the pact. Lose the whole party on defeat.")
	var win := ""
	match key:
		"fight":
			win = prefs.t("赢则弩手退场。","Win to dismiss the archer.") if game.stage == game.Stage.BOSS else prefs.t("赢则放行。","Win to pass.")
		"wager_3": win = prefs.t("赢得首领印记，弩手退场。","Win the boss seal and dismiss the archer.")
		"steal_hook": win = prefs.t("赢得钩爪，随后开战。","Win the hook before battle.")
		_: win = prefs.t("赢得印记。","Win the seal.")
	var loss: String = prefs.t("输则罚金、增加怯懦、降低傲慢。","Lose gold and pride, and gain fear on defeat.")
	if key == "fight": loss = prefs.t("输则上桌者阵亡。","The seated player dies on defeat.")
	if game.members[member].get("fatal_pact",false): loss = prefs.t("致命赌约生效，输则旅程结束。","Fatal pact active. Defeat ends the run.")
	return win + (" " if prefs.language == "en" else "") + loss

func build(game, prefs, actions: Dictionary, board, caption: Callable) -> void:
	var primary := row()
	var stakes := row()
	var other := row()
	var wagers: Array = []
	for id in actions:
		if BETS.has(id): wagers.append(id)
	var order: Array = FIGHTS + ["trade","talk"] + wagers + actions.keys()
	var seen := {}
	var wager_toggle: Button
	var seat_picker := row()
	seat_picker.hide()
	var seat := {"id":""}
	for id in order:
		if id in ["trade","talk"] and game.stage == game.Stage.CART and not actions.has(id) and game.road.tab == id and actions.has("road_leave") and not game.road.refuses():
			var current := Button.new()
			current.text = prefs.t(NAMES[id][0],NAMES[id][1])
			preload("res://gallery.gd").emblem(current,id,26)
			current.custom_minimum_size = Vector2(110,44)
			current.disabled = true
			primary.add_child(current)
			continue
		if not actions.has(id) or seen.has(id): continue
		# Exit controls follow the other primary controls, including free retreat before risky flight.
		if id in EXITS: continue
		seen[id] = true
		var hint: String = caption.call(id,actions[id])
		var title := short_title(hint)
		var flow := other
		if id in FIGHTS:
			flow = primary
			title = prefs.t("战斗","Fight")
			if hint == title: hint = prefs.t("进入回合制战斗。","Enter turn-based combat.")
		elif id in ["trade","talk"]:
			flow = primary
			title = prefs.t(NAMES[id][0],NAMES[id][1])
			if hint == title:
				hint = prefs.t("查看对方的货物。","Browse the goods.") if id == "trade" else prefs.t("听对方说话，选择话题。","Hear them out and choose a topic.")
		elif id in wagers:
			flow = primary
			title = prefs.t("赌博","Wager")
			if wagers.size() > 1:
				if not wager_toggle:
					wager_toggle = Button.new()
					wager_toggle.toggle_mode = true
					place(primary,wager_toggle,"wagers",title,"")
					wager_toggle.toggled.connect(func(open: bool):
						if game.chapters:
							seat_picker.visible = open
							stakes.hide()
						else:
							stakes.visible = open
							if open and not wager_toggle.is_hovered(): stakes.get_child(0).grab_focus())
					if game.chapters:
						for member in game.members:
							var choice := Button.new()
							place(seat_picker,choice,"seat:"+member,prefs.word(game.members[member].name),prefs.t("选择上桌的人","Choose a player"))
							choice.pressed.connect(func():
								seat.id = member
								for bet in stakes.get_children():
									var key: String = bet.get_meta("encounter_action")
									bet.visible = game.eligible_for_wager(member,key,game.stage)
									bet.tooltip_text = wager_hint(game,prefs,member,key) if bet.visible else ""
								stakes.show())
				flow = stakes
				title = prefs.t(BETS[id][0],BETS[id][1])
				if game.chapters and game.stage == game.Stage.BOSS and id == "fight":
					title = prefs.t("赌撤走弩手","Wager to dismiss the archer")
				if game.chapters: hint = "" # Populated only after choosing a player.
			if wagers.size() == 1: hint = ""
		elif NAMES.has(id):
			title = prefs.t(NAMES[id][0],NAMES[id][1])
		var button: Button
		if board and PROPS.has(id):
			title = prefs.word(PROPS[id])
			button = board.prop(id,title)
			hint += prefs.t("。点按或拖到桌面。"," · Click or drag onto the table.")
		else:
			button = Button.new()
			if game.chapters and id in wagers and wagers.size() > 1:
				button.pressed.connect(func(): seated_bet.emit(id,seat.id))
			else: button.pressed.connect(submitted.emit.bind(id))
		place(flow,button,id,title,hint)
	var exits := primary if primary.get_child_count() > 0 or other.get_child_count() == 0 else row()
	for id in EXITS:
		if not actions.has(id): continue
		var hint: String = caption.call(id,actions[id])
		var title := short_title(hint)
		if id == "road_leave":
			title = prefs.t("逃走","Leave") if game.stage == game.Stage.CART else prefs.t("离开","Leave")
			if actions.has("slip_past") or (game.road.creatures and game.road.npc in game.road.creatures.BLOCKERS):
				title = prefs.t("返回驿道","Return to the road")
			hint = prefs.t("退出这次接触，返回驿道。","Leave this encounter and return to the road.")
		elif NAMES.has(id): title = prefs.t(NAMES[id][0],NAMES[id][1])
		var button := Button.new()
		button.pressed.connect(submitted.emit.bind(id))
		place(exits,button,id,title,hint)
	exits.visible = exits.get_child_count() > 0
	primary.visible = primary.get_child_count() > 0
	stakes.hide()
	other.visible = other.get_child_count() > 0
	keyboard_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keyboard_hint.hide()
	add_child(keyboard_hint)

func short_title(full: String) -> String:
	return full.get_slice("（",0).get_slice(" (",0).strip_edges()
