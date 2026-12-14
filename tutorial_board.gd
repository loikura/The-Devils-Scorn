extends Control
## Input surface for the practice board. The same 3D road, landmarks, cast and
## printed deck used on a journey stay visible behind the lesson controls.
const Gallery := preload("res://gallery.gd")
const Etching := preload("res://table_etching.gd")
const Figure := preload("res://battle_figure.gd")
const Run := preload("res://core/run.gd")
const Stage := preload("res://paper_stage.gd")
const RoadView := preload("res://road_view.gd")
const GOLD := Color("#ffdc90")
const MILK := Color("#f8eee1")
const DARK := Color("#16121ee8")
var guide
var prefs
var field: RoadView
var stage: Stage
var overlay := Control.new()
var art: Etching
var topic := 0
var step := 0
var areas := {}
var hover := -1
var down := -1
var route := PackedVector2Array()
var corner := 0
var mid: Vector2

func _ready() -> void:
	prefs = get_node("/root/Preferences")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	overlay.draw.connect(paint)
	add_child(overlay)
	art = Etching.new(overlay,1.)
	mouse_exited.connect(point.bind(-1))
	set_process(false)

func present() -> void:
	topic = guide.topic
	step = guide.step
	set_process(false)
	route.clear()
	areas.clear()
	down = -1
	point(-1)
	var sample: Run = guide.sample
	var area = sample.road.fork_map if step in [9,10] else sample.road
	if field and (topic!=guide.Lesson.ROAD or area!=field.road):
		remove_child(field)
		field.queue_free()
		field = null
	if topic==guide.Lesson.ROAD:
		if stage:
			overlay.remove_child(stage)
			stage.queue_free()
			stage = null
		if not field:
			field = RoadView.new()
			field.road = area
			field.travellers = ["sheriff"]
			field.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			add_child(field)
			move_child(field,0)
			field.custom_minimum_size = Vector2.ZERO
			field.set_process_input(false)
			field.mouse_filter = MOUSE_FILTER_IGNORE
			field.focus_mode = FOCUS_NONE
		for stop in field.stage.props:
			field.stage.props[stop].visible = area.visible_on_map(stop)
		field.walking = false
		field.queue_redraw()
	else:
		var mode := "battle" if topic==guide.Lesson.FIGHT else "train"
		if topic==guide.Lesson.ENCOUNTER and step>=7: mode = "encounter"
		stage = Stage.acquire(overlay,sample.road.chapter,mode)
	overlay.queue_redraw()

func walk(target: String) -> void:
	# The walkthrough owns a short guided walk. Holding a movement key must not
	# divert it into an unprepared encounter. Use the ordinary path and camera.
	areas.clear()
	var area = field.road
	route = area.trail.route(area.world_point(),area.site(target),area.limit())
	corner = 0
	field.walking = true
	overlay.queue_redraw()
	set_process(true)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not field: return
	var pos: Vector2 = field.road.world_point()
	var remaining := RoadView.WALK_SPEED*delta
	while corner<route.size() and remaining>.0001:
		var next := pos.move_toward(route[corner],remaining)
		var motion := next-pos
		if motion.length_squared()>.001:
			field.facing = atan2(motion.x,motion.y)
			field.gait_direction = motion.normalized()
		remaining -= pos.distance_to(route[corner])
		pos = next
		if pos.is_equal_approx(route[corner]): corner += 1
	field.road.set_point(pos)
	field.queue_redraw()
	if corner==route.size():
		set_process(false)
		guide.arrived()

func point(index: int) -> void:
	if hover==index: return
	hover = index
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index>=0 else Control.CURSOR_ARROW
	tooltip_text = guide.actions.get_child(index).tooltip_text if index>=0 and index<guide.actions.get_child_count() else ""
	overlay.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse or guide==null or guide.waiting!="": return
	var key := -1
	for index in areas:
		if areas[index].has_point(event.position):
			key = index
			break
	point(key)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			down = key
		elif key>=0 and down==key and key<guide.actions.get_child_count():
			accept_event()
			guide.actions.get_child(key).pressed.emit()

func paint() -> void:
	if not guide or size.x<10. or size.y<10.: return
	areas.clear()
	mid = size*.5
	if stage:
		var span := clampf(size.x/size.y*4.6,8.5,14.5)
		stage.scene(overlay,span,1.-(70./size.y) if topic==guide.Lesson.FIGHT else .79,.19)
	match topic:
		guide.Lesson.ROAD: paint_road()
		guide.Lesson.ENCOUNTER: paint_meeting()
		guide.Lesson.TABLE:
			if step<2: paint_meeting()
			else: paint_cards()
		guide.Lesson.FIGHT: paint_battle()
	overlay.draw_rect(Rect2(Vector2.ZERO,size),Color("#96714d"),false,1.5)

func line(at: Vector2, caption: String, width: float, tint := MILK, height := 16) -> void:
	overlay.draw_string(ThemeDB.fallback_font,(at+Vector2(-width*.5,height*.36)).round(),caption,HORIZONTAL_ALIGNMENT_CENTER,width,height,tint)

func plate(at: Vector2, caption: String, width: float, selected := false) -> Rect2:
	var box := Rect2(at-Vector2(width*.5,16),Vector2(width,32))
	art.panel(box,Color("#522733") if selected else DARK,7,GOLD if selected else Color("#8e765e"))
	line(at,caption,width-6,GOLD if selected else MILK)
	return box

func inventory_item(at: Vector2, item: String, extent: float, price := 0) -> void:
	var image := Gallery.item(item)
	Gallery.standing(overlay,image,at+Vector2(0,extent*.5),extent)
	line(at+Vector2(0,extent*.5+17),prefs.word(item),208,GOLD)
	if price: line(at+Vector2(0,extent*.5+41),prefs.t("%d 枚棺钱","%d coins")%price,184)

func curtain() -> void:
	overlay.draw_rect(Rect2(Vector2.ZERO,size),Color("#100f1dea"))

func paint_road() -> void:
	var sample: Run = guide.sample
	var road := sample.road
	if guide.waiting!="": return
	match step:
		0,1,9:
			var id := "fork_out" if step==9 else "cabinet"
			var pos := field.project_ground(field.road.site(id))
			if step==0 or step==1:
				areas[0] = Rect2(pos-Vector2(66,110),Vector2(132,155)).merge(field.footprints.get(id,Rect2(pos,Vector2.ZERO)))
				var end := pos+Vector2(0,26)
				art.medallion(end,12,GOLD,1.4)
				art.diamond(end,5,7,GOLD)
			elif field.footprints.has(id): areas[0] = field.footprints[id]
		2:
			curtain()
			var price_label: String = prefs.t("棺钱 %d","Coins %d")%sample.coins
			plate(Vector2(mid.x,29),prefs.word(road.stop_name("cabinet"))+"    ·    "+price_label,335)
			for i in 3:
				var item: String = road.goods.offers[i]
				inventory_item(mid+Vector2((i-1)*minf(220.,size.x*.29),-4),item,minf(125.,size.y*.405),Run.Road.Goods.price(item))
		5:
			curtain()
			plate(Vector2(mid.x,32),prefs.t("地图  ·  ","Map  ·  ")+prefs.word(road.chapter),280)
			var stops := ["cart","watch","gate"]
			# Map the same branches the guided walk follows. Only the reachable
			# section is shown. The labels are offset to keep junctions visible.
			var map_scale := Vector2(size.x*.82/road.limit(),(size.y-114.)/505.)
			var anchor := Vector2(size.x*.07,mid.y+24.)
			for pair in road.trail.segments:
				if pair[0].x>=road.limit(): continue
				var last: Vector2 = pair[1]
				if last.x>road.limit():
					last = pair[0].lerp(last,inverse_lerp(pair[0].x,last.x,road.limit()))
				overlay.draw_line(anchor+pair[0]*map_scale,anchor+last*map_scale,Color("#a38569"),2.2,true)
			var walk: PackedVector2Array = road.trail.route(road.world_point(),road.site("watch"),road.limit())
			var current := anchor+road.world_point()*map_scale
			art.medallion(current,9,GOLD,2.)
			line(current+Vector2(0,28),prefs.t("你","You"),60,GOLD)
			for goal in walk:
				var next := anchor+goal*map_scale
				overlay.draw_line(current,next,Color("#ffcd7f"),3.,true)
				current = next
			for i in stops.size():
				var pt: Vector2 = anchor+road.site(stops[i])*map_scale
				var offset: Vector2 = [Vector2(-68,-37),Vector2(0,37),Vector2(-22,-42)][i]
				var tag := (pt+offset).clamp(Vector2(93,64),size-Vector2(93,24))
				overlay.draw_line(pt,tag,Color("#e8d7ad"),1.2,true)
				art.diamond(pt,6,9,GOLD)
				areas[i] = plate(tag,prefs.word(road.stop_name(stops[i])),174,i==1 or hover==i)
				if i==1: areas[i] = areas[i].expand(pt)
		7,8:
			curtain()
			inventory_item(mid-Vector2(135,14),Run.Chapters.WATCH,minf(140.,size.y*.55))
			var equipped: bool = sample.members.sheriff.gear.skill_item!=""
			line(mid+Vector2(100,-46),prefs.t("警长的行囊","Sheriff’s bag"),260,GOLD,19)
			line(mid+Vector2(100,-10),prefs.t("配饰    0 / 2","Accessories    0 / 2"),260)
			var caption: String = prefs.t("技能道具    空","Skill slot    Empty") if not equipped else prefs.t("此刻归你    5 点","Turn Gift    5 AP")
			var slot := plate(mid+Vector2(100,33),caption,224,equipped or hover==0)
			if step==7: areas[0] = slot.merge(Rect2(mid-Vector2(210,87),Vector2(150,168)))
		10:
			curtain()
			var offers: Array = sample.chapters.offered
			for i in 2:
				var at := mid+Vector2((i-.5)*320.,-24)
				art.diamond(at-Vector2(0,37),8,12,GOLD)
				areas[i] = plate(at,prefs.word(offers[i]),268,hover==i)
			areas[2] = plate(mid+Vector2(0,43),prefs.t("翻回旧章    怯懦 +5","Revisit    Fear +5"),280,hover==2)

func paint_meeting() -> void:
	var sample: Run = guide.sample
	var gate: bool = topic==guide.Lesson.ENCOUNTER and step>=7
	var actor := "guard" if gate else "smuggler"
	var height := minf(size.y*.69,size.x*.24)
	var speaker: String = sample.road.speaker
	Figure.place(stage,"guest",speaker,size*Vector2(.27,.86),height,1.,0.,false,false,0.,0.)
	if gate or sample.road.closed=="":
		Figure.place(stage,"host",actor,size*Vector2(.73,.86),height*1.1,-1.,0.,false,false,0.,0.)
		plate(size*Vector2(.73,.9),prefs.t("岗哨守卫","Watchman") if gate else prefs.t("走私犯","Smuggler"),160)
	plate(size*Vector2(.27,.9),prefs.t("警长","Sheriff") if speaker=="sheriff" else prefs.t("扒手","Pickpocket"),160)
	if sample.road.closed=="":
		var count: int = sample.road.patience.cart
		plate(Vector2(mid.x,29),prefs.t("耐心  %d","Patience  %d")%count,170)
		for i in count: art.diamond(Vector2(mid.x+(i-(count-1)*.5)*18.,55),5,7,GOLD)
	if topic!=guide.Lesson.ENCOUNTER: return
	if step in [3,4,5,6]:
		Gallery.standing(overlay,Gallery.Pixels.icon("cache",52),mid+Vector2(0,69),114)
		if step==5:
			Gallery.standing(overlay,Gallery.item("警徽"),mid+Vector2(0,18),68.)
			areas[0] = plate(mid+Vector2(0,86),prefs.t("出示警徽","Show badge"),145,true).expand(mid-Vector2(0,40))
	if step==2: plate(mid,prefs.t("获得交班暗号","Watchword learned"),200,true)
	if step==6: plate(mid+Vector2(0,77),prefs.word(Run.Road.KEY),195,true)

func paint_cards() -> void:
	curtain()
	var duel: Run.Table = guide.duel
	var header: String = prefs.t("第 %d 轮     ·     手牌 %d     ·     跳过 %d","Round %d     ·     Hand %d     ·     Passes %d")%[duel.round_no,duel.hands[0].size(),duel.passes[0]]
	if step in [3,7]: header = prefs.t("对家的候选道具","Rival’s offer")
	if step==10: header = prefs.t("已盖黑桃印章","Spade Stamp applied")
	if step>=11: header = prefs.t("你赢了     1  比  0","You win     1 – 0")
	plate(Vector2(mid.x,23),header,320)
	var center := mid+Vector2(0,20)
	if step in [2,3,6,7]:
		var own := step in [2,6]
		var items: Array = duel.trays[0] if own else duel.observed_tray(1)
		var pitch := minf(184.,(size.x-16)/4.)
		for i in 4:
			var item: String = items[i]
			var area := Rect2(center+Vector2((i-2.)*pitch+5,-72),Vector2(pitch-10,144))
			if own: areas[i] = area
			art.item_plate(area,item,prefs.word(item),i==hover,false)
	elif step in [4,8]:
		var n: int = duel.hands[0].size()
		var pitch := minf(117.,(size.x-16)/n)
		for i in n:
			var box := Rect2(center+Vector2((i-n*.5)*pitch+5,-81),Vector2(pitch-10,162))
			areas[i] = box
			if hover==i: box.position.y -= 5
			art.playing_card(box,duel.hands[0][i],true,hover==i)
	else:
		var shown := step>=11
		var first: int = duel.last_reveal[0] if shown else duel.revealed_card(0)
		art.playing_card(Rect2(center+Vector2(-132,-84),Vector2(116,168)),first,true,false)
		var rival := Rect2(center+Vector2(16,-84),Vector2(116,168))
		if shown: art.playing_card(rival,duel.last_reveal[1],true,false)
		else: art.card_back(rival)

func paint_battle() -> void:
	var fight: BattleData = guide.combat
	var order := ["scavenger","sheriff","thief","boss"]
	var labels := [prefs.t("拾荒者","Scavenger"),prefs.t("警长","Sheriff"),prefs.t("扒手","Pickpocket"),prefs.t("守卫","Watchman")]
	var x_positions := [.435,.27,.105,.775]
	var height := minf(size.y*.49,size.x*.15)
	var active := fight!=null and fight.phase==BattleData.Phase.ACTIVE
	for i in 4:
		var id: String = order[i]
		var role := "guard" if i==3 else id
		var x: float = size.x*x_positions[i]
		var h := height*(1.36 if i==3 else 1.)
		var target := (step==5 and i==3) or (step==10 and i<2)
		var actor := active and fight.turn==id
		var foot := Vector2(x,size.y-54.-(3.4 if i==3 else (2-i))*size.y*.032)
		if i!=3 or not fight or fight.result!="victory":
			Figure.place(stage,id,role,foot,h,-1. if i==3 else 1.,0.,false,target,0.,0.)
		if target:
			var key := 0 if i!=1 else 1
			areas[key] = Rect2(foot-Vector2(height*.41,h+7),Vector2(height*.82,h+57))
			art.panel(areas[key],Color("#ffdc901e"),7,GOLD,2)
		var stats: Dictionary = fight.units.get(id,{}) if fight else {}
		var hp: int = stats.get("hp",26 if i==3 else 28)
		var guard: int = stats.get("guard",0)
		var position_points := [3,4,5,5]
		var points: int = fight.ap if actor else position_points[i]
		if hp<=0: points = 0
		var tint := GOLD if actor or target else MILK
		var at := foot+Vector2(0,20)
		art.panel(Rect2(at-Vector2(62,17),Vector2(124,47)),DARK,6,GOLD if actor else Color("#836a5e"))
		line(at,labels[i]+"  "+str(hp),115,tint,14)
		if guard>0:
			line(at+Vector2(0,19),prefs.t("盾 %d","Guard %d")%guard,110,Color("#99d4ed"),14)
			for pip in points: art.diamond(foot-Vector2(0,h+11)+Vector2(13*(pip-(points-1)*.5),0),4,6,GOLD)
		else:
			for pip in points: art.diamond(at+Vector2(13*(pip-(points-1)*.5),19),4,6,GOLD if actor else Color("#ae9280"))
	if active:
		var actor_index := order.find(fight.turn)
		var title: String = prefs.t("第 %d 轮    %s    剩 %d 点","Round %d    %s    %d AP")%[fight.round_no,labels[actor_index],fight.ap]
		plate(Vector2(mid.x,24),title,280,true)
	elif fight and fight.result=="victory": plate(Vector2(mid.x,24),prefs.t("守卫已倒下","Watchman defeated"),240,true)

const BattleData = preload("res://core/battle.gd")
