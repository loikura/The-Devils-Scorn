extends VBoxContainer
signal changed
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
	if "sign" in person.skills: line(details,prefs.t("已学会手语","Skill: sign language"))
	if id == "patient": line(details,prefs.t("独行，无法学习手语","Solitary; cannot learn signing"))
	if person.has("gear"):
		line(details,prefs.t("武器：%s　配饰：%s","Weapon: %s    Accessory: %s") % [prefs.word(person.gear.weapon) if person.gear.weapon else prefs.t("徒手","Unarmed"),prefs.word(person.gear.accessory) if person.gear.accessory else prefs.t("无","None")])
		if game.can_equip():
			for action in game.Characters.equipment_actions(game.members,id):
				var parts: PackedStringArray = action.split(":")
				var button := Button.new()
				if parts[0] == "remove": button.text = prefs.t("卸下 ","Remove ") + prefs.word(person.gear[parts[2]])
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
	if person.has("gear"):
		var weapon_id: String = game.Characters.weapon(person)
		var weapon_power: int = game.Battle.WEAPONS[weapon_id][-1] + int(person.gear.accessory == "磨刀石")
		line(details,prefs.t("武器基础威力 %d　配饰效果：%s","Weapon power %d    Accessory effect: %s") % [weapon_power,game.Characters.ACCESSORIES.get(person.gear.accessory,"—")])
	if game.battle and game.battle.turn == id and game.battle.units.has(id):
		line(details,prefs.t("本次行动点 %d / %d","Current AP %d / %d") % [game.battle.ap,game.battle.units[id].max_ap])
	var counts := {}
	for item in person.items: counts[item] = counts.get(item,0)+1
	if counts.is_empty(): line(details,prefs.t("空行囊","Empty inventory"))
	for item in counts:
		var desc: String = prefs.word(item)
		if game.Items.GIFTS.has(item): desc += prefs.t("　·　恶魔的礼物，绑定个人","    ·    Devil’s gift, bound")
		line(details,"%s  ×%d" % [desc,counts[item]])
	if game.table and id == game.wager_actor:
		line(details,prefs.t("本场牌桌道具","Current wager items"))
		var found := false
		var items: Dictionary = game.table.visible().bag
		for item in items:
			if items[item] > 0:
				line(details,"%s  ×%d" % [prefs.word(item),items[item]])
				found = true
		if not found: line(details,prefs.t("暂无道具","No items"))

func change_gear(action: String) -> void:
	if game.choose(action):
		show_owner(owner_id)
		changed.emit()

func show_map(list: VBoxContainer) -> void:
	var road = game.road
	if not road:
		line(list,prefs.t("此旅程没有驿道记录。","No road is recorded for this run."))
		return
	line(list,prefs.t("借火驿道　·　金色箭头是队伍的位置","Ember Road    ·    The gold marker shows your party"))
	var strip := RouteStrip.new()
	strip.road = road
	strip.custom_minimum_size.y = 54
	list.add_child(strip)
	for stop in road.STOPS:
		if stop == "inn" and not road.has_inn: continue
		var status: String
		if road.STOPS[stop] > road.limit(): status = prefs.t("前路未通","Road locked")
		elif stop == "inn" and road.rested: status = prefs.t("已休整","Rested")
		elif stop == "cache" and road.cached: status = prefs.t("已取走行囊","Pack collected")
		elif stop == "cart" and not road.closed.is_empty(): status = prefs.t("遭遇结束","Encounter resolved")
		elif stop in ["gate","altar"] and not road.accessible(stop): status = prefs.t("已通过","Passed")
		elif road.patience.get(stop,-1) == 0: status = prefs.t("已收桌","Table closed")
		else: status = prefs.t("可前往","Accessible")
		var nearby: bool = absf(road.x - float(road.STOPS[stop])) <= 72
		var marker: String = prefs.t("　·　队伍在此","    ·    Party here") if nearby else ""
		line(list,"%s    %s%s" % [prefs.word(road.NAMES[stop]),status,marker])
