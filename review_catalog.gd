extends Control
## The call sheet is separate from gameplay. Selections survive F1.
const Gallery = preload("res://gallery.gd")
const F = preload("res://review_fixtures.gd")
const People = F.People
const TABS := ["礼拜堂","巡游","战斗","牌桌","事件"]
const BLUE := Color("a9b9cb")
const PAPER := Color("fae4c0")
const GOLD := Color("eab877")
const MUTED := Color("b2a3a5")
signal launch(settings: Dictionary)
var settings := {
	"tab":0,"leader":"scavenger","count":1,"inside":false,"pixel":false,"provision":true,
	"region":F.GRAVE,"rival":F.WATCH,"battle_mode":0,"skill":"全力石击","relic":F.Goods.EYE,
	"item":"","goal":1,"site":"守夜人问话"
}
var buttons := {}
var place := F.GRAVE
var notice := ""
var main_action: Button
var wash: GradientTexture2D

func _ready() -> void:
	size = Vector2(1280,720)
	wash = GradientTexture2D.new()
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0.,.30,.51,.82,1.])
	wash.gradient.colors = PackedColorArray([Color("15131c00"),Color("15131c42"),Color("15131cef"),Color("15131cf7"),Color("221722f4")])
	wash.width = 1280
	rebuild()

func _draw() -> void:
	Gallery.backdrop(self,Gallery.region(place),Color(.87,.8,.87))
	var area := Rect2(Vector2.ZERO,size)
	var portrait := Gallery.actor(settings.leader)
	var h := minf(851.,582.*portrait.get_height()/portrait.get_width())
	Gallery.standing(self,portrait,Vector2(245,h+33.),h)
	draw_texture_rect(wash,area,false)
	var floor_glow := GradientTexture2D.new()
	floor_glow.fill_to = Vector2.DOWN
	floor_glow.gradient = Gradient.new()
	floor_glow.gradient.offsets = PackedFloat32Array([0.,.50,.79,1.])
	floor_glow.gradient.colors = PackedColorArray([Color("17152022"),Color("14121c00"),Color("121019c5"),Color("0f0c15fe")])
	draw_texture_rect(floor_glow,area,false)
	for y in [91.,389.,625.]:
		draw_line(Vector2(529,y),Vector2(1216,y),Color("ab7d5688"),1.)
		for x in [528.,1216.]:
			var c := Vector2(x,y)
			draw_colored_polygon([c+Vector2.UP*3,c+Vector2.RIGHT*6,c+Vector2.DOWN*3,c+Vector2.LEFT*6],GOLD)
	draw_line(Vector2(51,576),Vector2(103,576),GOLD,2.)
	draw_line(Vector2(51,580),Vector2(157,580),Color("bb8951a8"),1.)

func caption(words:String,x:int,y:int,w:int,h:int,px:int,tint:Color=PAPER,ink:=false) -> Label:
	var label := Label.new()
	label.text = words
	label.position = Vector2(x,y)
	label.size = Vector2(w,h)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",tint)
	if ink:
		label.add_theme_font_override("font",Gallery.display_font())
		label.add_theme_color_override("font_shadow_color",Color("110b13b8"))
		label.add_theme_constant_override("shadow_offset_y",3)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func style(bg:String,border:String,rule:=false) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(bg)
	skin.border_color = Color(border)
	if rule:
		skin.border_width_bottom = 2
	else:
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(3)
		skin.corner_radius_top_right = 12
		skin.corner_radius_bottom_left = 12
	return skin

func apply_ink(b: Button, on: bool, nav:=false, large:=false) -> void:
	var normal := style("872e3d" if large else "55323d" if on else "27212bdd","dbac77" if on or large else "67504a")
	if nav: normal = style("00000000","edb771" if on else "00000000",true)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",style("852e3dbb","f2bf78",nav))
	b.add_theme_stylebox_override("pressed",style("671c2d","ffd997",nav))
	b.add_theme_stylebox_override("focus",style("00000000","f5d696",true))
	b.add_theme_color_override("font_color",PAPER if large or on else Color("c8bbc0"))
	b.add_theme_font_size_override("font_size",21 if nav or large else 17)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND

func action(id:String,title:String,rect:Rect2,cb:Callable,on:=false,nav:=false,large:=false) -> Button:
	var b := Button.new()
	b.text = title
	b.position = rect.position
	b.size = rect.size
	apply_ink(b,on,nav,large)
	b.pressed.connect(cb)
	add_child(b)
	buttons[id] = b
	return b

func pick(field:String,value) -> void:
	var old_focus := get_viewport().gui_get_focus_owner()
	var focus_key = buttons.find_key(old_focus)
	settings[field] = value
	if field == "leader" and settings.tab == 2 and settings.battle_mode == 1:
		settings.skill = F.Skills.EXCLUSIVE[value][0]
	if field == "skill":
		var owner := F.skill_owner(value)
		if People.ORIGINS.has(owner): settings.leader = owner
		settings.count = maxi(settings.count,F.min_party(value))
	if field in ["battle_mode","tab"] and settings.tab == 2 and settings.battle_mode == 1:
		settings.skill = F.Skills.EXCLUSIVE[settings.leader][0]
	notice = ""
	rebuild()
	if focus_key != null and buttons.has(focus_key) and not buttons[focus_key].disabled:
		buttons[focus_key].grab_focus()

func list_picker(field:String,words:Array,x:int,y:int,w:int,title_if_empty:="随机") -> void:
	var menu := OptionButton.new()
	menu.position = Vector2(x,y)
	menu.size = Vector2(w,48)
	menu.fit_to_longest_item = false
	for value in words:
		menu.add_item(str(value) if value!="" else title_if_empty)
	menu.select(words.find(settings[field]))
	menu.item_selected.connect(func(i:int):pick(field,words[i]))
	menu.get_popup().max_size = Vector2i(720,455)
	menu.get_popup().add_theme_constant_override("v_separation",10)
	menu.get_popup().add_theme_font_size_override("font_size",18)
	apply_ink(menu,false)
	menu.add_theme_stylebox_override("normal",style("392731","8f6a4f"))
	menu.get_theme_stylebox("normal").content_margin_left = 18
	menu.add_theme_font_size_override("font_size",19)
	menu.add_theme_color_override("font_color",PAPER)
	add_child(menu)
	buttons[field] = menu

func strip(field:String,names:Array,values:Array,y:int,span:int=690,x:int=528) -> void:
	var width := span/float(names.size())
	for i in names.size():
		var b := action(field+str(i),names[i],Rect2(x+i*width,y,width-9,42),pick.bind(field,values[i]),settings[field]==values[i])
		if field == "count" and settings.tab == 2 and settings.battle_mode == 1 and values[i]<F.min_party(settings.skill):
			b.disabled = true
			b.tooltip_text = "演示此技能需要同伴。"

func enter(kind:String, pixel:bool=false) -> void:
	var choice := settings.duplicate()
	choice.kind = kind
	if kind == "chapel":
		settings.pixel = pixel
		choice.pixel = pixel
	if kind == "watchman":
		choice.rival = F.WATCH
		choice.kind = "boss"
	launch.emit(choice)

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	for i in TABS.size():
		action("tab%d"%i,TABS[i],Rect2(528+i*113,25,104,62),pick.bind("tab",i),i==settings.tab,true)
	action("exit","关闭",Rect2(1128,40,86,35),get_tree().quit)
	place = F.GRAVE
	var mode := "chapel"
	var hint := ""
	var call_to_action := "进入"
	match settings.tab:
		0:
			caption("预葬墓园  /  守夜礼拜堂",527,108,686,67,39,PAPER,true)
			caption("午夜敲了四声。这里却只有三口棺材。",529,180,684,34,19,BLUE)
			caption("起点",529,235,100,44,17,GOLD)
			strip("inside",["墓园铁门","礼拜堂内"],[false,true],236,304,592)
			var bell := action("bell",("携带" if settings.provision else "不带")+"亡铃的舌头",Rect2(910,236,296,42),pick.bind("provision",not settings.provision),settings.provision)
			bell.icon = Gallery.item(F.Goods.CLAPPER)
			bell.add_theme_constant_override("icon_max_width",29)
			bell.tooltip_text = "点此切换是否让队长携带铃舌。"
			caption("直接预演",529,310,112,42,17,GOLD)
			action("warden","第四声 · 守夜人",Rect2(634,310,255,42),enter.bind("watchman"))
			action("wager","守夜人的赌局",Rect2(910,310,296,42),enter.bind("watch_wager"))
		1:
			mode = "walk"
			place = settings.region
			caption("自由巡游",526,103,688,69,40,PAPER,true)
			for i in F.chapters().size():
				var chapter: String = F.chapters()[i]
				var label := chapter.replace("天王星·","")
				var b := action("region"+str(i),label,Rect2(528+(i%5)*138,190+(i/5)*54,128,44),pick.bind("region",chapter),place==chapter)
				if F.Chapters.FINALS.has(chapter): b.tooltip_text = chapter+"  ·  "+F.Chapters.FINALS[chapter]
			hint = "可在入口、中段和出口间跳转。沿途不会触发强制遭遇。"
			if F.Chapters.FINALS.has(place): hint = "终章  /  "+place+"    首领  /  "+F.Chapters.FINALS[place]+"    巡游不触发战斗。"
			call_to_action = "开始巡游"
		2:
			strip("battle_mode",["首领与对手","技能演出","战斗道具"],[0,1,2],123)
			mode = ["boss","skill","relic"][settings.battle_mode]
			if mode == "boss":
				place = F.chapter_for(settings.rival)
				list_picker("rival",F.foes(),528,205,443)
				caption(place,990,205,220,48,19,GOLD)
				hint = F.Run.Finale.STRANGERS.get(settings.rival,{}).get("skill","按所选队伍自动排阵。回合与结算沿用正式规则。")
				if settings.rival == F.WATCH: hint = "第四声 · 守夜人    直接从礼拜堂里的第一个回合开始。"
				if settings.rival == F.MIRROR: hint = "全杀终章。对手就是你的队伍。"
			else:
				place = F.chapter_for(F.Run.Finale.KING)
				if mode == "skill":
					list_picker("skill",F.Skills.DATA.keys(),528,205,443)
					var spec: Array = F.Skills.DATA[settings.skill]
					caption("%d 行动点"%spec[0],990,205,220,48,19,GOLD)
					hint = spec[2]+"。"
					var owner := F.skill_owner(settings.skill)
					if owner != "" and not People.ORIGINS.has(owner): hint += " 由队长临时借用敌方技能。"
				else:
					list_picker("relic",F.Goods.COMBAT,528,205,443)
					var icon := TextureRect.new()
					icon.position = Vector2(1004,189)
					icon.size = Vector2(78,78)
					icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					icon.texture = Gallery.item(settings.relic)
					add_child(icon)
					hint = F.Goods.DESCRIPTIONS[settings.relic]
				hint += "\n预置施放条件，自动演出一次，之后可继续操作。"
			call_to_action = "开始战斗" if mode == "boss" else "播放演出"
		3:
			mode = "table"
			place = F.RAIL
			strip("goal",["三轮一胜","七轮两胜","十一轮三胜"],[1,2,3],123)
			list_picker("item",[""]+F.all_items(),528,204,443,"空手入局")
			caption("带入一件道具",989,204,218,48,18,GOLD)
			hint = F.Items.SHORT.get(settings.item,F.GIFT_HELP.get(settings.item,"每轮从四件中选一件。对手的选择保持隐藏。"))
			call_to_action = "坐上牌桌"
		4:
			mode = "site"
			place = F.chapter_for(settings.site)
			caption("故人与奇遇",526,103,688,69,40,PAPER,true)
			list_picker("site",F.SITES.keys(),528,205,443)
			hint = "从第一次见面开始。已给队长配好可供尝试的线索与道具。"
			call_to_action = "进入现场"
	if hint != "":
		var help := caption(hint,530,282,678,84,18,BLUE)
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption("领队",529,406,80,39,18,GOLD)
	strip("count",["单人","双人","三人"],[1,2,3],405,312,902)
	var names: Array = []
	for member in F.party(settings.leader,settings.count): names.append(People.ORIGINS[member][0])
	var roster: String = "   /   ".join(names)
	if settings.leader == "patient" and settings.count > 1: roster = "预演特例   "+roster
	caption(roster,598,409,305,36,15,BLUE)
	for i in People.ORIGINS.size():
		var id: String = People.ORIGINS.keys()[i]
		var details: Array = People.ORIGINS[id]
		var b := action("role_"+id,details[0],Rect2(529+(i%4)*172,462+int(i/4)*54,163,44),pick.bind("leader",id),id==settings.leader)
		b.tooltip_text = details[2]
	caption("场  景  验  收     /     独  立  试  演",52,534,462,37,17,GOLD)
	caption(People.ORIGINS[settings.leader][0],46,589,480,82,54,PAPER,true)
	caption(notice if not notice.is_empty() else "F1 返回目录       F2 重演       P 暂停      ·      不写入正式旅程",529,575,700,39,16,Color("ffa583") if notice!="" else MUTED)
	if mode == "chapel":
		main_action = action("hand","A    手绘入场",Rect2(528,643,326,57),enter.bind(mode,false),false,false,true)
		var second := action("pixel","B    像素入场",Rect2(873,643,333,57),enter.bind(mode,true),false,false,true)
		second.add_theme_stylebox_override("normal",style("28404d","89adba"))
	else:
		main_action = action("launch",call_to_action,Rect2(877,643,329,57),enter.bind(mode),false,false,true)
		if (mode == "boss" and settings.rival == F.WATCH) or (mode=="site" and settings.site == "守夜人问话"):
			strip("pixel",["A  手绘","B  像素"],[false,true],651,287)
	queue_redraw()
