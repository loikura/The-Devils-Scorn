extends VBoxContainer
## Inventory and road drawers never change the run until a real action is submitted.
signal changed
signal destination_picked(stop: String)
signal item_used(action: String, owner: String)

const Gallery = preload("res://gallery.gd")
const Actions = preload("res://encounter_actions.gd")
const GOLD := Color("#e9c38a")
const BONE := Color("#e4d8c8")
const LICHEN := Color("#9fcac1")
const ASH := Color("#ac9fa1")
const FADE := Color("#59464b")
const CATEGORIES := ["战斗用品","赌局道具","装备","旅途道具","情报与凭证"]
const CATEGORY_NAMES := ["Supplies","Wager items","Equipment","Travel items","Evidence"]

var game
var shared_scroll := false
var section := ""
var prefs
var owner_id := ""
var details: HBoxContainer
var profile: VBoxContainer
var selected_tab := 0
var profile_tabs: Array[Button] = []

class Bust extends Control:
	var sprite: Texture2D

	func _draw() -> void:
		if not sprite: return
		var source := sprite.get_size()
		var width := minf(source.x,source.y*.60)
		var height := minf(source.y,width*size.y/size.x)
		var crop := Rect2((source.x-width)*.5,source.y*.027,width,height)
		draw_texture_rect_region(sprite,Rect2(Vector2.ZERO,size),crop)
		draw_line(Vector2(0,size.y-1),Vector2(size.x,size.y-1),Color("#947354"),1.0)

class CategorySeal extends Control:
	var category: String

	func _draw() -> void:
		var center := size*.5
		draw_set_transform(center)
		var perimeter := PackedVector2Array([Vector2(0,-13),Vector2(12,0),Vector2(0,13),Vector2(-12,0),Vector2(0,-13)])
		draw_colored_polygon(perimeter,Color("#392b36"))
		draw_polyline(perimeter,Color("#997653"),1.2,true)
		match category:
			"战斗用品":
				draw_line(Vector2(-5,0),Vector2(5,0),GOLD,2.5,true)
				draw_line(Vector2(0,-5),Vector2(0,5),GOLD,2.5,true)
			"赌局道具":
				draw_rect(Rect2(-4,-5,8,10),GOLD,false,1.)
				draw_circle(Vector2.ZERO,1.5,GOLD)
			"装备":
				draw_arc(Vector2(0,1),4.,0,TAU,16,GOLD,1.4,true)
				draw_circle(Vector2(0,-4),2.2,GOLD)
			"情报与凭证":
				draw_rect(Rect2(-6,-3,12,7),GOLD,false,1.)
				draw_polyline(PackedVector2Array([Vector2(-5,-3),Vector2(0,1),Vector2(5,-3)]),GOLD,1.,true)
			_:
				draw_colored_polygon(PackedVector2Array([Vector2(-3,-3),Vector2(6,-6),Vector2(3,3),Vector2(-6,6)]),GOLD)
				draw_circle(Vector2.ZERO,1.4,FADE)

class RouteStrip extends Control:
	var stamps := []
	var here := Vector2.ZERO
	var reach := 0.0
	var trail

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED: queue_redraw()

	func project(p: Vector2) -> Vector2:
		var progress := inverse_lerp(30.,trail.spine[-1].x,p.x)
		var x := lerpf(15.,size.x-15.,progress)
		return Vector2(x, size.y*.5+p.y*(size.y-45.)/580.)

	func draw_labels(row: Array, upper: bool) -> void:
		if row.is_empty(): return
		# Track real map positions. Move labels sideways only when two
		# neighbours would otherwise overlap near a narrow checkpoint.
		var right := size.x
		var cap := minf(205.,size.x/row.size())
		for i in range(row.size()-1,-1,-1):
			var stamp: Dictionary = row[i]
			var label: Label = stamp.label
			var natural := ThemeDB.fallback_font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x + 18.
			label.size = Vector2(minf(cap,natural),label.get_combined_minimum_size().y)
			label.position.x = minf(right-label.size.x,project(stamp.point).x-label.size.x*.5)
			right = label.position.x
		var left := 0.
		for stamp in row:
			var label: Label = stamp.label
			label.position.x = roundf(maxf(left,label.position.x))
			left = label.position.x+label.size.x
			label.position.y = 0. if upper else size.y-label.size.y
			var pin := Vector2(label.position.x+.5*label.size.x,label.size.y if upper else label.position.y)
			draw_line(project(stamp.point),pin,Color(stamp.tone,.55),1.,true)

	func _draw() -> void:
		if stamps.is_empty(): return
		for edge in trail.segments:
			var a: Vector2 = edge[0]
			var b: Vector2 = edge[1]
			var start := project(a)
			var end := project(b)
			draw_line(start,end,Color("786065"),1.8,true)
			if a.x>=reach: continue
			if b.x>reach: end = start.lerp(end,inverse_lerp(a.x,b.x,reach))
			draw_line(start,end,Color("cea56e"),2.,true)
		var upper := []
		var lower := []
		for stamp in stamps:
			if stamp.point.y<0.: upper.append(stamp)
			else: lower.append(stamp)
		draw_labels(upper,true)
		draw_labels(lower,false)
		for entry in stamps:
			var spot := project(entry.point)
			var r := 4.5 if entry.current else 3.5
			var mark := PackedVector2Array([spot+Vector2(0,-r),spot+Vector2(r,0),spot+Vector2(0,r),spot+Vector2(-r,0)])
			draw_circle(spot,r+1.5,Color("291e29"))
			draw_colored_polygon(mark,entry.tone)
		var cursor := project(here)
		draw_circle(cursor,7,Color("#261d29"),true,-1,true)
		draw_circle(cursor,6,GOLD,false,1.4,true)
		draw_circle(cursor,3.6,Color("#da6251"),true,-1,true)

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	add_theme_constant_override("separation",2)
	if section == "map":
		show_map()
		return
	if game.members.is_empty():
		line(self,prefs.t("队伍已无人幸存。","No surviving members."))
		return
	details = HBoxContainer.new()
	details.add_theme_constant_override("separation",15)
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.custom_minimum_size.y = 100
	add_child(details)
	var first: String = game.road.speaker if game.road and game.members.has(game.road.speaker) else game.leader
	if game.table: first = game.wager_actor
	show_owner(first if game.members.has(first) else game.members.keys()[0])

func line(parent: Control, caption: String, tone := BONE, pixels := 15) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color",tone)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_constant_override("line_spacing",0)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func compact(parent: Control, caption: String, tone := BONE, pixels := 15) -> Label:
	var label := line(parent,caption,tone,pixels)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.tooltip_text = caption
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label

func column(parent: Control, ratio := 1.) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",2)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_stretch_ratio = ratio
	parent.add_child(stack)
	return stack

func reader(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	parent.add_child(scroll)
	return scroll

func clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func show_owner(id: String) -> void:
	owner_id = id
	profile_tabs.clear()
	clear(details)
	var person: Dictionary = game.members[id]
	var photo := Bust.new()
	photo.sprite = Gallery.Pixels.portrait(id)
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	photo.custom_minimum_size = Vector2(108,100)
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	details.add_child(photo)
	var stats := column(details,.55)
	stats.custom_minimum_size.x = 168
	if game.members.size()>1:
		var picker := OptionButton.new()
		picker.fit_to_longest_item = false
		for member in game.members:
			picker.add_item(prefs.word(game.members[member].name))
		picker.select(game.members.keys().find(id))
		picker.item_selected.connect(func(index: int): show_owner(game.members.keys()[index]))
		stats.add_child(picker)
	else:
		compact(stats,prefs.t("%s的行囊","%s’s inventory") % prefs.word(person.name),GOLD,19)
	var hp: int = game.battle.units[id].hp if game.battle and game.battle.units.has(id) else person.hp
	compact(stats,prefs.t("生命 %d / %d","HP %d / %d") % [hp,person.max_hp])
	var meter := ProgressBar.new()
	meter.custom_minimum_size.y = 5
	meter.show_percentage = false
	meter.max_value = person.max_hp
	meter.value = hp
	for part in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = FADE if part == "background" else Color("#b04545")
		meter.add_theme_stylebox_override(part,style)
	stats.add_child(meter)
	compact(stats,prefs.t("队伍金币　%d","Party gold    %d") % game.coins,GOLD)
	details.add_child(VSeparator.new())
	var sheet := column(details,1.06)
	var tabs := HBoxContainer.new()
	sheet.add_child(tabs)
	for caption in [prefs.t("属性","Stats"),prefs.t("装备","Gear"),prefs.t("状态","Effects")]:
		var tab := Button.new()
		tab.text = caption
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size",15)
		tab.pressed.connect(show_profile.bind(profile_tabs.size()))
		tabs.add_child(tab)
		profile_tabs.append(tab)
	profile = column(reader(sheet))
	show_profile(selected_tab)
	details.add_child(VSeparator.new())
	show_items(column(details,1.55),person)

func show_profile(index: int) -> void:
	selected_tab = index
	for i in profile_tabs.size():
		profile_tabs[i].set_pressed_no_signal(i==index)
		profile_tabs[i].add_theme_color_override("font_pressed_color",GOLD)
	clear(profile)
	profile.get_parent().scroll_vertical = 0
	var person: Dictionary = game.members[owner_id]
	if index == 1:
		equipment(person)
	elif index == 2:
		effects(person)
	else:
		var dodge: String = prefs.t("　闪避 %.1f%%","   Dodge %.1f%%") % (person.fear*.1) if game.chapters else ""
		var summary := line(profile,prefs.t("傲慢 %d　怯懦 %d　幸运 %d","Pride %d   Fear %d   Luck %d") % [person.pride,person.fear,person.luck]+dodge)
		if game.chapters:
			summary.mouse_filter = Control.MOUSE_FILTER_PASS
			summary.tooltip_text = prefs.t("闪避只适用于单体普攻。","Dodge applies to single-target basic attacks.")
		line(profile,prefs.t("偷窃 %d　诈骗 %d　色欲 %d","Theft %d    Fraud %d    Lust %d") % [person.get("theft",0),person.get("fraud",0),person.get("lust",0)])
		if person.has("common"):
			var exclusive := " / ".join(game.Battle.Skills.EXCLUSIVE[owner_id].map(prefs.word))
			var common: String = prefs.word(person.common)
			var skills := line(profile,exclusive+"　·　"+common,LICHEN,14)
			skills.mouse_filter = Control.MOUSE_FILTER_PASS
			skills.tooltip_text = prefs.t("专属　%s\n通用　%s","Class skills   %s\nCommon skill   %s") % [exclusive,common]
		if "sign" in person.skills: line(profile,prefs.t("已学会手语","Skill: sign language"))
		if owner_id=="patient": line(profile,prefs.t("独行，无法学习手语","Solitary, unable to learn signing"))

func equipment(person: Dictionary) -> void:
	if not person.has("gear"):
		line(profile,prefs.t("无","None"))
		return
	var gear: Dictionary = person.gear
	var attack: String = prefs.word(gear.weapon) if gear.weapon else prefs.t("徒手","Unarmed")
	if person.has("common"):
		var empty: String = prefs.t("空","Empty")
		line(profile,prefs.t("固有攻击　%s　·　技能道具　%s","Attack   %s   ·   Skill item   %s") % [attack,prefs.word(gear.skill_item) if gear.skill_item else empty],GOLD)
		line(profile,prefs.t("配饰　%s / %s","Accessories   %s / %s") % [prefs.word(gear.accessory) if gear.accessory else empty,prefs.word(gear.accessory2) if gear.accessory2 else empty])
	else:
		var weapon_id: String = game.Characters.weapon(person)
		var power: int = game.Battle.WEAPONS[weapon_id][-1] + int(gear.accessory=="磨刀石")
		line(profile,prefs.t("武器　%s　威力 %d","Weapon   %s   Power %d") % [attack,power])
		line(profile,prefs.t("配饰　%s","Accessory   %s") % prefs.word(gear.accessory))
	if game.can_equip():
		var flow := HFlowContainer.new()
		profile.add_child(flow)
		for action in game.Characters.equipment_actions(game.members,owner_id):
			var parts: PackedStringArray = action.split(":")
			var button := Button.new()
			if parts[0]=="revise":
				button.text = prefs.t("改学 ","Learn ")+prefs.word(parts[2])
				button.tooltip_text = prefs.t("消耗错印勘误章","Consumes a correction stamp")
			elif parts[0]=="remove":
				button.text = prefs.t("卸下 ","Remove ")+prefs.word(gear[parts[2]])
			else:
				button.text = prefs.t("装备 ","Equip ")+prefs.word(parts[3])
				if parts[2]!=owner_id: button.text += " · "+prefs.word(game.members[parts[2]].name)
			button.add_theme_font_size_override("font_size",14)
			button.pressed.connect(change_gear.bind(action))
			flow.add_child(button)
	else:
		line(profile,prefs.t("战前整队或回到驿道可更换。","Change gear on the road or before battle."),ASH,14)
	for item in [gear.accessory,gear.get("accessory2","")]:
		if item!="": line(profile,prefs.word(item)+"　"+item_info(item),LICHEN,14)

func change_gear(action: String) -> void:
	if game.choose(action):
		show_owner(owner_id)
		profile_tabs[selected_tab].grab_focus()
		changed.emit()

func effects(person: Dictionary) -> void:
	if game.battle and game.battle.units.has(owner_id):
		var unit: Dictionary = game.battle.units[owner_id]
		line(profile,prefs.t("护盾 %d　毒素 %d","Guard %d    Poison %d") % [unit.guard,unit.toxin],LICHEN)
		if game.battle.turn==owner_id:
			line(profile,prefs.t("本次行动点 %d / %d","Current AP %d / %d") % [game.battle.ap,unit.max_ap],GOLD)
		var flags := {"disarmed":["缴械","Disarmed"],"framed":["栽赃","Framed"],"paper_groom":["纸替身","Paper decoy"],"borrowed_ap":["下次行动少 1 点","−1 AP next turn"]}
		for key in flags:
			if unit.get(key,false): line(profile,prefs.t(flags[key][0],flags[key][1]))
		if game.battle.wanted==owner_id: line(profile,prefs.t("通缉","Wanted"))
	var kills: int = game.killed.size()+(game.chapters.prior_kills if game.chapters else 0)
	if kills>game.BLOOD_THRESHOLD: line(profile,prefs.t("嗜血成性　·　主动杀害 %d","Bloodlust    ·    %d kills") % kills,GOLD)
	var curses: Array = person.get("curses",[])
	for curse in curses:
		line(profile,"%s　%s" % [prefs.word(curse),prefs.word(game.Curses.DESCRIPTIONS[curse])])
		if curse=="暴食": line(profile,prefs.t("距下次进食还剩 %d 个新地点。","New locations until next meal    %d") % person.meal_due)
	for clause in person.get("burdens",[]): line(profile,prefs.word(str(clause)))
	if person.get("fatal_pact",false) and "致命赌约" not in person.get("burdens",[]): line(profile,prefs.word("致命赌约"))
	if person.get("envy_pact",false) and "嫉妒" not in curses: line(profile,prefs.t("嫉妒 · 免受队友伤害","Envy · Immune to allied damage"))
	if profile.get_child_count()==0: line(profile,prefs.t("无生效中的状态","No active effects"),ASH)

func item_info(item: String) -> String:
	if item in game.Burial.Relics.DESCRIPTIONS:return game.Burial.Relics.DESCRIPTIONS[item]
	if item in game.Burial.DESCRIPTIONS:return game.Burial.DESCRIPTIONS[item]
	if item in game.Road.Goods.DESCRIPTIONS: return prefs.word(game.Road.Goods.DESCRIPTIONS[item])
	if item in game.Items.GIFTS: return prefs.t("恶魔的礼物，绑定个人","Devil’s gift, bound")
	if item in game.Items.SHORT: return prefs.word(game.Items.SHORT[item])
	if item == game.Road.GLOVE: return prefs.t("列车交流时可尝试取钥匙。","Lift the corner key aboard the train.")
	if item == game.Road.VENOM: return prefs.t("受邀同桌后使用一次，走私犯死亡，留下余货。","Use once at the offered meal. The smuggler dies and leaves his stock.")
	if item == "警徽": return prefs.t("交易时亮出，没收走私犯的货物。","Show during trade to seize the cargo.")
	if item == "备用止血包": return prefs.t("战斗中恢复生命。","Restore HP in combat.")
	if item == "干粮": return prefs.t("战斗中进食，或抵消暴食的饥饿。","Eat in combat or satisfy Gluttony.")
	if item == game.Road.TIP: return prefs.t("在岗哨或截票差役面前出示。","Present at the checkpoint or toll.")
	if item == game.Characters.BELL: return prefs.t("能引开守卫，也能还给收钟人。","Distract a guard or return it to the bell keeper.")
	if item == game.Chapters.ASH: return prefs.t("消耗后撤销上一步决定。","Spend to undo the last decision.")
	if item in game.Characters.SKILL_ITEMS: return prefs.word(game.Characters.SKILL_ITEMS[item])
	var base: String = game.Characters.base_item(item)
	if base in game.Characters.ACCESSORIES:
		return prefs.word(game.Characters.ACCESSORIES[base])+(prefs.t("，防御多 1 盾","  +1 guard when defending") if base!=item else "")
	return ""

func item_action(item: String) -> String:
	if item==game.Chapters.ASH and owner_id in game.undo_point.get("owners",[]): return "undo"
	if game.stage==game.Stage.CART and owner_id==game.road.speaker:
		var action = Actions.PROPS.find_key(item)
		if action!=null and game.can_choose(action): return action
	return ""

func show_items(bag: VBoxContainer, person: Dictionary) -> void:
	var at_table: bool = game.table!=null and owner_id==game.wager_actor
	var items := {}
	for item in person.items: items[item] = items.get(item,0)+1
	var wagering: Dictionary = game.table.visible().bag if at_table else {}
	var heading: String = prefs.t("本场牌桌道具","Current wager items") if at_table else prefs.t("随身物品　%d","Carried items   %d") % items.size()
	compact(bag,heading,GOLD,17)
	var scroll := reader(bag)
	var list := column(scroll)
	if at_table:
		if wagering.is_empty(): line(list,prefs.t("暂无道具","No items"),ASH)
		for item in wagering:
			if wagering[item]>0: item_row(list,item,wagering[item],"赌局道具","")
		line(list,prefs.t("随身物品","Carried items"),GOLD)
	if game.yard and game.yard.unlocked and owner_id==game.leader:item_row(list,game.Burial.KEY,1,"情报与凭证","")
	if items.is_empty() and not (game.yard and game.yard.unlocked and owner_id==game.leader): line(list,prefs.t("空行囊","Empty inventory"),ASH)
	var groups := {}
	for item in items:
		var category := item_category(item)
		if not groups.has(category): groups[category] = []
		groups[category].append(item)
	# Live interactions come first even in a backpack filled with equipment.
	for ready in [true,false]:
		for category in CATEGORIES:
			for item in groups.get(category,[]):
				var action := item_action(item)
				if action.is_empty() == ready: continue
				item_row(list,item,items[item],category,action)

func item_row(list: VBoxContainer, item: String, amount: int, category: String, action: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 40
	row.add_theme_constant_override("separation",8)
	list.add_child(row)
	var texture := Gallery.item(item)
	var icon: Control
	if texture:
		var picture := TextureRect.new()
		picture.texture = texture
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon = picture
	else:
		var seal := CategorySeal.new()
		seal.category = category
		icon = seal
	icon.custom_minimum_size.x = 34
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(icon)
	var text := compact(row,prefs.word(item)+"  ×%d" % amount,LICHEN if action!="" else BONE,15)
	text.size_flags_stretch_ratio = .84
	var info := item_info(item)
	var category_name: String = prefs.t(category,CATEGORY_NAMES[CATEGORIES.find(category)])
	var desc := compact(row,info if not info.is_empty() else category_name,ASH,14)
	desc.size_flags_stretch_ratio = 1.45
	var hint: String = prefs.word(item)+" · "+category_name+"\n"+info
	text.tooltip_text = hint
	icon.tooltip_text = hint
	desc.tooltip_text = hint
	if action!="":
		var button := Button.new()
		button.text = prefs.t("撤销","Undo") if action=="undo" else prefs.t("使用","Use")
		button.tooltip_text = str(game.undo_point.label) if action=="undo" else hint
		button.add_theme_font_size_override("font_size",14)
		button.pressed.connect(item_used.emit.bind(action,owner_id))
		row.add_child(button)

func item_category(item: String) -> String:
	if item in game.Road.Goods.COMBAT or item in game.Burial.Relics.DESCRIPTIONS: return "战斗用品"
	if item in game.Items.GIFTS or item in game.Items.SHORT: return "赌局道具"
	if game.Characters.slot(item) != "": return "装备"
	if item in ["干粮","备用止血包"]: return "战斗用品"
	if item in [game.Letter.LETTER,game.Letter.NOTICE,game.Letter.SEAT,game.Letter.RUBBING,"无主碑拓",game.Road.TIP] or item.ends_with("印记"): return "情报与凭证"
	return "旅途道具"

func stop_status(road, stop: String, fork: bool) -> String:
	if road.STOPS[stop]>road.limit(): return prefs.t("前路未通","Road locked")
	if fork: return prefs.t("可前往","Accessible") if road.accessible(stop) else prefs.t("已办结","Resolved")
	if road.mail_case and stop in road.mail_case.SITES and not road.mail_case.available(stop): return prefs.t("已办结","Resolved")
	if stop in ["pawn","dealer"] and road.market.closed.has(stop): return prefs.t("已闭店","Closed")
	if stop=="inn" and road.rested: return prefs.t("已休整","Rested")
	if stop=="cache" and road.cached: return prefs.t("已取走行囊","Pack collected")
	if stop=="cart" and not road.closed.is_empty(): return prefs.t("遭遇结束","Encounter resolved")
	if stop=="imp" and road.creatures.imp_dead: return prefs.t("已办结","Resolved")
	if stop=="toll" and road.creatures.toll_clear or stop=="bell_warden" and road.creatures.bell_clear: return prefs.t("已通过","Passed")
	if stop in ["gate","altar"] and not road.accessible(stop): return prefs.t("已通过","Passed")
	if road.patience.get(stop,-1)==0: return prefs.t("已收桌","Table closed")
	return prefs.t("可前往","Accessible")

func show_map() -> void:
	if not game.road:
		line(self,prefs.t("此旅程没有驿道记录。","No road is recorded for this run."))
		return
	var fork: bool = game.stage==game.Stage.FORK
	var road = game.road.fork_map if fork else game.road
	var stops: Array = road.STOPS.keys().filter(func(id): return road.visible_on_map(id))
	stops.sort_custom(func(a,b): return road.STOPS[a]<road.STOPS[b])
	var heading: String = game.chapters.heading() if game.chapters else prefs.t("借火驿道","Ember Road")
	if game.chapters and prefs.language == "en":
		var number: String = "Final chapter" if game.chapters.final_chapter() else "Chapter %d" % game.chapters.visited.size()
		heading = number+"    "+prefs.word(game.road.chapter)
	if fork: heading = prefs.t("岔路","Fork")
	var nearby: String = road.nearby()
	var legend: String = prefs.t("　　红点是队伍，点亮色地名可前往。","    Red marks the party. Click a lit stop to travel.")
	if road.limit() < road.trail.spine[-1].x: legend += prefs.t("　灰线为未通路段。","    Grey · Road locked")
	compact(self,heading+legend,GOLD,15)
	var strip := RouteStrip.new()
	strip.trail = road.trail
	strip.here = road.world_point()
	strip.reach = road.limit()
	strip.custom_minimum_size.y = 87
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(strip)
	for stop in stops:
		var current: bool = nearby==stop
		var status := stop_status(road,stop,fork)
		var locked: bool = road.STOPS[stop]>road.limit()
		var tone := GOLD if current else (ASH if locked else LICHEN if road.accessible(stop) else BONE)
		var name_label := compact(strip,prefs.word(road.stop_name(stop)),tone,15)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.tooltip_text = name_label.text + " · " + status
		if game.stage in [game.Stage.ROAD,game.Stage.FORK] and road.accessible(stop):
			var select_stop := func(event: InputEvent):
				if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
					get_viewport().set_input_as_handled()
					destination_picked.emit(stop)
			name_label.mouse_filter = Control.MOUSE_FILTER_STOP
			name_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			name_label.tooltip_text = prefs.t("走向","Walk to ")+prefs.word(road.stop_name(stop))+" · "+status
			name_label.gui_input.connect(select_stop)
			name_label.mouse_entered.connect(func(): name_label.add_theme_color_override("font_color",Color("#fff1ce")))
			name_label.mouse_exited.connect(func(): name_label.add_theme_color_override("font_color",tone))
		strip.stamps.append({"point":road.site(stop),"label":name_label,"tone":tone,"current":current})
