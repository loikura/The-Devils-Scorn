extends Control

const Gallery = preload("res://gallery.gd")
const Run = preload("res://core/run.gd")
const RoadView = preload("res://road_view.gd")
const AtlasWorld := preload("res://future/atlas_world.gd")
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
var chapel_view
var atlas_view
var atlas_key := ""
var atlas_positions := {}
var atlas_zoom := 1.
var default_dock:StyleBox
var note:=preload("res://future/margin_note.gd").new()
@onready var world: Control = $World
@onready var dock: PanelContainer = $Dock
@onready var box: VBoxContainer = $Dock/Stack/Body/Actions/Choices
@onready var notes: ScrollContainer = $Dock/Stack/Body/Notes
@onready var details: VBoxContainer = $Dock/Stack/Body/Notes/Details
@onready var heading: Label = $Dock/Stack/Heading/Title
@onready var score := preload("res://night_score.gd").new()
var origin_preview := ""
var run_seed := 0
@onready var scroll: ScrollContainer = $Dock/Stack/Body/Actions
var last_stage := -1
var panels
@onready var toolbar: HBoxContainer = $Dock/Stack/Heading/Toolbar
@onready var prefs = get_node("/root/Preferences")

func _ready() -> void:
	default_dock=dock.get_theme_stylebox("panel")
	add_child(score)
	add_child(note)
	note.hide()
	panels = Panels.new()
	notes.item_rect_changed.connect(dock.queue_redraw)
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
		Gallery.emblem(button,entry[0],21)
		button.tooltip_text = prefs.t("快捷键 ","Shortcut: ") + prefs.key_text(entry[0])
	if game: draw_screen()

func new_run() -> void:
	note.last_line=""
	note.whisper.text=""
	atlas_positions.clear()
	atlas_key = ""
	atlas_zoom = 1.
	combat_category = ""
	origin_preview = ""
	pawn_path = "user://pawn.cfg"
	var args := OS.get_cmdline_user_args()
	if get_tree().has_meta("play_knock") or "--knock" in args:
		if get_tree().has_meta("play_knock"): get_tree().remove_meta("play_knock")
		run_seed = 4075
		pawn_path = "user://knock-pawn.cfg"
		game = Run.new(run_seed,"",true,17)
		game.choose("pick_origin")
		game.choose("origin:scavenger")
		if game.chapel:
			game.chapel.pixel = false
			game.choose("enter_chapel")
		draw_screen()
		return
	run_seed = Time.get_ticks_usec()
	var version := Run.STORY_VERSION
	# A shared seed fixes only the starting roll. Keep demonstration pawn tickets
	# separate from the player's real ledger, including when restarting a run.
	for arg in args:
		var legacy := arg.begins_with("--journey-seed=")
		if not legacy and not arg.begins_with("--pixel-seed="): continue
		var value := arg.trim_prefix("--journey-seed=" if legacy else "--pixel-seed=")
		if value.is_valid_int() and str(int(value)) == value:
			run_seed = int(value)
			version = 17 if legacy else 18
			pawn_path = "user://preview-pawn.cfg" if legacy else "user://pixel-preview-pawn.cfg"
			break
	if "--rehearse" in args:
		if begin_rehearsal():return
		push_error("Rehearsal fixture did not resolve. Returning to origin selection.")
	if "--grave" in args:
		for arg in args:
			if arg.begins_with("--vigil-seed="):run_seed=int(arg.trim_prefix("--vigil-seed="))
		while Run.Chapters.new(run_seed,19).names_for_next().front()!=Run.Burial.REGION:run_seed+=1
		version=19
		pawn_path="user://burial-preview-pawn.cfg"
	game = Run.new(run_seed,PawnLedger.read_item(pawn_path),true,version)
	game.choose("pick_origin")
	draw_screen()

# A private group for looking at the real command UI and hit timings. It
# takes the same chapter actions as a normal party, without reading a ticket.
func begin_rehearsal()->bool:
	run_seed=10
	var trial:=Run.new(run_seed,"",true,19)
	if not trial.choose("pick_origin") or not trial.choose("origin:thief"):return false
	for id in ["sheriff","scavenger"]:
		trial.members[id]=Run.Characters.make(id,trial.rng,true)
	for command in ["yard:lodge","yard:stele","unearth","duel_yard"]:
		if not trial.choose(command):return false
	var plan:="line:sheriff,scavenger,thief"
	if not trial.can_choose(plan):plan="line:"+",".join(trial.battle.formations().front())
	if not trial.choose(plan) or not trial.choose("begin"):return false
	atlas_positions.clear()
	atlas_key=""
	origin_preview=""
	combat_category=""
	pawn_path="user://rehearsal-pawn.cfg"
	game=trial
	draw_screen()
	return true

func show_origins() -> void:
	var picker := preload("res://origin_select.gd").new()
	box.add_child(picker)
	picker.build(self)

func preview_role(id: String) -> void:
	origin_preview = id
	draw_screen()

func place_scene(view: Control) -> void:
	world.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func label_line(words: String, size: int = 17) -> Label:
	var line := Label.new()
	line.text = prefs.word(words)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", size)
	(details if world.visible else box).add_child(line)
	return line

func button_line(words: String, handler: Callable, parent: Control = box) -> Button:
	var button := Button.new()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
	var phase: int = game.table.phase
	var phases = game.Table.Phase
	if game.rules_version >= 15:
		var phase_name := ["四件取二" if game.rules_version>=19 else "四件取一","观察对面","选一张扣下","开牌或跳过","最后的申诉","结算"]
		var en_name := ["Pick two items" if game.rules_version>=19 else "Choose one item","Watch the rival","Play one card","Reveal or pass","Appeal","Result"]
		heading.text += "　·　"+prefs.t(phase_name[phase],en_name[phase])
	var stake: String = prefs.t("罚金 25，怯懦 +5，傲慢 −5","25 gold, fear +5, pride −5")
	if game.wager_target == "demon":
		stake = prefs.t("全队灵魂","The whole party’s souls")
	elif game.wager_is_fatal():
		stake = prefs.t("契约生效，旅程结束","The pact ends your run")
	elif game.wager_target == "duel":
		stake = prefs.t("%s阵亡","%s dies") % prefs.word(game.members[game.challenger].name)
	elif not game.chapters and game.wager_source == Run.Stage.BOSS and game.wager_target != "steal_hook":
		stake += prefs.t("，失去通关资格",", lose passage")
	var cost := label_line(prefs.t("败局代价　","At risk    ")+stake,16)
	cost.add_theme_color_override("font_color",Color("#f3b299"))
	if phase != phases.APPEAL:
		var passes: String = prefs.t("剩余跳过　我方 %d　对手 %d","Passes left    You %d   Rival %d") % [view.passes[0],view.passes[1]]
		if view.ties>0: passes += prefs.t("　平局 %d","    Ties %d") % view.ties
		label_line(passes,15)
	if phase in [phases.DRAFT,phases.APPEAL] and not view.note.is_empty(): label_line(view.note,15)
	if phase in [phases.PICK,phases.COMPARE]:
		if view.targeting == game.Items.GLASS:
			label_line(prefs.t("选自己至多一张，对方任意张，再翻转。","Select up to one of yours and any rival backs."),16)
		elif view.targeting == game.Items.LEFT_HAND:
			label_line(prefs.t("从左点金，依次打出，期间不能跳过。","Gild from the left. Play in order without passing."),16)
		elif view.forced_prefix > 0:
			label_line(prefs.t("锁定 %d 张，须出最左一张，不能跳过。","%d locked. Play leftmost. No pass.") % view.forced_prefix,16)
		elif view.color != "":
			var red: bool = view.color=="red"
			label_line(prefs.t("舞约生效，须优先出红牌。","Play red if possible.") if red else prefs.t("舞约生效，须优先出黑牌。","Play black if possible."),16)
		if not view.forecast.is_empty():
			var tools := PackedStringArray()
			for tool in view.forecast.tools: tools.append(prefs.word(tool))
			var shown: String = " · ".join(tools) if not tools.is_empty() else prefs.t("无道具","No items")
			label_line(prefs.t("瓶中所见　%s　%s","Forecast    %s   %s") % [Cards.label(view.forecast.card),shown],16)
	if not view.observed_pick.is_empty(): label_line(prefs.t("望远镜　","Spyglass    ")+prefs.word(view.observed_pick),16)
	if phase in [phases.DRAFT,phases.OBSERVE]:
		var faces := PackedStringArray()
		for card in view.hand: faces.append(Cards.label(card))
		label_line(prefs.t("手牌　","Hand    ")+"  ".join(faces),16 if faces.size()<10 else 14)
	if not view.bag.is_empty() and phase!=phases.APPEAL:
		var stock := PackedStringArray()
		for item in view.bag:
			stock.append(prefs.word(item)+(" ×%d"%view.bag[item] if view.bag[item]>1 else ""))
		label_line(prefs.t("道具　","Items    ")+" · ".join(stock),15)

func show_cabinet() -> void:
	var site: Array = game.Road.Goods.CASES[game.road.chapter]
	heading.text = prefs.word(site[0])
	var scene := preload("res://cabinet_view.gd").new()
	scene.chapter = game.road.chapter
	scene.game = game
	scene.submitted.connect(act)
	place_scene(scene)
	label_line(site[1])
	label_line("一人伸手，三格合拢。只能取一件。身上有 %d 枚金币。" % game.coins)
	var offers := HBoxContainer.new()
	box.add_child(offers)
	for item in game.road.goods.offers:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offers.add_child(slot)
		var button := button_line("%s　%d 金" % [item,game.Road.Goods.price(item)],act.bind("claim:"+item),slot)
		button.disabled = not game.can_choose("claim:"+item)
		button.tooltip_text = game.Road.Goods.DESCRIPTIONS[item]
		var detail := Label.new()
		detail.text = button.tooltip_text
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_font_size_override("font_size",15)
		slot.add_child(detail)
	var deal: Dictionary = game.road.goods.side_offer(game)
	var exits := HFlowContainer.new()
	box.add_child(exits)
	var alternative := button_line("%s　·　%s换%s" % [site[2],deal.cost,deal.item],act.bind("keep_vigil"),exits)
	alternative.disabled = not game.can_choose("keep_vigil")
	button_line("合上橱窗",act.bind("shut_case"),exits)

func show_road() -> void:
	if game.rules_version >= 18 and game.chapters:
		show_atlas()
		return
	var in_fork: bool = game.stage == Run.Stage.FORK
	var road = game.road.fork_map if in_fork else game.road
	heading.text = prefs.word("岔路" if in_fork else game.chapters.heading() if game.chapters else "借火驿道")
	var map := RoadView.new()
	map.road = road
	map.mirror = not in_fork and game.has_finale() and game.all_dead_before_gate()
	map.party_size = game.members.size()
	for id in game.members: map.travellers.append(str(game.members[id].get("origin",id)))
	var interact := Button.new()
	var travel_buttons := {}
	map.prompt_changed.connect(func(value: String):
		var stop: String = road.nearby()
		interact.text = value
		interact.disabled = stop.is_empty()
		interact.visible = not stop.is_empty()
		for id in travel_buttons: travel_buttons[id].visible = id!=stop)
	map.entered.connect(act)
	place_scene(map)
	box.add_child(interact)
	if game.rules_version >= 15:
		var shortcuts := HFlowContainer.new()
		box.add_child(shortcuts)
		if game.can_choose("enter_chapel"):
			var chapel := button_line("守夜礼拜堂",act.bind("enter_chapel"),shortcuts)
			Gallery.emblem(chapel,"candle",25)
			chapel.tooltip_text = "墓园北面传来敲门声。"
		var stops: Array = ["fork_shrine","fork_rest","fork_out"] if in_fork else ["cabinet","cart","gate","toll","bell_warden","boss"]
		var shown := 0
		for stop in stops:
			if not road.accessible(stop) or road.STOPS[stop] < road.x-76.: continue
			var travel := button_line("走向"+road.stop_name(stop),map.walk_to.bind(stop),shortcuts)
			travel.custom_minimum_size.y=46
			travel_buttons[stop] = travel
			travel.visible = stop!=road.nearby()
			Gallery.emblem(travel,"out" if stop in ["fork_out","boss"] else "candle",25)
			travel.tooltip_text = prefs.t("沿路前往并互动。按 %s 查看支路，移动可中止寻路。","Walk and interact. Press %s to see branches, or move to cancel travel.") % prefs.key_text("map")
			shown += 1
			if shown == 3: break
	interact.pressed.connect(map.interact)
	interact.custom_minimum_size.y = 36
	if not in_fork:
		var lead = game.members[game.leader]
		label_line(prefs.t("%s　生命 %d / %d","%s   HP %d / %d") % [prefs.word(lead.name),lead.hp,lead.max_hp])
	label_line(prefs.t("出面者　%s　·　金币 %d","Speaker    %s    ·    Gold %d") % [prefs.word(game.members[game.road.speaker].name), game.coins])
	var row := HBoxContainer.new()
	box.add_child(row)
	var actions: Dictionary = game.options()
	for id in actions:
		if id.begins_with("speak:"): button_line(action_caption(id, actions[id]), act.bind(id), row)
	if not game.events.is_empty() and (not game.chapters or game.events.back() != game.chapters.heading()): label_line(game.events.back())

func atlas_stops() -> Dictionary:
	var stops := {}
	var in_fork: bool = game.stage == Run.Stage.FORK
	var road = game.road.fork_map if in_fork else game.road
	var available: Array = game.chapter_stops()
	if game.yard and not in_fork:
		stops=game.yard.visible_sites()
		if game.yard.inside:return stops
		stops.enter_chapel="守夜礼拜堂"
	# Keep the main objective first. Use stable IDs even when a place has
	# a different caption per chapter or when an encounter has closed.
	var order := ["fork_out","fork_shrine","fork_rest"] if in_fork else [
		"gate","toll","bell_warden","boss","cart","cabinet","enter_chapel","ash","pawn",
		"post","court","grave","imp","watch","cache","dealer","inn"]
	for id in order:
		if id == "enter_chapel":
			if game.can_choose(id): stops[id] = prefs.t("守夜礼拜堂","Night chapel")
			continue
		if id not in available: continue
		var caption: String = road.stop_name(id)
		if id == "boss" and game.has_finale() and game.all_dead_before_gate(): caption = "镜像队伍"
		stops[id] = prefs.word(caption)
	return stops

func atlas_arrival(id: String, source: Control) -> void:
	# Ignore delayed arrivals from a prior map and never auto-enter while
	# inventory, settings or the route drawer own the input.
	if not is_instance_valid(source) or source != atlas_view or get_tree().paused: return
	if id not in source.stops or not source.close_to(id): return
	if game.stage not in [Run.Stage.ROAD,Run.Stage.FORK]: return
	if game.yard and game.stage==Run.Stage.ROAD and id in game.yard.names:
		act("yard:"+id)
		return
	if id == "enter_chapel":
		if game.can_choose(id):
			game.chapel.pixel = true
			act(id)
		return
	if not game.advance_at(id): return
	prefs.play_action("visit:"+id)
	combat_category = ""
	draw_screen()

func atlas_party() -> Array:
	var party := [game.members[game.leader].origin]
	for id in game.members:
		if id != game.leader: party.append(game.members[id].origin)
	return party

func atlas_place() -> String:
	if game.stage == Run.Stage.FORK: return "岔路"
	if game.yard and game.yard.inside:return Run.Burial.ROOM
	if game.has_finale() and game.all_dead_before_gate(): return AtlasWorld.Places.MIRROR
	return game.road.chapter

func atlas_location() -> String:
	if game.stage == Run.Stage.FORK: return game.road.chapter+"/fork"
	return atlas_place()+"/road"

func caught_in_yard(source:Control)->void:
	if is_instance_valid(source) and atlas_view==source and game.stage==Run.Stage.ROAD and game.yard:
		act("yard:baby")

func show_atlas() -> void:
	var in_fork: bool = game.stage == Run.Stage.FORK
	var place := atlas_place()
	atlas_key = atlas_location()
	if not is_instance_valid(atlas_view):
		atlas_view = AtlasWorld.new()
		atlas_view.name = "AtlasWorld"
		atlas_view.place = place
		atlas_view.stops = atlas_stops()
		var entry:=Vector2(0,8)
		if game.yard and not in_fork:
			atlas_view.yard=game.yard
			entry=Vector2(0,4.05) if game.yard.inside else Vector2(0,16)
			atlas_view.pursued.connect(caught_in_yard.bind(atlas_view),CONNECT_DEFERRED)
		atlas_view.spawn = atlas_positions.get(atlas_key,entry)
		atlas_view.zoom = atlas_zoom
		atlas_view.roster = atlas_party()
		atlas_view.process_mode = Node.PROCESS_MODE_PAUSABLE
		# Allow the input callback to finish before its viewport is detached.
		atlas_view.entered.connect(atlas_arrival.bind(atlas_view),CONNECT_DEFERRED)
		place_scene(atlas_view)
	else:
		atlas_view.stops = atlas_stops()
		atlas_view.queue_redraw()
	var map = atlas_view
	map.locked=game.stage==Run.Stage.YARD
	if map.locked:map.path.clear()
	if map.locked:
		heading.text=game.yard.names[game.yard.active]
		if game.members.size()>1:heading.text+="   ·   由"+game.members[game.road.speaker].name+"出面"
		var speech:=Label.new()
		speech.text=game.yard.line
		speech.add_theme_color_override("font_color",Color("f8dfbb"))
		speech.add_theme_font_size_override("font_size",19)
		speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		box.add_child(speech)
		var actions:=HFlowContainer.new()
		actions.add_theme_constant_override("h_separation",8)
		box.add_child(actions)
		var menu:Dictionary=game.options()
		for id in menu:
			var reply:=button_line(menu[id],act.bind(id),actions)
			reply.flat=true
			reply.custom_minimum_size=Vector2(83,39)
			reply.add_theme_font_size_override("font_size",18)
			reply.add_theme_color_override("font_color",Color("efc082"))
			if id=="walk_away":reply.add_theme_color_override("font_color",Color("c6bab0"))
		return
	var chapter: String = prefs.t("最终章","Final chapter") if game.has_finale() else prefs.t("第 %d / %d 章","Chapter %d / %d") % [game.chapters.visited.size(),game.chapters.regular_count]
	var objective:=""
	if in_fork:
		objective=prefs.t("穿过岔路，选择下一章","Choose the next chapter")
	elif map.yard:
		if game.yard.inside:objective=prefs.t("调查婚宴账簿，找昨日的新娘","Search the ledger and speak to the bride")
		elif game.yard.unlocked:objective=prefs.t("已取得钥匙，东门可通行","Leave through the eastern gate")
		else:objective=prefs.t("寻找墓园钥匙","Find the cemetery key")
		if game.yard.inside and game.yard.answered.get("bride",false):
			objective=prefs.t("从南门返回墓园","Return through the south door")
	elif game.has_finale():objective=prefs.t("前往终章门楼","Reach the last gate")
	else:
		var cleared:=0
		for id in ["gate","toll","bell_warden"]:
			if game.road.creatures.resolved.has(id):cleared+=1
		objective=prefs.t("通过出口，前往岔路","Head for the crossroads") if cleared==3 else prefs.t("击败拦路者　%d / 3","Defeat the road guards   %d / 3")%cleared
	var latest:=""
	if not game.events.is_empty() and game.events.back()!=game.chapters.heading():latest=game.events.back()
	note.set_objective(chapter+"  "+prefs.word(place),objective,latest)

func roaming()->bool:
	if not game or game.rules_version<18 or not game.chapters:return false
	if game.stage==Run.Stage.CHAPEL:return game.chapel!=null and game.chapel.topic.is_empty()
	return game.stage in [Run.Stage.ROAD,Run.Stage.FORK]

func restore_field()->void:
	var free:=roaming()
	dock.visible=not free and panels.page.is_empty()
	note.visible=free and panels.page.is_empty()

func show_surface() -> Control:
	var board := Surface.new()
	board.game = game
	if game.rules_version >= 15 and game.stage == Run.Stage.BATTLE:
		board.set_targets(game.options(),"basic" if combat_category.is_empty() else combat_category)
	board.submitted.connect(act)
	place_scene(board)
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
		var price := "table will close" if left == 0 else "%d patience left" % left
		var speaker_id := id.trim_prefix("speak:")
		if game.road.will_pay_to_switch(game, speaker_id):
			price += ", fatal" if game.members[speaker_id].hp <= game.Curses.BLOOD_PRICE else ", pay %d HP" % game.Curses.BLOOD_PRICE
		return "Seat %s (%s)" % [member_name,price]
	if id == "slip_past":
		var place: String = game.road.npc
		return "50%% chance to get past. %s gains %d fear. Failure starts a fight." % [prefs.word(game.members[game.road.speaker].name),game.road.creatures.fear_cost(game.members[game.road.speaker],place)]
	if game.stage == Run.Stage.CART and id in ["talk","trade"] and game.Curses.has(game.members[game.road.speaker],"色欲"):
		if game.members[game.road.speaker].hp <= game.Curses.BLOOD_PRICE:
			return "Trade (fatal)" if id == "trade" else "Talk (fatal)"
		return "Trade (pay 3 HP, goods cost no gold)" if id == "trade" else "Talk (pay 3 HP)"
	if id == "buy" and game.stage == Run.Stage.CART:
		return "Collect the crate (blood paid)" if game.Curses.has(game.members[game.road.speaker],"色欲") else "Buy the crate (%d gold)" % game.road.price(game)
	return prefs.word(caption)

func show_wager_seating(actions: Dictionary) -> void:
	show_surface()
	if game.wager_target=="grave_prize" and game.yard:label_line("对手　"+str(game.yard.names[game.yard.active]))
	elif game.wager_target == "duel" and game.chapters and game.wager_source == Run.Stage.BOSS:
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
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	box.add_child(grid)
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color",Color("#efd3ad"))
	box.add_child(hint)
	hint.hide()
	for i in 4:
		var id := "take_%d" % i
		var pick := Button.new()
		var item: String = game.table.trays[0][i]
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.custom_minimum_size.y = 42
		pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pick.disabled=not actions.has(id)
		pick.text = (prefs.t("已选 ","Taken ") if pick.disabled else prefs.t("选取 ","Take ")) + prefs.word(item)
		pick.pressed.connect(act.bind(id))
		grid.add_child(pick)
		var detail: String = Surface.Etching.item_hint(item,prefs)
		pick.tooltip_text = prefs.word(item)+"\n"+detail
		var show_hint := func():
			hint.text = detail
			hint.show()
		pick.focus_entered.connect(show_hint)
		pick.mouse_entered.connect(show_hint)
		pick.focus_exited.connect(hint.hide)
		pick.mouse_exited.connect(hint.hide)

func draw_screen() -> void:
	if game.stage!=Run.Stage.TABLE and has_node("WagerEffects") and not game.history.is_empty() and game.history.back() not in ["compare","skip","accept","die"]:
		get_node("WagerEffects").get_child(0).stop()
	score.for_story(game)
	var keep_atlas := false
	if is_instance_valid(atlas_view) and not atlas_key.is_empty():
		atlas_positions[atlas_key] = atlas_view.at
		atlas_zoom = atlas_view.zoom
		# Inventory edits and a new speaker only affect the dock. Keep the
		# live camera and navigation when the actors and locations match.
		if game.rules_version >= 18 and game.stage in [Run.Stage.ROAD,Run.Stage.FORK,Run.Stage.YARD]:
			keep_atlas = atlas_key == atlas_location() and atlas_view.roster == atlas_party() and atlas_view.stops.keys() == atlas_stops().keys()
	if not keep_atlas: atlas_view = null
	var in_chapel: bool = game.stage == Run.Stage.CHAPEL
	var keep: bool = in_chapel and is_instance_valid(chapel_view) and chapel_view.state == game.chapel
	for region in [box,world,details]:
		for node in region.get_children():
			if keep and node == chapel_view: continue
			if keep_atlas and node == atlas_view: continue
			region.remove_child(node)
			node.queue_free()
	if not keep: chapel_view = null
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL if game.stage == Run.Stage.ORIGIN else Control.SIZE_SHRINK_BEGIN
	world.visible = game.stage != Run.Stage.ORIGIN
	var talking:bool=game.stage==Run.Stage.YARD
	dock.ornamented = world.visible and not talking
	if talking:
		var clear:=StyleBoxEmpty.new()
		clear.content_margin_top=6
		clear.content_margin_left=42
		clear.content_margin_right=42
		dock.add_theme_stylebox_override("panel",clear)
	else:dock.add_theme_stylebox_override("panel",default_dock)
	dock.queue_redraw()
	var commands:bool=game.stage==Run.Stage.BATTLE and game.rules_version>=19 and game.battle.modern and game.battle.phase==game.Battle.Phase.ACTIVE
	world.anchor_bottom=1. if roaming() or talking else (.852 if commands else .75)
	dock.anchor_top = (.795 if talking else minf(.852,world.anchor_bottom)) if world.visible else 0.
	restore_field()
	$Dock/Stack/Heading.visible = world.visible
	notes.visible = world.visible and not commands and not talking
	if last_stage != game.stage:
		scroll.scroll_vertical = 0
		notes.scroll_vertical = 0
		last_stage = game.stage
	toolbar.visible = game.stage != Run.Stage.ORIGIN and not talking
	if in_chapel:
		if keep:
			chapel_view.refresh()
		else:
			chapel_view = preload("res://chapel_director.gd").new()
			chapel_view.name = "Chapel"
			chapel_view.state = game.chapel
			chapel_view.journey = self
			place_scene(chapel_view)
		if roaming():
			var c=game.chapel
			var task:String="调查三口棺材，听清第四声"
			if c.stock.is_empty():task="离开礼拜堂，回到墓园"
			elif c.route!="":task="沿红线寻找地下入口"
			elif chapel_view.at_gate():task=prefs.key_text("interact")+"  听听门口小鬼的提议"
			elif c.heard.size()==3:task="询问守夜人"
			note.set_objective("守夜礼拜堂",task,c.notice)
		return
	if game.stage == Run.Stage.ORIGIN:
		show_origins()
		return
	if game.stage == Run.Stage.CABINET:
		show_cabinet()
		return
	if game.stage==Run.Stage.YARD:
		show_atlas()
		return
	if game.stage in [Run.Stage.ROAD,Run.Stage.FORK]:
		show_road()
		return
	if game.stage == Run.Stage.CHAPTER_CHOICE:
		var spread := preload("res://chapter_spread.gd").new()
		spread.options = game.chapters.offered.duplicate()
		spread.submitted.connect(act)
		place_scene(spread)
		var final_turn: bool = game.chapters.visited.size() >= game.chapters.regular_count
		heading.text = prefs.t("最终章" if final_turn else "魔人故事 · 章节岔路","Last chapter" if final_turn else "Fork in the story")
		var options: Dictionary = game.options()
		var directions := HFlowContainer.new()
		box.add_child(directions)
		for region in spread.options:
			var route := button_line(region,act.bind("chapter:"+str(region)),directions)
			route.custom_minimum_size=Vector2(185,48)
			Gallery.emblem(route,"out")
		if options.has("return_chapter"):
			var back := button_line(prefs.t("翻回上一章","Revisit chapter"),act.bind("return_chapter"),directions)
			back.custom_minimum_size=Vector2(140,48)
			back.tooltip_text=options.return_chapter
			Gallery.emblem(back,"quill")
		label_line(game.chapters.heading())
		return
	var title: String
	match game.stage:
		Run.Stage.SELECT_FIGHTER: title = prefs.t("选择谁上赌桌","Choose a player") if game.selects_wager_player() else TITLES[game.stage]
		Run.Stage.ALTAR: title = game.road.fork_map.NAMES.fork_rest if game.road and game.road.fork_map and game.road.fork_map.nearby() == "fork_rest" else "岔路祭坛"
		Run.Stage.CREATURE: title = game.road.stop_name(game.road.npc)
		Run.Stage.LETTER: title = game.road.NAMES[game.road.mail_case.site]
		Run.Stage.WAYPOINT: title = game.waypoint.title
		Run.Stage.CART: title = "熄火的蒸汽列车"
		Run.Stage.BOSS: title = "终章门楼" if game.chapters else TITLES[game.stage]
		Run.Stage.SPOILS: title = "决定走私犯的命运" if game.spared else "选择一项回报"
		Run.Stage.SHOP: title = game.road.NAMES[game.road.npc]
		Run.Stage.VERDICT: title = "被告的去留" if game.verdict_target == "defendant" else "决定对方的命运"
		Run.Stage.PURCHASE: title = "贪婪索债"
		Run.Stage.BATTLE: title = game.road.stop_name(game.battle.creature) if game.battle.creature != "" else game.road.NAMES[game.battle.merchant] if game.battle.merchant != "" else "昨日法庭 · 先判官" if game.battle.trial else "镜像队伍" if game.battle.mirror else ("驿道交锋" if game.battle.cart_fight or game.battle.gate_fight or game.battle.merchant != "" else "守门首领战")
		_: title = TITLES[game.stage]
	heading.text = prefs.word(title)
	var actions: Dictionary = game.options()
	if game.stage == Run.Stage.SELECT_FIGHTER and game.selects_wager_player():
		show_wager_seating(actions)
		return
	var board
	if game.stage in [Run.Stage.CART, Run.Stage.BATTLE, Run.Stage.TABLE]:
		board = show_surface()
	else:
		var place := preload("res://cabinet_view.gd").new()
		place.game = game
		place.chapter = game.road.chapter if game.road else ""
		place.landmark = game.road.npc if game.road else ""
		if game.stage == Run.Stage.LETTER: place.landmark = game.road.mail_case.site
		if game.stage == Run.Stage.ALTAR or game.stage == Run.Stage.WAYPOINT: place.landmark = "altar"
		if game.stage == Run.Stage.END: place.landmark = "end"
		place_scene(place)
	if game.stage == Run.Stage.BOSS and not game.final_gate().is_empty():
		heading.text = prefs.word(game.road.chapter)+"　·　"+prefs.word(game.road.finale)
	if game.stage == Run.Stage.BATTLE and not game.battle.finale.is_empty():
		heading.text = prefs.word(game.battle.finale)
	if game.stage == Run.Stage.TABLE and game.selects_wager_player():
		heading.text += "　·　" + prefs.word(game.members[game.wager_actor].name)
	var encounter: bool = game.stage in [Run.Stage.CART,Run.Stage.GATE,Run.Stage.BOSS,Run.Stage.SHOP,Run.Stage.LETTER,Run.Stage.CREATURE,Run.Stage.ALTAR,Run.Stage.WAYPOINT]
	if game.stage == Run.Stage.CART:
		label_line(prefs.t("出面者　%s　·　对方傲慢 %d","Speaker   %s   ·   Opponent pride %d") % [prefs.word(game.members[game.road.speaker].name),game.road.PRIDE.cart])
	elif game.road and game.stage in [Run.Stage.GATE,Run.Stage.BOSS] and game.final_gate().is_empty():
		label_line(prefs.t("出面者　%s　·　对方傲慢 %d　·　耐心 %d/%d　·　金币 %d","Speaker %s    ·    NPC pride %d    ·    Patience %d/%d    ·    Gold %d") % [prefs.word(game.members[game.road.speaker].name), game.road.PRIDE[game.road.npc], game.road.patience[game.road.npc], game.road.initial_patience(game,game.road.npc), game.coins])
	var show_roster: bool = not encounter and game.stage not in [Run.Stage.TABLE,Run.Stage.BATTLE,Run.Stage.CHAPTER_CHOICE,Run.Stage.END]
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
	elif game.stage == Run.Stage.GATE and game.road and game.road.creatures and game.road.creatures.must_defeat("gate"):
		label_line("守卫把长杆横在路上。先打赢他，放他走也能通过。")
	elif game.road and game.stage in [Run.Stage.GATE,Run.Stage.BOSS] and game.road.refuses():
		label_line("对方收起桌上的东西，示意你们离开。")
	elif game.stage == Run.Stage.CREATURE:
		if game.road.npc == "imp": label_line("小鬼蹲在路边，专心数着口袋里的 %d 件东西。它没有拦你。" % game.road.creatures.lots.imp.size())
		elif game.road.creatures.must_defeat(game.road.npc):
			if game.road.npc == "toll": label_line("差役折断验票杆，往后退了一步，等你先出手。")
			elif game.road.chapter == "昨日法庭": label_line("审判席早已空了。先判官留下的判词，还在墙里一遍遍回响。")
			else: label_line("%s堵住了出口。第五声将重创全队，缴械可以打断连响。" % game.road.stop_name("bell_warden"))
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
		if game.rules_version >= 15 and game.battle.modern and game.battle.phase == game.battle.Phase.ACTIVE:
			var b = game.battle
			if not combat_category.is_empty() and combat_category.begins_with("skill"):
				var skills: Array = b.Skills.names(b.units[b.turn])
				var index := int(combat_category.trim_prefix("skill"))
				if index < skills.size(): label_line(b.Skills.DATA[skills[index]][2])
			if not combat_category:
				var current_unit: Dictionary = b.units[b.turn]
				var tactics := PackedStringArray()
				for skill in b.Skills.names(current_unit):
					var info: Array = b.Skills.DATA[skill]
					tactics.append("%s %d" % [prefs.word(skill),info[0]])
				label_line(prefs.t("技能耗点　","AP cost    ")+"　".join(tactics),15)
			if not b.finale.is_empty():
				label_line(prefs.word(game.Finale.STRANGERS[b.finale].skill),15)
			if b.trial or b.mirror: label_line(b.summary())
			elif not b.journal.is_empty(): label_line(b.journal.back())
		else: label_line(game.battle.summary())
	elif game.stage == Run.Stage.ALTAR and game.road and game.road.fork_map:
		label_line("屋内有可以休整的床铺。" if game.road.fork_map.nearby() == "fork_rest" else "碑前留着旧契约。你可以查看，也可以直接离开。")
	elif game.stage == Run.Stage.BOSS and game.road and game.road.creatures:
		var meeting: Dictionary = game.final_gate()
		if meeting.is_empty():
			label_line(prefs.t("门前只站着你们自己。","Your own party stands at the gate."))
		else:
			label_line(prefs.word(meeting.line))
			var clue := label_line(prefs.word(meeting.hint),15)
			clue.add_theme_color_override("font_color",Color("#e1b77f"))
	elif game.stage == Run.Stage.TABLE:
		table_info()
	elif game.stage == Run.Stage.END:
		label_line(game.ending, 19)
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
		if not game.events.is_empty() and game.stage != Run.Stage.BOSS and not (game.stage==Run.Stage.CART and game.road.tab=="meet"):
			var latest := label_line(game.events.back(),15)
			latest.mouse_filter = Control.MOUSE_FILTER_PASS
			latest.tooltip_text = "\n".join(game.events.slice(maxi(0,game.events.size()-4)))
		return
	var drafting: bool = game.stage == Run.Stage.TABLE and game.table.phase == game.Table.Phase.DRAFT
	if drafting: draft_cards(actions)
	var parent: Control = box
	if game.stage == Run.Stage.TABLE and (game.table.phase == game.Table.Phase.PICK or game.table.targeting == game.Items.DREAM):
		var grid := HFlowContainer.new()
		box.add_child(grid)
		parent = grid
	var combat_bar: bool = game.stage == Run.Stage.BATTLE and game.battle.modern and game.battle.phase == game.Battle.Phase.ACTIVE
	if combat_bar:
		if commands:
			var fighter:Dictionary=game.battle.units[game.battle.turn]
			var trail:PackedStringArray=[]
			for note in details.get_children():
				if note is Label:trail.append(note.text)
			heading.text=prefs.word(fighter.name)+"    "+prefs.t("行动点 ","AP ")+str(game.battle.ap)
			if not game.battle.journal.is_empty():
				heading.text+="      ·      "+str(game.battle.journal.back())
			heading.mouse_filter=Control.MOUSE_FILTER_PASS
			heading.tooltip_text="\n".join(trail)
		show_combat_actions(actions)
	else:
		heading.tooltip_text=""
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
			var face: int = int(id.get_slice("_",1))
			button.text = Cards.label(face)
			button.custom_minimum_size = Vector2(44,40)
			button.add_theme_font_size_override("font_size",18)
			button.add_theme_color_override("font_color",Color("#ffa9a1") if Cards.color(face) == "red" else Color("#ebdfc8"))
			button.tooltip_text = "扣下这张牌"
		elif id.begins_with("reveal:"):
			button.tooltip_text = game.Items.SHORT[id.trim_prefix("reveal:")]
		elif caption != detail: button.tooltip_text = detail
	if game.stage == Run.Stage.END:
		button_line("再来一局", new_run)
		button_line("返回首页", return_to_menu)
		return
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
	var compact:bool=game.rules_version>=19
	if compact:
		bar.alignment=FlowContainer.ALIGNMENT_CENTER
		bar.add_theme_constant_override("h_separation",8)
		if not combat_category.is_empty():
			var back:=button_line(prefs.t("‹  返回","‹  Back"),toggle_combat.bind(combat_category),bar)
			back.custom_minimum_size=Vector2(99,44)
			for key in selections.get(combat_category,[]):
				var description:String=actions[key]
				var target:=description.get_slice("（",0)
				if key.begins_with("skill") or key.begins_with("basic"):
					var id:String=key.get_slice(":",1)
					if battle.units.has(id):target=entries[combat_category]+"  ›  "+battle.units[id].name
				var choice:=button_line(target,act.bind(key),bar)
				choice.tooltip_text=description
				choice.custom_minimum_size=Vector2(132,44)
			return
	for group in entries:
		var options: Array = selections.get(group,[])
		var handler := toggle_combat.bind(group)
		if options.size() == 1 and group in ["defend","escape"]: handler = act.bind(options[0])
		var button := button_line(entries[group],handler,bar)
		button.disabled = options.is_empty()
		var emblem: String = {"basic":"attack","skill3":"quill"}.get(group,group)
		Gallery.emblem(button,emblem,26)
		button.custom_minimum_size = Vector2(92,49)
		if compact:
			button.custom_minimum_size=Vector2(98,44)
			button.add_theme_font_size_override("font_size",16)
			if group in ["basic","defend"] or group.begins_with("skill"):
				var cost:int=battle.Skills.DATA[entries[group]][0] if group.begins_with("skill") else 1
				button.text+="  "+str(cost)
			if group=="defend":button.tooltip_text=actions.defend
			if group=="basic":button.tooltip_text=prefs.t("选择攻击目标，或直接点击敌人。","Choose a target or click an enemy.")
		if group == combat_category:
			button.add_theme_stylebox_override("normal",button.get_theme_stylebox("pressed"))
		if group.begins_with("skill"):
			button.add_theme_color_override("font_color",Color("#eed09c"))
		if group == "escape" and battle.flight != null:
			button.tooltip_text = str(actions.get("escape","最终首领无路可逃。" if battle.contact == "boss" else "对方具有疾速，无法逃跑。"))
		if group.begins_with("skill"):
			var data: Array = battle.Skills.DATA[entries[group]]
			button.tooltip_text = "%d 点 · %s" % [data[0],data[2]]
	if compact:
		var stop:=button_line(prefs.t("收手","End turn"),act.bind("end_turn"),bar)
		stop.custom_minimum_size=Vector2(97,44)
		stop.tooltip_text=actions.end_turn
		stop.add_theme_color_override("font_color",Color("#9cdecf"))
		return
	var targets := HFlowContainer.new()
	box.add_child(targets)
	for action in selections.get(combat_category,[]):
		button_line(actions[action],act.bind(action),targets)
	button_line(actions.end_turn,act.bind("end_turn"),targets)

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
		prefs.play_action(id)
		draw_screen()

func return_to_menu() -> void:
	get_tree().change_scene_to_file("res://Start.tscn")
