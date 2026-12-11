extends VBoxContainer
## Read-only views of a live run, including its current wager inventory.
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
		var status: String
		if road.STOPS[stop] > road.limit(): status = prefs.t("前路未通","Road locked")
		elif stop == "cache" and road.cached: status = prefs.t("已取走行囊","Pack collected")
		elif stop == "cart" and not road.closed.is_empty(): status = prefs.t("遭遇结束","Encounter resolved")
		elif stop in ["gate","altar"] and not road.accessible(stop): status = prefs.t("已通过","Passed")
		elif road.patience.get(stop,-1) == 0: status = prefs.t("已收桌","Table closed")
		else: status = prefs.t("可前往","Accessible")
		var nearby: bool = absf(road.x - float(road.STOPS[stop])) <= 72
		var marker: String = prefs.t("　·　队伍在此","    ·    Party here") if nearby else ""
		line(list,"%s    %s%s" % [prefs.word(road.NAMES[stop]),status,marker])
