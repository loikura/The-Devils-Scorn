extends Control
## The world view is a second input surface. Each printed object issues an existing
## action through the same validation path as the keyboard controls in the dock.
signal submitted(action: String)
const Gallery = preload("res://gallery.gd")
const Etching = preload("res://table_etching.gd")
const Items = preload("res://core/table_items.gd")
const GOLD := Color("#edc28a")
const IVORY := Color("#e4dfd5")
const BLUE := Color("#84b6bd")
const RED := Color("#c28a78")
const BRASS := Color("#b8915f")
const INK := Color("#1c141d")
const FELT_Y := .555
const END_Y := .972

const Stage = preload("res://paper_stage.gd")
const Ribbon = preload("res://wager_ribbon.gd")
var stage
var game
var combat_group := ""
var target_actions := {}
var hit_areas := {}
var hovered_slot := ""
var hints := {}
var down_slot := ""
var revealing := 1.0
var dragging_prop := false
var ledger
var ribbon
var phase_on_entry := -1
var actions_on_entry := -1
var initial_stock := {}
var initial_offer := []
var initial_passes := []
var lift := {}
var dealing := false
var changing_slots := {}
static var velvet: ImageTexture
@onready var prefs = get_node("/root/Preferences")

class PropButton extends Button:
	var action := ""
	var board_id := 0
	func _get_drag_data(_position: Vector2) -> Variant:
		var preview := Label.new()
		preview.text = text
		set_drag_preview(preview)
		return {"board": board_id, "action": action}

func _ready() -> void:
	if game:
		var room: String = game.road.chapter if game.road else ""
		var in_combat: bool = game.stage == game.Stage.BATTLE
		var train: bool = game.battle.cart_fight if in_combat else (game.stage == game.Stage.CART or game.wager_source == game.Stage.CART)
		if in_combat and game.battle.mirror: room = "镜中"
		var kind := "train" if train else "battle" if in_combat else "encounter"
		var at_bell: bool = game.battle.creature == "watchman" if in_combat else (
			game.stage in [game.Stage.SELECT_FIGHTER,game.Stage.TABLE] and game.wager_source == game.Stage.CHAPEL)
		if at_bell:
			kind = "chapel_pixel" if game.chapel and game.chapel.pixel else "chapel"
		elif game.yard and (game.battle.burial_actor if in_combat else _at_graveside_table()):
			room = "闹鬼公寓" if game.yard.inside else "墓园前庭"
		stage = Stage.acquire(self,room,kind)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(0,154)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(focus_object.bind(""))
	clip_contents = true
	set_process(false)
	if game and game.stage == game.Stage.TABLE:
		ledger = game.table
		phase_on_entry = ledger.phase
		actions_on_entry = game.history.size()
		var initial: Dictionary = ledger.visible()
		initial_stock = initial.bag
		initial_passes = initial.passes
		initial_offer = ledger.trays[0].duplicate()
		var last: String = game.history.back() if actions_on_entry>0 else ""
		var host: Node = get_parent().get_parent() if get_parent().name=="World" else get_parent()
		ribbon = Ribbon.attach(host)
		if last not in ["compare","skip"] and not ribbon.receipt.is_empty(): ribbon.stop()
		match ledger.phase:
			ledger.Phase.DRAFT: dealing = not last.begins_with("take_") and last not in ["scope","purse","glove","coat"]
			ledger.Phase.OBSERVE: dealing = last.begins_with("take_")
			ledger.Phase.PICK:
				dealing = last == "cards"
				# Picking targets on the scales must not redeal the entire hand.
				if last == "flip" or last.begins_with("own_") or last.begins_with("gild_"):
					var old: Array = ribbon.previous
					for i in mini(old.size(),initial.hand.size()):
						if initial.hand[i]!=old[i]: changing_slots[i]=true
			ledger.Phase.COMPARE: dealing = last.begins_with("play_")
		ribbon.previous = initial.hand
		if not dealing and changing_slots.is_empty(): return
		revealing = 0.
		var glint := create_tween()
		glint.tween_method(fade_gilt,0.0,1.0,.39 if dealing else .27)

func _exit_tree() -> void:
	# Main redraws the whole world after a turn, including actions from the dock.
	# Only react to the single accepted action that replaced this specific board.
	if not ledger or not is_instance_valid(ribbon) or not ribbon.is_inside_tree(): return
	if game.history.size()!=actions_on_entry+1: return
	var last: String = game.history.back()
	if phase_on_entry==ledger.Phase.COMPARE and last in ["compare","skip"] and ledger.phase in [ledger.Phase.DRAFT,ledger.Phase.DONE,ledger.Phase.APPEAL]:
		var pair: Array = ledger.last_reveal
		var verdict := "skip"
		if pair.size()==2:
			verdict = "win" if pair[0]>pair[1] else "loss" if pair[0]<pair[1] else "tie"
		var forced: bool = pair.size()==2 and initial_passes != ledger.visible().passes
		ribbon.show_result(pair,verdict,forced,ledger.joke_finisher)
		return
	if phase_on_entry==ledger.Phase.DRAFT and last.begins_with("take_"):
		ribbon.show_item(initial_offer[int(last.get_slice("_",1))],true)
	elif ledger.phase not in [ledger.Phase.APPEAL,ledger.Phase.DONE] and last!="die":
		var remaining: Dictionary = ledger.visible().bag
		for item in initial_stock:
			if remaining.get(item,0) < initial_stock[item]:
				ribbon.show_item(item,false)
				break

func _process(delta: float) -> void:
	var running := false
	for key in lift.keys():
		var target := 1. if key==hovered_slot else 0.
		lift[key] = move_toward(lift[key],target,delta*9.)
		if lift[key]!=target: running = true
		if lift[key]==0.: lift.erase(key)
	queue_redraw()
	set_process(running)

func settle(index: int,count: int) -> float:
	# Stagger is bounded even for the twenty-card finale.
	var t := clampf((revealing-.4*index/maxi(count-1,1))/.6,0.,1.)
	return 1.-pow(1.-t,3.)

func fade_gilt(amount: float) -> void:
	revealing = amount
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data: Variant = get_viewport().gui_get_drag_data()
		dragging_prop = data is Dictionary and data.get("board") == get_instance_id()
		if dragging_prop: queue_redraw()
	elif what == NOTIFICATION_DRAG_END and dragging_prop:
		dragging_prop = false
		queue_redraw()

func set_targets(actions: Dictionary, group: String) -> void:
	combat_group = group
	target_actions.clear()
	if group != "basic" and not group.begins_with("skill"): return
	for action: String in actions:
		if action.begins_with(group+":"):
			target_actions[action.get_slice(":",1)] = action

func slot_at(point: Vector2) -> String:
	for key in hit_areas:
		if hit_areas[key].has_point(point):
			return key
	return ""

func focus_object(slot: String) -> void:
	if hovered_slot == slot: return
	hovered_slot = slot
	if ledger:
		if slot!="": lift[slot] = lift.get(slot,0.)
		set_process(true)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if slot != "" else Control.CURSOR_ARROW
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		focus_object(slot_at(event.position))
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	var slot := slot_at(event.position)
	if event.pressed:
		down_slot = slot
		if not slot.is_empty(): accept_event()
		queue_redraw()
		if game.stage != game.Stage.BATTLE: return
	else:
		var held := down_slot
		down_slot = ""
		queue_redraw()
		if game.stage == game.Stage.BATTLE or held != slot: return
	if not slot.is_empty() and game.can_choose(slot.get_slice("|",0)):
		accept_event()
		submitted.emit(slot.get_slice("|",0))

func _get_tooltip(at: Vector2) -> String:
	var slot := slot_at(at)
	if slot.is_empty(): return ""
	if hints.has(slot): return hints[slot]
	return prefs.word(str(game.options().get(slot.get_slice("|",0),"")))

func board_transform() -> Transform2D:
	var factor := minf(size.y/182.0,size.x/665.0)
	if game and game.stage == game.Stage.CART:
		# Keep compatibility with callers that convert the logical 58..145 drop strip.
		var scale_ := Vector2(factor,size.y*(END_Y-FELT_Y)/87.)
		return Transform2D(0.,scale_,0.,Vector2(0,size.y*FELT_Y-58.*scale_.y))
	return Transform2D(0.,Vector2.ONE*factor,0.,Vector2(0,(size.y-154.*factor)*.56))

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	if game.stage != game.Stage.CART or not data is Dictionary or data.get("board") != get_instance_id(): return false
	var point := board_transform().affine_inverse()*at
	var w := size.x/board_transform().x.x
	var depth := (point.y-58.)/87.
	var inset := w*lerpf(.143,.014,depth)
	return depth>=0. and depth<=1. and point.x>=inset and point.x<=w-inset and game.can_choose(str(data.get("action","")))

func _drop_data(at: Vector2, data: Variant) -> void:
	if _can_drop_data(at,data):
		submitted.emit(str(data.action))

func prop(action: String, caption: String) -> Button:
	var button := PropButton.new()
	button.action = action
	button.board_id = get_instance_id()
	button.text = caption
	button.tooltip_text = "点按使用，或拖到桌面"
	button.pressed.connect(func(): submitted.emit(action))
	return button

func words(x: float, y: float, width: float, value: String, tint := IVORY, font_size := 16) -> void:
	var frame := board_transform()
	var factor := frame.x.x
	var pixels := clampi(roundi(font_size*sqrt(factor)),13,26)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_string(ThemeDB.fallback_font,(frame*Vector2(x,y)).round(),prefs.word(value),HORIZONTAL_ALIGNMENT_CENTER,width*factor,pixels,tint)
	draw_set_transform_matrix(frame)

func _draw() -> void:
	if game == null: return
	hit_areas.clear()
	hints.clear()
	if game.stage == game.Stage.BATTLE:
		preload("res://battle_stage.gd").paint(self)
		return
	var k := minf(size.y/540.,size.x/1080.)
	var art := Etching.new(self,k)
	var extent := size/k
	var rail: bool = game.stage == game.Stage.CART or game.wager_source == game.Stage.CART
	paint_room(rail)
	art.origin()
	paint_desk(art,extent)
	var middle := Vector2(extent.x*.5,extent.y*(FELT_Y+END_Y)*.5)
	match game.stage:
		game.Stage.CART: paint_parley(art,extent,middle)
		game.Stage.SELECT_FIGHTER: paint_seats(art,middle)
		game.Stage.TABLE: paint_hand(art,extent,middle)

func _at_graveside_table() -> bool:
	return game.stage in [game.Stage.SELECT_FIGHTER,game.Stage.TABLE] and game.wager_source == game.Stage.YARD

func paint_room(rail: bool) -> void:
	if stage.in_nave():
		stage.scene(self,8.5,.788,.14)
		preload("res://battle_figure.gd").place(stage,"host","watchman",Vector2(size.x*.5,size.y*.788),size.y*.748,-1.,0.,false,false,0.,0.)
		return
	var who := "smuggler" if rail else ("boss" if game.wager_source == game.Stage.BOSS else "guard")
	if who == "boss" and game.has_finale(): who = game.road.finale
	if _at_graveside_table() and game.yard and game.yard.people.has(game.yard.active):
		who = "yard_" + game.yard.people[game.yard.active]
	stage.scene(self,8.5,.788,.14)
	preload("res://battle_figure.gd").place(stage,"host",who,Vector2(size.x*.5,size.y*.788),size.y*.748,-1.,0.,false,false,0.,0.)

static func felt_texture() -> Texture2D:
	if velvet: return velvet
	# A single cached cloth grain, generated with an independent, constant visual seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7744
	var cloth := Image.create(768,192,false,Image.FORMAT_RGB8)
	for y in cloth.get_height():
		var t := float(y)/cloth.get_height()
		for x in cloth.get_width():
			var u := float(x)/cloth.get_width()
			var weave := rng.randf_range(-.030,.030)
			var value := clampf(1.0-1.4*(u-.5)**2-1.65*(t-.45)**2+weave,0.,1.)
			cloth.set_pixel(x,y,Color(value,value,value))
	velvet = ImageTexture.create_from_image(cloth)
	return velvet

func paint_desk(a: Etching, extent: Vector2) -> void:
	var w := extent.x
	var top := extent.y*FELT_Y
	var bottom := extent.y*END_Y
	var left := w*.143
	var right := w-left
	var rail := PackedVector2Array([Vector2(left-19,top-12),Vector2(right+19,top-12),Vector2(w+20,bottom+20),Vector2(-20,bottom+20)])
	draw_colored_polygon(rail,Color("#22171f"))
	for offset in [0.,4.,10.]:
		a.path([-12,bottom+offset,left-14,top-10+offset,right+14,top-10+offset,w+12,bottom+offset],Color("#875344") if offset==4 else Color("#bc9669"),2 if offset==4 else 1)
	var felt := PackedVector2Array([Vector2(left,top),Vector2(right,top),Vector2(w*.986,bottom),Vector2(w*.014,bottom)])
	var uv := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	var dye := Color("#2f4645") if game.stage != game.Stage.CART else Color("#49313c")
	draw_colored_polygon(felt,dye,uv,felt_texture())
	if dragging_prop:
		draw_colored_polygon(felt,Color("#e6b4582a"))
		var edge := felt.duplicate()
		edge.append(edge[0])
		draw_polyline(edge,GOLD,3.0,true)
	for pad in [0.,6.,10.]:
		var line := PackedVector2Array([Vector2(left+pad,top+pad),Vector2(right-pad,top+pad),Vector2(w*.986-pad*2,bottom-pad),Vector2(w*.014+pad*2,bottom-pad)])
		line.append(line[0])
		draw_polyline(line,BRASS if pad==0 else Color("#bc996877"),1.4 if pad==6 else .8,true)
	for sign in [-1,1]:
		var x: float = w*.5+sign*w*.342
		var c := Vector2(x,(top+bottom)*.5)
		a.origin(c)
		var etch := Color("#c6a27577")
		for r in [39,44]: a.medallion(Vector2.ZERO,r,etch)
		for i in 24:
			var d := Vector2.from_angle(i*PI/12.)
			draw_line(d*44,d*(51 if i%3==0 else 47),etch,1,true)
		for y in [-1,1]:
			a.diamond(Vector2(0,68*y),4,9,etch)
			a.diamond(Vector2(0,27*y),3,6,etch)
		if game.stage==game.Stage.TABLE:
			a.bat(Vector2.ZERO,29,Color("#deaf797f"))
		else:
			a.eye(Vector2.ZERO,28,etch)
		a.origin()
		for y in [top+15,bottom-15]:
			a.diamond(Vector2(x,y),7,3,BRASS)
	draw_line(Vector2(0,bottom+7),Vector2(w,bottom+7),Color("#72463b"),3,true)

func nameplate(a: Etching, c: Vector2, label: String, width: float, hot := false) -> void:
	var half := width*.5
	a.origin(c)
	var bronze := GOLD if hot else BRASS
	for side in [-1,1]:
		a.diamond(Vector2((half-13)*side,0),14,12,bronze)
	a.panel(Rect2(-half+7,-20,width-14,40),Color("#843042") if hot else Color("#211722f7"),16,bronze,2)
	a.panel(Rect2(-half+11,-16,width-22,32),Color.TRANSPARENT,12,Color("#e3b46a6a"))
	for sign in [-1,1]: a.diamond(Vector2(sign*(half-15),0),3,5,bronze)
	a.text(Vector2.ZERO,label,width-48,18,GOLD if hot else IVORY)
	a.origin()

func action_plate(a: Etching,c: Vector2,key: String,label: String,width := 158.) -> void:
	if not game.can_choose(key): return
	var offset := 2. if down_slot==key else -.1-3.*float(lift.get(key,0.))
	nameplate(a,c+Vector2(0,offset),label,width,hovered_slot==key)
	hit_areas[key] = Rect2((c-Vector2(width*.5,20))*a.k,Vector2(width,40)*a.k)

func paint_parley(a: Etching,extent: Vector2,c: Vector2) -> void:
	var road = game.road
	var patience := int(road.patience.get("cart",0))
	var maximum: int = road.initial_patience(game,"cart")
	nameplate(a,Vector2(129,42),prefs.t("耐心  %d / %d","Patience  %d / %d")%[patience,maximum],214)
	nameplate(a,Vector2(extent.x-119,42),prefs.t("金币  %d","Gold  %d")%game.coins,190)
	if road.refuses():
		nameplate(a,c,prefs.t("已收桌","Table closed"),216)
		return
	if road.tab == "meet":
		a.eye(c-Vector2(0,22),42,BRASS)
		if prefs.language == "zh":
			draw_string(Gallery.display_font(),c+Vector2(-220,48),"走私犯",HORIZONTAL_ALIGNMENT_CENTER,440,39,GOLD)
		else:
			a.text(c+Vector2(0,30),"Smuggler",440,26,GOLD)
		return
	var goods: Array = road.stock if road.tab=="trade" else []
	if road.tab == "talk":
		goods.append("地图" if road.distracted else "账本")
		if road.distracted and game.Road.KEY in road.stock: goods.append("桌角钥匙")
		if road.invited: goods.append("宴杯")
	# Goods are sold as one crate. Individual labels are intentionally inert.
	paint_items(a,c-Vector2(0,15) if road.tab=="trade" else c,goods)
	if road.tab=="trade" and game.can_choose("buy"):
		var paid: bool = game.Curses.has(game.members[road.speaker],"色欲")
		var price: String = prefs.t("取走整箱","Take crate") if paid else prefs.t("整箱买下  ·  %d 金","Buy crate  ·  %d gold")%road.price(game)
		action_plate(a,c+Vector2(0,83),"buy",price,232)
	elif road.tab == "trade" and goods.size()>=2:
		a.text(c+Vector2(0,80),prefs.t("整箱 %d 金  ·  金币不足","Crate costs %d gold  ·  Not enough gold")%road.price(game),460,16,GOLD)

func paint_seats(a: Etching, c: Vector2) -> void:
	var actions: Dictionary = game.options()
	var step := minf(192.,770./maxi(1,actions.size()))
	var index := 0
	a.text(c-Vector2(0,46),prefs.t("选择入座者","Take a seat"),360,20,GOLD)
	for id in actions:
		if game.members.has(id):
			var at := c+Vector2((index-(actions.size()-1)*.5)*step,9)
			action_plate(a,at,id,prefs.word(game.members[id].name),step-7)
			index+=1

func paint_items(a: Etching,c: Vector2,goods: Array,ours := false,sighted: Array = []) -> void:
	var step := minf(196.,size.x/a.k*.64/maxi(1,goods.size()))
	for i in goods.size():
		var key := "take_%d"%i
		var picked: bool = ours and game.table.first_choices[0]==i
		var hot := ours and not picked and hovered_slot==key
		var card := Rect2(c+Vector2((i-goods.size()*.5)*step+8,-71),Vector2(step-16,140))
		if ours and not picked: hit_areas[key] = Rect2(card.position*a.k,card.size*a.k).grow_side(SIDE_TOP,12.*a.k*float(lift.get(key,0.)))
		var name_: String = goods[i]
		if ours:
			hints[key] = prefs.word(name_)+"\n"+Etching.item_hint(name_,prefs)
		var t := settle(i,goods.size())
		var hover := float(lift.get(key,0.)) if ours else 0.
		var tilt := (i-1.5)*.06*(1.-t)
		var rise := -11.*hover if down_slot!=key else 3.
		var zoom := .965 if down_slot==key else .94+.06*t+.025*hover
		a.present(card.get_center(),Vector2((c.x-card.get_center().x)*.17*(1.-t),rise+(1.-t)*34.),tilt,zoom,zoom)
		a.panel(Rect2(card.position+Vector2(1,4),card.size),Color("#0c091362"),9)
		a.item_plate(card,name_,prefs.word(name_),hot,picked or name_ in sighted)
		if ours and t<1.:
			a.diamond(card.position+Vector2(12+t*(card.size.x-24),5),3,7,Color(GOLD,sin(t*PI)))
		if hot: a.flourish(card.get_center(),78.,hover)
		a.reset()
	if ours and hovered_slot.begins_with("take_"):
		var index := int(hovered_slot.get_slice("_",1))
		var detail: String = Etching.item_hint(goods[index],prefs)
		if not detail.is_empty():
			a.text(c+Vector2(0,87),prefs.word(detail),size.x/a.k*.71,17,Etching.PAPER)

func paint_hand(a: Etching,extent: Vector2,c: Vector2) -> void:
	var table = game.table
	var public_state: Dictionary = table.visible()
	var choices: Dictionary = table.options()
	var round_label: String = prefs.t("第 %d 轮  /  %d 轮","Round %d  /  %d")%[public_state.round,public_state.limit]
	nameplate(a,Vector2(126,42),round_label,212)
	var score: String = prefs.t("%d  比  %d   ·   抢 %d 胜","%d – %d   ·   First to %d")%[public_state.scores[0],public_state.scores[1],public_state.goal]
	nameplate(a,Vector2(extent.x-140,42),score,240)
	if public_state.goal>1:
		for side in 2:
			for i in public_state.goal:
				var pos := Vector2(extent.x-140+(side*2-1)*(29+i*20),63.)
				draw_circle(pos,8.,INK,true,-1,true)
				a.medallion(pos,7.,GOLD)
				if i<public_state.scores[side]:
					a.diamond(pos,4.5,6.,Color("#91e6d7") if side==0 else Color("#ff858c"))
	match table.phase:
		table.Phase.DRAFT:
			paint_items(a,c,table.trays[0],true)
		table.Phase.OBSERVE:
			if public_state.opponent_tray.is_empty():
				for i in 4:
					var pos := c+Vector2((i-1.5)*98-38,-73)
					a.card_back(Rect2(pos,Vector2(76,106)))
				var watched: String = public_state.observed_pick
				a.text(c+Vector2(0,53),prefs.word(watched) if not watched.is_empty() else prefs.t("对方已遮住道具","The tray is covered"),640,18,GOLD)
			else:
				paint_items(a,c-Vector2(0,15),public_state.opponent_tray,false,public_state.observed_picks)
			action_plate(a,c+Vector2(0,80),"cards",prefs.t("出牌","Play a card"),190)
		table.Phase.PICK:
			paint_choices(a,c,public_state,choices)
		table.Phase.COMPARE:
			if public_state.targeting == Items.DREAM:
				paint_dream(a,c,choices)
				return
			var left := Rect2(c+Vector2(-125,-78),Vector2(106,150))
			var right := Rect2(c+Vector2(19,-78),left.size)
			var progress := settle(0,1)
			a.present(left.get_center(),Vector2(-38,35)*(1.-progress),-.16*(1.-progress))
			a.playing_card(left,public_state.selected_card,true,public_state.playing_joke)
			if public_state.playing_joke: joke_badge(a,left)
			a.present(right.get_center(),Vector2(42,-54)*(1.-progress),.21*(1.-progress))
			if public_state.forecast.is_empty(): a.card_back(right)
			else: a.playing_card(right,public_state.forecast.card,true,true)
			a.reset()
			if revealing<1:
				var p := Vector2(right.position.x+10+revealing*(right.size.x-20),right.position.y+9)
				a.diamond(p,4,9,Color(GOLD,sin(revealing*PI)))
			if choices.has("dream"):
				action_plate(a,c+Vector2(254,55),"dream",prefs.word(choices.dream),194)
				hints.dream = prefs.word(Items.SHORT[Items.DREAM])
			elif public_state.dream_used:
				a.text(c+Vector2(254,55),prefs.t("梦境已换牌","Dream exchanged"),194,17,GOLD)
			if choices.has("skip"):
				action_plate(a,c-Vector2(254,0),"skip",prefs.t("跳过  ·  余 %d","Pass  ·  %d left")%public_state.passes[0],194)
			action_plate(a,c+Vector2(254,0),"compare",prefs.t("接受比较","Reveal cards"),194)
		table.Phase.APPEAL:
			a.text(c-Vector2(0,54),prefs.t("掷出 6 重开，失手则数值惩罚增加 20%","Roll a 6 to restart. Otherwise numeric penalties increase by 20%."),660,19,GOLD)
			action_plate(a,c-Vector2(130,-10),"accept",prefs.t("接受代价","Accept loss"),218)
			action_plate(a,c+Vector2(130,10),"die",prefs.t("掷骰申诉","Roll to appeal"),218)

func joke_badge(a: Etching, rect: Rect2) -> void:
	var w := minf(29.,rect.size.x*.48)
	var at := rect.get_center()-Vector2(0,rect.size.y*.49)
	draw_circle(at,w*.55,Etching.DARK)
	a.medallion(at,w*.55,Etching.GOLD)
	draw_texture_rect(Gallery.item(Items.JOKE),Rect2(at-Vector2.ONE*w*.5,Vector2.ONE*w),false)

func paint_dream(a: Etching, c: Vector2, choices: Dictionary) -> void:
	var count := choices.size()-1
	var columns := ceili(count*.5) if count>10 else count
	var step := minf(91.,790./columns)
	var span := Vector2(step-8.,minf(step*1.4,83. if count>10 else 128.))
	var shelf := size.y/a.k*FELT_Y-46.
	action_plate(a,Vector2(c.x-301,shelf),"cancel",prefs.t("取消","Cancel"),148)
	nameplate(a,Vector2(c.x,shelf),prefs.t("选一张暗牌，换下对方的出牌","Pick their replacement face-down"),404)
	for i in count:
		var action := "swap_%d"%i
		var row := 0. if count<=10 else (-47. if i<columns else 47.)
		var pos := c+Vector2((i%columns-(columns-1)*.5)*step,row)
		var rect := Rect2(pos-span*.5,span)
		var hover := float(lift.get(action,0.))
		hit_areas[action] = Rect2(rect.position*a.k,span*a.k).grow_side(SIDE_TOP,a.k*hover*6.)
		rect.position.y += 2. if down_slot==action else -6.*hover
		a.card_back(rect,hovered_slot==action)
		hints[action] = prefs.t("选择第 %d 张暗牌","Choose hidden card %d") % (i+1)

func paint_choices(a: Etching,c: Vector2,state: Dictionary,choices: Dictionary) -> void:
	var hand: Array = state.hand
	# Mirror targeting controls beside the dealer so the user need not scroll
	# through up to forty keyboard alternatives to commit or cancel a scale.
	var shelf := size.y/a.k*FELT_Y-46.
	if choices.has("joke"):
		action_plate(a,Vector2(c.x-267,shelf),"joke",prefs.word(Items.JOKE),184)
		hints.joke = prefs.word(Items.SHORT[Items.JOKE])
	if choices.has("weeping"):
		action_plate(a,Vector2(c.x+267,shelf),"weeping",prefs.word(Items.WEEPING),184)
		hints.weeping = prefs.word(Items.SHORT[Items.WEEPING])
	if state.targeting == Items.JOKE:
		nameplate(a,Vector2(c.x,shelf),prefs.t("标记一张牌，赢一轮即赢整场","Mark a card to win it all"),363)
	elif state.targeting == Items.WEEPING:
		nameplate(a,Vector2(c.x,shelf),prefs.t("选择一张手牌变成梅花 A","Turn a card into the ace of clubs"),363)
	if choices.has("cancel"):
		action_plate(a,Vector2(c.x-267,shelf),"cancel",prefs.t("取消","Cancel"),148)
	if choices.has("flip"):
		action_plate(a,Vector2(c.x+267,shelf),"flip",prefs.t("确认翻转","Confirm flip"),162)
	var backs := 0
	while choices.has("back_%d"%backs): backs+=1
	var split := backs>0
	var limit := minf(868.,size.x/a.k*.74)
	# In reversal mode the entire opposing row is selectable by its back alone.
	# Otherwise a large hand can take both rows in the original left-to-right order.
	var wrap: bool = not split and hand.size()>12 and state.targeting!=Items.LEFT_HAND
	var columns := ceili(hand.size()*.5) if wrap else maxi(hand.size(),1)
	var step := minf(121.,limit/columns)
	if split or wrap: step=minf(70.,step)
	var dimensions := Vector2(step-6,minf((step-6)*1.41,81 if split or wrap else 161))
	var prefix := 0
	if hovered_slot.begins_with("gild_"):
		prefix = int(hovered_slot.get_slice("|",0).trim_prefix("gild_"))
	for i in hand.size():
		var face := int(hand[i])
		var action: String = game.table.slot_action(i)
		if choices.has("own_%d"%i): action="own_%d"%i
		if choices.has("gild_%d"%(i+1)): action="gild_%d"%(i+1)
		var slot := action+"|"+str(i)
		var legal: bool = choices.has(action) and not (action.begins_with("play_") and state.forced_prefix>0 and i>0)
		var row_y := 46. if split else 0.
		if wrap: row_y = -47. if i<columns else 47.
		var center := c+Vector2((i%columns-(columns-1)*.5)*step,row_y)
		var chosen: bool = i<prefix or (split and choices.get(action,"").begins_with("✓"))
		var rect := Rect2(center-dimensions*.5,dimensions)
		var lit := hovered_slot==slot or chosen
		var hover := maxf(float(lift.get(slot,0.)),1. if chosen else 0.)
		if legal: hit_areas[slot]=Rect2(rect.position*a.k,rect.size*a.k).grow_side(SIDE_TOP,a.k*hover*(5. if wrap or split else 13.))
		var t := settle(i,hand.size()) if dealing or changing_slots.has(i) else 1.
		var bend := ((center.x-c.x)/limit)*(.12 if not wrap and not split else 0.)
		var offset := Vector2(0,-hover*(5. if wrap or split else 13.))
		var zoom := 1.+hover*.028
		if down_slot==slot:
			offset.y = 3.
			zoom = .955
		if dealing: offset += (Vector2(c.x,c.y+35.)-center)*.60*(1.-t)
		var flip := maxf(.032,absf(cos(t*PI)))
		a.present(center,offset,bend*(1.-hover),flip*zoom,zoom)
		a.panel(Rect2(rect.position+Vector2(1,4),rect.size),Color("#10091666"),6)
		if t<.5: a.card_back(rect)
		else: a.playing_card(rect,face,legal,lit)
		if state.joke_slot == i:
			joke_badge(a,rect)
			hints[slot] = prefs.word(Items.SHORT[Items.JOKE])
		if changing_slots.has(i): a.flourish(center,dimensions.y*.5,t)
		if chosen: a.diamond(rect.get_center()+Vector2(0,rect.size.y*.5-4),5,6,Etching.RUBY)
		a.reset()
	if split:
		var pitch := minf(57.,limit/backs)
		var card_size := Vector2(pitch-5,minf(72.,pitch*1.36))
		for i in backs:
			var action := "back_%d"%i
			var pos := c+Vector2((i-(backs-1)*.5)*pitch,-47)
			var rect := Rect2(pos-card_size*.5,card_size)
			var chosen: bool = choices[action].begins_with("✓")
			hit_areas[action] = Rect2(rect.position*a.k,rect.size*a.k).grow_side(SIDE_TOP,a.k*5.*float(lift.get(action,0.)))
			rect.position.y+=2. if down_slot==action else -5.*maxf(1. if chosen else 0.,float(lift.get(action,0.)))
			a.card_back(rect,chosen or hovered_slot==action)
			if chosen: a.diamond(rect.get_center(),5,8,Etching.GOLD)
