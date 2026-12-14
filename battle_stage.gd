extends RefCounted
## Drawn by EncounterView. Only the run supplies valid commands and resolves turns.
const Gallery = preload("res://gallery.gd")
const Figure = preload("res://battle_figure.gd")
const Motion = preload("res://battle_motion.gd")
const InkFX = preload("res://battle_ink.gd")
const FinalFrame = preload("res://battle_epilogue.gd")
const Foley = preload("res://night_foley.gd")
const District = preload("res://battle_district.gd")
const Chapters = preload("res://core/chapters.gd")
const INK := Color("#17141c")
const PAPER := Color("#f4e6cd")
const BRASS := Color("#e8bb77")
const ALLY := Color("#84d4c8")
const FOE := Color("#ed8776")
const FOCUS := Color("#ffd595")
const SHIELD := Color("#a2cdee")
static var shadow: GradientTexture2D

static func paint(board) -> void:
	var b = board.game.battle
	if not b: return
	var prefs = board.get_node("/root/Preferences")
	var size: Vector2 = board.size
	var active: bool = b.phase == b.Phase.ACTIVE
	if active and not board.has_meta("reel"): refresh_beat(board,b)
	var clip:Dictionary=board.get_meta("reel",{})
	var frame:=Motion.pulse(clip)
	backdrop(board,size,b.cart_fight,frame)
	var marks:Dictionary={}
	var previous:Dictionary=clip.get("old_poses",{})
	var elapsed:=float(clip.get("clock",0.))
	var align:=1.
	if not clip.is_empty() and elapsed<clip.length:
		var begin:=float(clip.get("slide",.093))
		align=smoothstep(begin,begin+.19,elapsed)
		for id in clip.fell:
			if not previous.has(id):continue
			var ghost:Dictionary=previous[id]
			var end:=smoothstep(clip.fell[id],clip.fell[id]+.169,elapsed)
			marks[id]=ghost
			if end>=1.:continue
			var facing:=1. if ghost.side==0 else -1.
			var point:Vector2=ghost.foot-Vector2(31.*facing*end,26.*sin(PI*end))
			Figure.place(board.stage,id,ghost.art,point,ghost.height*(1.-end),facing,facing*end*.79,ghost.chief,false,1.-end,0.)
	var rows := [b.living(0), b.living(1)] if b.phase != b.Phase.SETUP else preview_lines(b)
	var sweep: bool = active and sweeps_field(board, b)
	var friendly_fire := false
	var cells := formation_layout(b,rows,size)
	for side in 2:
		var row: Array = rows[side]
		for i in row.size():
			var id: String = row[i]
			var cell:Dictionary=cells[id]
			var plate_width:float=cell.plate
			var foot := Vector2(roundf(cell.x),roundf(cell.y))
			if align<1. and previous.has(id): foot=Vector2(previous[id].foot).lerp(foot,align)
			var action := str(board.target_actions.get(id, board.target_actions.get("all","") if side == 1 else ""))
			var hit_key := action + "|" + id
			var eligible := active and action != ""
			var highlight: bool = eligible and (board.hovered_slot == hit_key or (action.ends_with(":all") and board.hovered_slot.begins_with(action+"|")))
			var acting: bool = active and id == b.turn
			var art_id := actor_key(b, id)
			var title := unit_name(b, id, prefs)
			var height:float=cell.height
			var width:float=cell.width
			if eligible:
				var radius := width*.485
				board.hit_areas[hit_key] = Rect2(foot.x-radius, foot.y-height, radius*2., height+80.).intersection(Rect2(Vector2.ZERO,size))
			var current: Dictionary = b.units.get(id, {})
			var aura := ALLY if side == 0 else FOE
			shadow_ring(board, foot, plate_width, acting, eligible, highlight, aura)
			var shade := FOCUS if acting else (aura if highlight else PAPER)
			marks[id]=paint_actor(board,id,art_id,foot,Vector2(width,height),side,cell.chief,highlight,frame)
			var panel := foot + Vector2(0, 28)
			if current.is_empty():
				caption(board, panel, title, plate_width, 19, shade)
				diamonds(board, panel+Vector2(0,24), b.position_ap(i,row.size()), b.position_ap(i,row.size()), aura)
			else:
				vitals(board, prefs, panel, current, title, plate_width, shade, aura,cell.chief)
				var states := statuses(prefs,b,id,current)
				var risk: bool = sweep and side == 0 and not acting and not b.afflicted(id,"嫉妒") and not b.roster.get(id,{}).get("envy_pact",false)
				if risk:
					friendly_fire = true
					states = prefs.t("友伤风险","Friendly fire") + (" · "+states if states != "" else "")
				if not states.is_empty():
					caption(board, foot - Vector2(0, height+11), states, plate_width+6, 15, FOE if risk else FOCUS)
	if active:
		var snap:Dictionary=board.get_parent().get_meta("battle_snapshot",{})
		snap.poses=marks
		InkFX.draw(board,clip,frame,marks,prefs,board.stage.mono)
	header(board, b, prefs, size, active, sweep, friendly_fire)

static func commanding(b) -> bool:
	# "boss" is also the slot used by an ordinary passenger or sentry.
	if b.burial_actor:return b.creature=="digger"
	return not b.mirror and not b.cart_fight and not b.gate_fight and b.creature not in ["imp","toll"]

static func formation_layout(b, rows:Array, size:Vector2) -> Dictionary:
	# Separate the two blocking lines so losing an escort doesn't drag the
	# opposing party across the stage. A pulled chief keeps its wider slot.
	var cells:={}
	var field := minf(size.x,size.y*2.38)
	var base := size.y-89.
	var rise := minf(maxf(0.,base-145.)*.32,field*.055)
	for side in 2:
		var allies := side==0
		var ranks:Array=rows[side]
		var big := not allies and commanding(b) and "boss" in ranks
		var scale_ := 1.80 if big else 1.
		var unit := minf(field*(.132 if allies else .117),field*.46/(ranks.size()+scale_-.99))
		var midpoint := size.x*.5+field*(-.243 if allies else .244)
		if b.creature=="watchman" and allies and ranks.size()==3:
			# Shoulder room at the west pillar, including a full hit recoil.
			unit=minf(unit,size.y*.258)
			midpoint=maxf(midpoint,size.x*.5-size.y*.495)
		if ranks.size()==1:
			midpoint=size.x*.5+field*(-.224 if allies else .218)
			unit=field*.149
		var dir := -1. if allies else 1.
		var edge := midpoint-dir*unit*(ranks.size()+scale_-1.)*.5
		for i in ranks.size():
			var slot:String=ranks[i]
			var chief := big and slot=="boss"
			var width := unit*(scale_ if chief else 1.)
			var x := edge+dir*width*.5
			edge+=dir*width
			var y := base-rise*(ranks.size()-1-i)*.267 if allies else base-rise*(1.-.244*(ranks.size()-1-i))
			var art := actor_key(b,slot)
			var escort := art in Figure.RETINUE
			var factor := .304 if allies or b.mirror else .375
			if chief: factor=.636 if b.finale!="" or art=="watchman" else .557
			elif art=="imp": factor=.263
			elif escort: factor=.249 if slot=="guard" else .211
			var room := maxf(12.,y-83.)
			var breadth:=width*(.952 if chief else .86)
			if escort: breadth=width*(.835 if slot=="guard" else .728)
			var height:=minf(minf(size.y*factor,room),breadth/Figure.aspect(art))
			if allies or b.mirror: height=minf(height,field*.131)
			var plate:=minf(maxf(width-9.,10.),257. if chief else 159.)
			cells[slot]={"x":x,"y":y,"width":width,"plate":plate,"height":height,"chief":chief}
	return cells

static func backdrop(board,size:Vector2,train:bool,frame:Dictionary) -> void:
	var punch:float=frame.focus*.064
	var span:float=(11.8 if train else 13.5)*(1.-punch)
	var pitch:float=.246-.297*punch
	# Leave all feet on the terrace, in front of the back rail.
	var nearest:=size.y-89.
	var rise:=minf(maxf(0.,nearest-145.)*.32,minf(size.x,size.y*2.38)*.055)
	board.stage.scene(board,span,(nearest-rise)/size.y,pitch)
	if shadow == null:
		var colors := Gradient.new()
		colors.offsets = PackedFloat32Array([0,.18,.36,.62,.82,1])
		colors.colors = PackedColorArray([Color("#0a0911ec"),Color("#100e1a48"),Color("#110f1d22"),Color("#140f1b27"),Color("#0c0a145a"),Color("#0c0913f2")])
		shadow = GradientTexture2D.new()
		shadow.gradient = colors
		shadow.width = 2
		shadow.height = 256
		shadow.fill_to = Vector2.DOWN
	board.draw_texture_rect(shadow,Rect2(Vector2.ZERO,size),false)
	if frame.focus>.01:
		var a:float=frame.focus
		board.draw_rect(Rect2(Vector2.ZERO,size),Color(.09,.035,.07,.082*a))
		for sign_:float in [-1.,1.]:
			for i in 9:
				var corner:=Vector2(size.x*(.5+.5*sign_),size.y*(.191+.069*i))
				var length:=size.x*(.022+.057*absf(sin(i*4.087)))
				var end:=corner+Vector2(-length*sign_,(.51*size.y-corner.y)*.171)*a
				InkFX.dart(board,corner,end,2.3*a,Color(PAPER,.164*a))

static func preview_lines(b) -> Array:
	var allies: Array = b.formation if not b.formation.is_empty() else b.formations().front()
	var foes := ["boss"]
	if b.mirror:
		foes = allies.map(func(id): return "mirror_"+id)
	elif not (b.cart_fight or b.gate_fight or b.trial or b.merchant != "" or b.creature != ""):
		foes = ["guard","boss"] if b.witness else ["guard","archer","boss"]
	return [allies,foes]

static func actor_key(b, id: String) -> String:
	if id in ["guard","archer"] and b.Finale.ENTOURAGE.has(b.finale): return b.Finale.ENTOURAGE[b.finale][0]
	if id == "boss":
		if not b.finale.is_empty(): return b.finale
		if b.burial_actor:return "yard_"+b.creature
		if b.cart_fight: return "smuggler"
		if b.gate_fight: return "guard"
		if b.creature=="bell_warden" and b.flight and b.flight.chapter_guardian!="":
			return District.GARB.get(Chapters.GUARDIANS.find_key(b.flight.chapter_guardian),"boss")
		if b.creature=="toll": return "archer"
		if b.creature != "": return b.creature
		if b.merchant != "": return b.merchant
		if b.trial: return "judge"
	return id.trim_prefix("mirror_")

static func unit_name(b, id: String, prefs) -> String:
	if id=="boss" and b.creature=="bell_warden" and b.flight and b.flight.chapter_guardian!="":
		return prefs.word(b.flight.chapter_guardian)
	if id in ["guard","archer"] and b.Finale.ENTOURAGE.has(b.finale):
		var names: Array = b.Finale.ENTOURAGE[b.finale]
		var index := 1 if id=="guard" else 2
		return prefs.t(names[index],names[index+2])
	var original := id.trim_prefix("mirror_")
	if b.roster.has(original):
		var name: String = prefs.word(b.roster[original].name)
		return prefs.t("镜中","Echo · ")+name if id != original else name
	if b.units.has(id): return prefs.word(b.units[id].name)
	if id == "guard": return prefs.t("持盾侍卫","Shield Guard")
	if id == "archer": return prefs.t("提灯弩手","Lamplighter")
	if not b.finale.is_empty(): return prefs.word(b.finale)
	if b.cart_fight: return prefs.t("走私犯","Smuggler")
	if b.gate_fight: return prefs.t("岗哨守卫","Sentry")
	if b.trial: return prefs.t("先判官","Magistrate")
	if b.merchant == "dealer": return prefs.t("奸商","Dealer")
	if b.merchant == "pawn": return prefs.t("当铺掌柜","Pawnbroker")
	if b.creature != "": return prefs.word(b.Creatures.ENEMIES[b.creature][0])
	return prefs.t("守门首领","Gatekeeper")

static func caption(board, at: Vector2, text: String, span: float, pixels: int, tint: Color, brush := false) -> void:
	var font: Font = Gallery.display_font() if brush else ThemeDB.fallback_font
	var text_size := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels)
	if text_size.x > span: pixels = maxi(11,floori(pixels*span/text_size.x))
	var origin := (at+Vector2(-span*.5, (font.get_ascent(pixels)-font.get_descent(pixels))*.5)).round()
	board.draw_string_outline(font,origin,text,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,4,Color(.04,.03,.07,.88*tint.a))
	board.draw_string(font,origin,text,HORIZONTAL_ALIGNMENT_CENTER,span,pixels,tint)

static func jewel(board, at: Vector2, radius: float, color: Color) -> void:
	var dx := Vector2(radius,0)
	var dy := Vector2(0,radius*1.25)
	board.draw_colored_polygon(PackedVector2Array([at-dx,at-dy,at+dx,at+dy]),color)

static func diamonds(board, at: Vector2, remaining: int, total: int, tint: Color) -> void:
	total = maxi(remaining,total)
	for i in total:
		var center := at+Vector2((i-(total-1)*.5)*18,0)
		jewel(board,center,7.1,INK)
		jewel(board,center,5.9,tint)
		if i >= remaining: jewel(board,center,4.2,INK)

static func sweeps_field(board,b) -> bool:
	# Splash changes the victims, not the legal click targets for the move.
	if board.target_actions.is_empty() or b.units[b.turn].get("role",b.turn) != "plague": return false
	var group: String = board.combat_group
	if group == "basic": return true
	if not group.begins_with("skill"): return false
	if not b.modern: return true
	var skill: String = b.Skills.names(b.units[b.turn])[int(group.right(1))]
	return skill in b.Skills.OFFENSIVE and skill != "全力石击"

static func header(board,b,prefs,size: Vector2,active: bool,sweep: bool,friendly_fire: bool) -> void:
	var center := Vector2(size.x*.5,32)
	var text: String = prefs.t("排兵布阵","Formation")
	if active: text = prefs.t("第 %d 轮","Round %d")%b.round_no
	var span := minf(size.x*.22,232.)
	for side in [-1,1]:
		var tip := center + Vector2(side*span*.41,0)
		board.draw_line(tip,tip+Vector2(side*span*.6,0),Color("#b79260"),1.,true)
		jewel(board,tip,4.,BRASS)
	caption(board,center,text,span*.8,31,FOCUS,true)
	if not active: return
	var u: Dictionary = b.units[b.turn]
	var leader := Vector2(115,27)
	caption(board,leader,unit_name(b,b.turn,prefs)+prefs.t("  ·  行动","  ·  Acting"),214.,19,FOCUS)
	diamonds(board,leader+Vector2(0,26),b.ap,u.max_ap,FOCUS)
	for id in b.queue:
		var next: Dictionary = b.units[id]
		if next.hp <= 0: continue
		var hue := ALLY if next.side == 0 else FOE
		caption(board,Vector2(size.x-137,28),prefs.t("下一位  ·  ","Next  ·  ")+unit_name(b,id,prefs),243.,17,hue)
		break
	var hint := target_hint(board,b,prefs,sweep,friendly_fire)
	if b.creature=="watchman" and hint=="":
		# Guard can already be spent in the resolved journal while its
		# rebound is still on screen. Hold the next forecast until then.
		var reel:Dictionary=board.get_meta("reel",{})
		if not reel.is_empty() and reel.clock<reel.length:
			for shot in reel.shots:
				if shot.has("toll"): return
	if hint == "": hint = hazard(b,prefs)
	if hint != "": caption(board,center+Vector2(0,33),hint,size.x*.48,16,PAPER)

static func target_hint(board,b,prefs,sweep: bool,friendly_fire: bool) -> String:
	var slot: String = board.hovered_slot
	if not board.hit_areas.has(slot):
		if not sweep: return ""
		var alert := hazard(b,prefs)
		if alert != "":
			return alert + (prefs.t("  ·  当心友伤","  ·  Friendly fire") if friendly_fire else "")
	var id := slot.get_slice("|",1)
	var key: String = board.combat_group if sweep else slot.get_slice(":",0)
	var move: String = prefs.t("普攻","Attack")
	var cost := 1
	if key.begins_with("skill") and b.modern:
		var skill: String = b.Skills.names(b.units[b.turn])[int(key.right(1))]
		move = prefs.word(skill)
		cost = b.Skills.DATA[skill][0]
		if skill == "全力石击" and b._ally_ahead() != "":
			var risk: int = b.STONE_MISFIRE_PERCENT + (b.Curses.ENVY_STRAY_PERCENT if b.afflicted(b.turn,"嫉妒") else 0)
			var friend := unit_name(b,b._ally_ahead(),prefs)
			return move + prefs.t("  ·  %d%% 可能误中%s","  ·  %d%% risk to %s")%[risk,friend]
	elif key != "basic" and not sweep:
		return ""
	if sweep:
		var warning: String = prefs.t("波及全场  ·  当心误伤同伴","All foes  ·  Friendly fire") if friendly_fire else prefs.t("波及所有敌人","All foes")
		if not b.modern and key != "basic": return warning
		return prefs.t("%s  ·  %d 点  ·  ","%s  ·  %d AP  ·  ")%[move,cost] + warning
	var victim := unit_name(b,id,prefs)
	if slot.contains(":all|"): victim = prefs.t("全体","All")
	return prefs.t("%s  →  %s   ·   %d 点","%s  →  %s   ·   %d AP")%[move,victim,cost]

static func hazard(b, prefs) -> String:
	if b.burial_actor:
		match b.creature:
			"digger":
				if b.round_no%2==1:return "掘墓者将举铲蓄力"
				if b.units.boss.has("disarmed"):return "铲子脱手　重击中断"
				return "末位将遭重击　防御可抵挡"
			"baby":return "哭声波及全队　防御可减伤"
			"shade":return "影子会模仿首位的防御"
			"ghoul":return "袭击后回复 2 点生命"
			"crow":return "送葬鸦盯着队尾"
	if b.trial:
		if b.decree().is_empty(): return prefs.t("首轮禁令已撤销","Opening decree repealed")
		return prefs.t("禁止%s  ·  违令记证","Forbidden · %s")%prefs.word(b.decree())
	if b.mirror and b.round_no == 1 and b.prediction != "":
		if b.read_actor != "" and b.units[b.reading_mirror].hp > 0:
			return prefs.t("已被识破  ·  换招","Read by your mirror  ·  Change moves")
		if not b.reacted: return prefs.t("镜像正等你使用%s","Mirror awaits %s")%prefs.word(b.prediction)
	if b.rules_version >= 12:
		if b.merchant == "dealer": return prefs.t("再攻击 %d 次触发找零","Counter after %d more attacks")%(3-b.dealer_attacks%3)
		if b.merchant == "pawn" and b.units.boss.guard > 0: return prefs.t("封当盾  ·  每锤 +2","Shielded  ·  Hammer +2")
	if b.creature == "imp" and not b.hit_by_party: return prefs.t("小鬼正忙着清点口袋","Busy counting trinkets")
	if b.creature == "watchman":
		if b.units.boss.has("disarmed"): return prefs.t("铃已脱手  ·  第四声将中断","Bell disarmed  ·  Fourth toll interrupted")
		for id in b.living(0):
			if b.units[id].guard>0: return prefs.t("举盾应声  ·  第四声将折返","Shield raised  ·  Fourth toll rebounds")
		return prefs.t("第四声波及全队  ·  举盾可反弹","The fourth toll hits everyone  ·  Guard to reflect")
	if b.creature == "bell_warden": return prefs.t("第五响  ·  全体额外受伤","The fifth toll hits harder")
	if b.cart_fight and b.enraged: return prefs.t("已激怒  ·  不再留力防御","Enraged  ·  No defensive reserve")
	if b.units.has("archer") and b.units.archer.hp > 0:
		return unit_name(b,"archer",prefs)+prefs.t("  ·  每轮为首领补盾","  ·  Renews the boss’s guard")
	return ""

static func statuses(prefs,b,id: String,unit: Dictionary) -> String:
	var states := PackedStringArray()
	if unit.toxin > 0: states.append(prefs.t("毒 ","Poison ")+str(unit.toxin))
	if unit.has("disarmed"): states.append(prefs.t("缴械","Disarmed"))
	if unit.has("framed"): states.append(prefs.t("栽赃","Framed"))
	if unit.has("sentence"): states.append(prefs.t("判词","Sentenced"))
	if unit.has("cover"): states.append(prefs.t("掩护","Covered"))
	if unit.get("paper_groom",false): states.append(prefs.t("替身","Decoy"))
	if unit.get("borrowed_ap",false): states.append(prefs.t("预支","Borrowed"))
	if unit.has("hide"): states.append(prefs.t("装死","Feigning death"))
	if unit.has("bounty") or id == b.wanted: states.append(prefs.t("通缉","Wanted"))
	if b.court_evidence.has(id): states.append(prefs.t("待宣判","Accused"))
	if unit.weapon == "gun": states.append(prefs.t("余弹 ","Ammo ")+str(unit.ammo))
	return " · ".join(states)

static func shadow_ring(board,foot: Vector2,span: float,acting: bool,eligible: bool,hovered: bool,hue: Color) -> void:
	if not acting and not eligible: return
	var size := span * (.40 if hovered else .334)
	board.draw_set_transform(foot,0,Vector2(1,.155))
	var tint := FOCUS if acting else hue
	if hovered: board.draw_circle(Vector2.ZERO,size,Color(tint,.12),true,-1,true)
	if acting or hovered:
		board.draw_arc(Vector2.ZERO,size,.23,PI-.23,40,Color(tint,.85),4.5 if hovered else 2.9,true)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not eligible: return
	for sign_ in [-1,1]:
		var tip := foot + Vector2(sign_*(size-7 if hovered else size),-3)
		var base := tip + Vector2((10 if hovered else 7)*sign_,0)
		var point:=PackedVector2Array([tip,base-Vector2(0,4),base+Vector2(0,4)])
		board.draw_colored_polygon(point,FOCUS if hovered else Color(hue,.81))

static func paint_actor(board,slot:String,key:String,foot:Vector2,bounds:Vector2,side:int,chief:bool,hovered:bool,frame:Dictionary) -> Dictionary:
	var facing:=1. if side==0 else -1.
	var swing:float=frame.strike if frame.source==slot else 0.
	var recoil:float=frame.hurt.get(slot,0.)
	var height:=bounds.y
	var slack:float=minf(foot.x,board.size.x-foot.x)-height*Figure.aspect(key)*.5
	recoil*=clampf(slack/42.,.12,.91)
	var range_px:=minf(bounds.x*.224,57.)
	var travel:=range_px*(swing-.41*recoil)
	var offset:=Vector2(facing*travel,-facing*travel*.216-4.*recoil)
	offset+=Vector2(3.2,1.9)*frame.jump
	var lean:=facing*(.068*recoil-.063*swing)
	Figure.place(board.stage,slot,key,foot+offset,height,facing,lean,chief,hovered,recoil,swing)
	var center:=foot+offset-Vector2(0,height*.50)
	var reach:Vector2={"scavenger":Vector2(.148,.721),"sheriff":Vector2(.146,.685),
		"thief":Vector2(.171,.695),"smuggler":Vector2(.153,.753),"plague":Vector2(.184,.603),
		"watchman":Vector2(-.082,.306)}.get(key,Vector2(.156,.611))
	var hand:=foot+offset+Vector2(facing*reach.x,-reach.y)*height
	return {"center":center,"hand":hand,"height":height,"side":side,"art":key,"foot":foot,"span":bounds.x,"chief":chief}

static func vitals(board,prefs,at: Vector2,unit: Dictionary,title: String,span: float,shade: Color,hue: Color,chief:bool) -> void:
	if chief:
		caption(board,at-Vector2(0,2),title,span,24,Color("#ffcc92"))
		hue=Color("#e64e46")
	else: caption(board,at,title,span,19,shade)
	var length := span-12.
	var corner := at+Vector2(-length*.5,16)
	board.draw_rect(Rect2(corner-Vector2(1,1),Vector2(length+2,10)),INK)
	board.draw_rect(Rect2(corner,Vector2(length,8)),Color("#50333d"))
	var health := length*clampf(float(unit.hp)/unit.max_hp,0,1)
	if health > 0:
		board.draw_rect(Rect2(corner,Vector2(health,8)),hue.darkened(.19))
		board.draw_rect(Rect2(corner,Vector2(health,2)),hue)
	for i in range(1,4):
		board.draw_line(corner+Vector2(length*i/4.,0),corner+Vector2(length*i/4.,8),Color("#241a2880"),1.)
	for k in [0.,length]:
		var point := corner+Vector2(k,4.)
		jewel(board,point,5.3,INK)
		jewel(board,point,3.3,BRASS if unit.guard > 0 else Color("#9b836b"))
	caption(board,at+Vector2(-span*.16,40),"%d / %d"%[unit.hp,unit.max_hp],span*.58,16,PAPER)
	caption(board,at+Vector2(span*.30,40),prefs.t("盾 ","Guard ")+str(unit.guard),span*.37,15,SHIELD if unit.guard else Color("#c3b7ad"))

static func refresh_beat(board,b) -> void:
	# World persists when the command dock rebuilds. Keep the playhead there
	# so e.g. switching to the item menu neither cancels nor repeats a hit.
	var world=board.get_parent()
	var old:Dictionary=world.get_meta("battle_snapshot",{})
	var ledger:Array=board.game.history
	var clip:Dictionary=world.get_meta("battle_clip",{})
	if old.get("instance")!=b.get_instance_id() or old.get("history")!=ledger.size() or old.get("journal")!=b.journal.size():
		var fresh:=Motion.snapshot(b,ledger)
		var shots:=Motion.track(b,old,ledger)
		clip=Motion.edit(shots,old.get("rows",[]))
		clip.old_poses=old.get("poses",{}) if old.get("instance")==fresh.instance else {}
		clip.slide=.093
		for delay in clip.fell.values(): clip.slide=maxf(clip.slide,delay+.061)
		if not clip.fell.is_empty():clip.length=maxf(clip.length,clip.slide+.23)
		world.set_meta("battle_snapshot",fresh)
		world.set_meta("battle_clip",clip)
	board.set_meta("reel",clip)
	board.tree_exiting.connect(FinalFrame.leave.bind(board,b),CONNECT_ONE_SHOT)
	if clip.is_empty() or clip.clock>=clip.length:return
	var tween:Tween=board.create_tween()
	tween.tween_method(func(t:float):
		if b.creature=="watchman" and DisplayServer.get_name()!="headless":
			for shot in clip.shots:
				if shot.has("toll") and not shot.has("heard") and t>=shot.start:
					shot.heard=true
					if t-shot.start<.14: sound_toll(board,shot)
		clip.clock=t
		board.queue_redraw(),clip.clock,clip.length,clip.length-clip.clock)

static func sound_toll(board,shot:Dictionary) -> void:
	if board.stage.in_nave() and board.stage.cast.has("boss"):
		board.stage.model.toll(board.stage.cast.boss.position,shot.toll==4)
	var bell:=AudioStreamPlayer.new()
	bell.stream=Foley.sound("bell" if shot.toll==4 else "guard")
	bell.pitch_scale=1.31 if shot.aims.has("boss") else [.95,.82,1.23,.63][mini(shot.toll-1,3)]
	bell.bus="SFX"
	bell.volume_db=-5.
	board.add_child(bell)
	bell.finished.connect(bell.queue_free)
	bell.play()
