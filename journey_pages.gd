extends VBoxContainer
signal changed
signal item_used(action: String, owner: String)
var game
var section := ""
var prefs
var owner_id := ""
var details: VBoxContainer

class RouteStrip extends Control:
	var road
	func _draw() -> void:
		if not road: return
		var length := maxf(1, size.x - 30)
		var end: float = road.STOPS.boss + 35
		var y := size.y * 0.55
		draw_line(Vector2(15,y),Vector2(size.x-15,y),Color("#626066"),3)
		draw_line(Vector2(15,y),Vector2(15+length*road.limit()/end,y),Color("#9f9a89"),3)
		for stop in road.STOPS:
			if not road.visible_on_map(stop): continue
			var x: float = 15 + length * road.STOPS[stop] / end
			draw_circle(Vector2(x,y),5,Color("#d2baa1") if road.STOPS[stop] <= road.limit() else Color("#64646a"))
		var x: float = 15 + length * road.x/end
		draw_colored_polygon(PackedVector2Array([Vector2(x,y-7),Vector2(x-6,y-18),Vector2(x+6,y-18)]),Color("#e7bb6d"))

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if section == "map":
		show_map(list)
		return
	line(list,prefs.t("队伍金币　%d","Party gold    %d") % game.coins)
	var tabs := HFlowContainer.new()
	list.add_child(tabs)
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation",8)
	list.add_child(details)
	owner_id = game.road.speaker if game.road and game.members.has(game.road.speaker) else game.leader
	if game.table: owner_id = game.wager_actor
	for id in game.members:
		var b := Button.new()
		b.text = prefs.word(game.members[id].name)
		b.pressed.connect(show_owner.bind(id))
		tabs.add_child(b)
	if game.members.has(owner_id): show_owner(owner_id)
	elif not game.members.is_empty(): show_owner(game.members.keys()[0])
	else: line(details,prefs.t("队伍已无人幸存。","No surviving members."))

func line(parent: Control, caption: String) -> Label:
	var l := Label.new()
	l.text = caption
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func show_owner(id: String) -> void:
	owner_id = id
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var person: Dictionary = game.members[id]
	line(details,prefs.t("%s的行囊","%s’s inventory") % prefs.word(person.name)).add_theme_font_size_override("font_size",22)
	var live_hp: int = game.battle.units[id].hp if game.battle and game.battle.units.has(id) else person.hp
	line(details,prefs.t("生命 %d/%d　傲慢 %d　怯懦 %d　幸运 %d","HP %d/%d    Pride %d    Fear %d    Luck %d") % [live_hp,person.max_hp,person.pride,person.fear,person.luck])
	line(details,prefs.t("偷窃 %d　诈骗 %d　色欲 %d","Theft %d    Fraud %d    Lust %d") % [person.get("theft",0),person.get("fraud",0),person.get("lust",0)])
	if game.chapters: line(details,"单体普攻闪避 %.1f%%" % (person.fear * 0.1))
	if "sign" in person.skills: line(details,prefs.t("已学会手语","Skill: sign language"))
	if id == "patient": line(details,prefs.t("独行，无法学习手语","Solitary; cannot learn signing"))
	if person.has("common"):
		line(details,"固有攻击　%s　·　专属　%s　·　通用　%s" % [prefs.word(person.gear.weapon)," / ".join(game.Battle.Skills.EXCLUSIVE[id]),person.common])
		line(details,"技能道具　%s　·　配饰　%s / %s" % [person.gear.skill_item if person.gear.skill_item else "空",person.gear.accessory if person.gear.accessory else "空",person.gear.accessory2 if person.gear.accessory2 else "空"])
		if game.killed.size() > game.BLOOD_THRESHOLD: line(details,"嗜血成性　·　主动杀害 %d" % game.killed.size())
	if person.has("gear"):
		if not person.has("common"): line(details,prefs.t("武器：%s　配饰：%s","Weapon: %s    Accessory: %s") % [prefs.word(person.gear.weapon) if person.gear.weapon else prefs.t("徒手","Unarmed"),prefs.word(person.gear.accessory) if person.gear.accessory else prefs.t("无","None")])
		if game.can_equip():
			for action in game.Characters.equipment_actions(game.members,id):
				var parts: PackedStringArray = action.split(":")
				var button := Button.new()
				if parts[0] == "revise": button.text = "消耗错印勘误章，改学 "+parts[2]
				elif parts[0] == "remove": button.text = prefs.t("卸下 ","Remove ") + prefs.word(person.gear[parts[2]])
				else:
					button.text = prefs.t("装备 ","Equip ") + prefs.word(parts[3])
					if parts[2] != id: button.text += " · " + prefs.word(game.members[parts[2]].name)
				button.pressed.connect(change_gear.bind(action))
				details.add_child(button)
		else: line(details,prefs.t("当前阶段可查看装备。战前整队或回到驿道可更换。","Inspect equipment now; change it on the road or before battle."))
	var effects: Array = person.get("curses",[])
	line(details,prefs.t("生效中的状态","Active effects"))
	for curse in effects:
		line(details,"◆ %s　%s" % [curse,game.Curses.DESCRIPTIONS[curse]])
		if curse == "暴食": line(details,"距下次进食还剩 %d 个新地点。" % person.meal_due)
	for clause in person.get("burdens",[]): line(details,str(clause))
	if person.get("fatal_pact",false) and "致命赌约" not in person.get("burdens",[]): line(details,"致命赌约")
	if person.get("envy_pact",false) and "嫉妒" not in effects: line(details,"嫉妒 · 免受队友伤害")
	if effects.is_empty() and person.get("burdens",[]).is_empty() and not person.get("fatal_pact",false) and not person.get("envy_pact",false): line(details,prefs.t("无","None"))
	if game.battle and game.battle.units.has(id):
		var u: Dictionary = game.battle.units[id]
		line(details,prefs.t("护盾 %d　毒素 %d","Guard %d    Poison %d") % [u.guard,u.toxin])
		for flag in ["disarmed","framed"]:
			if u.get(flag,false): line(details,prefs.t("缴械","Disarmed") if flag == "disarmed" else prefs.t("栽赃","Framed"))
		if game.battle.wanted == id: line(details,prefs.t("通缉","Wanted"))
	if person.has("common"):
		for item in [person.gear.accessory,person.gear.accessory2]:
			if item != "": line(details,"%s　%s%s"%[item,game.Characters.ACCESSORIES[game.Characters.base_item(item)],"；防御多 1 盾" if item.begins_with("精制·") else ""])
	elif person.has("gear"):
		var weapon_id: String = game.Characters.weapon(person)
		var weapon_power: int = game.Battle.WEAPONS[weapon_id][-1] + int(person.gear.accessory == "磨刀石")
		line(details,prefs.t("武器基础威力 %d　配饰效果：%s","Weapon power %d    Accessory effect: %s") % [weapon_power,game.Characters.ACCESSORIES.get(person.gear.accessory,"—")])
	if game.battle and game.battle.turn == id and game.battle.units.has(id):
		line(details,prefs.t("本次行动点 %d / %d","Current AP %d / %d") % [game.battle.ap,game.battle.units[id].max_ap])
	var counts := {}
	for item in person.items: counts[item] = counts.get(item,0)+1
	if counts.is_empty(): line(details,prefs.t("空行囊","Empty inventory"))
	var groups := {}
	for item in counts:
		var category: String = item_category(item)
		if not groups.has(category): groups[category] = []
		groups[category].append(item)
	for category in ["战斗用品","赌局道具","装备","旅途道具","情报与凭证"]:
		if not groups.has(category): continue
		line(details,category)
		for item in groups[category]:
			var desc: String = prefs.word(item)
			if game.Items.GIFTS.has(item): desc += prefs.t("　·　恶魔的礼物，绑定个人","    ·    Devil’s gift, bound")
			if item in game.Road.Goods.DESCRIPTIONS: desc += "　·　"+game.Road.Goods.DESCRIPTIONS[item]
			if item == game.Road.GLOVE: desc += prefs.t("　·　列车交流时可尝试取钥匙。","    ·    Lift the corner key aboard the train.")
			elif item == game.Road.VENOM: desc += prefs.t("　·　受邀同桌后使用一次，走私犯死亡，留下余货。","    ·    Use once at the offered meal. The smuggler dies and leaves his stock.")
			elif item == "磨刀石": desc += prefs.t("　·　装进配饰栏，武器攻击威力 +1。","    ·    Equip in an accessory slot for +1 weapon power.")
			line(details,"%s  ×%d" % [desc,counts[item]])
			var action := ""
			if game.stage == game.Stage.CART and id == game.road.speaker:
				action = str(preload("res://encounter_actions.gd").PROPS.find_key(item)) if item in preload("res://encounter_actions.gd").PROPS.values() else ""
				if not game.can_choose(action): action = ""
			if item == game.Chapters.ASH and id in game.undo_point.get("owners",[]): action = "undo"
			if action != "":
				var use := Button.new()
				use.text = ("撤销 · "+str(game.undo_point.label)) if action == "undo" else prefs.t("使用","Use")
				use.pressed.connect(item_used.emit.bind(action,id))
				details.add_child(use)
	if game.table and id == game.wager_actor:
		line(details,prefs.t("本场牌桌道具","Current wager items"))
		var found := false
		var items: Dictionary = game.table.visible().bag
		for item in items:
			if items[item] > 0:
				line(details,"%s  ×%d" % [prefs.word(item),items[item]])
				found = true
		if not found: line(details,prefs.t("暂无道具","No items"))

func item_category(item: String) -> String:
	if item in preload("res://core/night_goods.gd").COMBAT: return "战斗用品"
	if item in game.Items.GIFTS or item in game.Items.SHORT: return "赌局道具"
	if game.Characters.slot(item) != "": return "装备"
	if item in ["干粮","备用止血包"]: return "战斗用品"
	if item in [game.Letter.LETTER,game.Letter.NOTICE,game.Letter.SEAT,game.Letter.RUBBING,"无主碑拓",game.Road.TIP] or item.ends_with("印记"): return "情报与凭证"
	return "旅途道具"

func change_gear(action: String) -> void:
	if game.choose(action):
		show_owner(owner_id)
		changed.emit()

func show_map(list: VBoxContainer) -> void:
	var road = game.road
	if game.stage == game.Stage.FORK:
		var fork = road.fork_map
		line(list,"岔路 · 沿路向东即可离开")
		for place in fork.STOPS:
			if fork.visible_on_map(place): line(list,fork.NAMES[place] + ("　· 队伍在此" if fork.nearby() == place else ""))
		return
	if not road:
		line(list,prefs.t("此旅程没有驿道记录。","No road is recorded for this run."))
		return
	line(list,game.chapters.heading() if game.chapters else prefs.t("借火驿道","Ember Road"))
	var strip := RouteStrip.new()
	strip.road = road
	strip.custom_minimum_size.y = 54
	list.add_child(strip)
	for stop in road.STOPS:
		if not road.visible_on_map(stop): continue
		var status: String
		if road.STOPS[stop] > road.limit(): status = prefs.t("前路未通","Road locked")
		elif road.mail_case and stop in road.mail_case.SITES and not road.mail_case.available(stop): status = prefs.t("已办结","Resolved")
		elif stop in ["pawn","dealer"] and road.market.closed.has(stop): status = prefs.t("已闭店","Closed")
		elif stop == "inn" and road.rested: status = prefs.t("已休整","Rested")
		elif stop == "cache" and road.cached: status = prefs.t("已取走行囊","Pack collected")
		elif stop == "cart" and not road.closed.is_empty(): status = prefs.t("遭遇结束","Encounter resolved")
		elif stop in ["gate","altar"] and not road.accessible(stop): status = prefs.t("已通过","Passed")
		elif road.patience.get(stop,-1) == 0: status = prefs.t("已收桌","Table closed")
		else: status = prefs.t("可前往","Accessible")
		var nearby: bool = absf(road.x - float(road.STOPS[stop])) <= 72
		var marker: String = prefs.t("　·　队伍在此","    ·    Party here") if nearby else ""
		line(list,"%s    %s%s" % [prefs.word(road.stop_name(stop)),status,marker])
