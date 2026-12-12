extends RefCounted
## Drawn by EncounterView. Only the run supplies valid commands and resolves turns.
const Gallery = preload("res://gallery.gd")
const Motion = preload("res://battle_motion.gd")
const InkFX = preload("res://battle_ink.gd")
const FinalFrame = preload("res://battle_epilogue.gd")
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
			var fallen:Node3D=board.stage.puppet(id,ghost.art,point,ghost.height*(1.-end),facing*.64,facing*end*.98)
			pose(fallen,id,clip,frame)
	var rows := [b.living(0), b.living(1)] if b.phase != b.Phase.SETUP else preview_lines(b)
	var sweep: bool = active and sweeps_field(board, b)
	var friendly_fire := false
	var count := maxi(rows[0].size(), rows[1].size())
	var gap := minf(size.x * (.149 if count==3 else .157), size.y * .47)
	var offset := minf(size.x * [.0, .177, .115, .086][count], size.y * .44)
	# Center unequal groups around their combined span. Keep a little extra
	# space between opposing front ranks without stranding a lone actor.
	var balance := 0.
	if rows[0].size() != rows[1].size():
		var total: int = rows[0].size()+rows[1].size()
		gap = minf(size.x*minf(.203,.92/(total+.4)), size.y*.48)
		offset = gap*.66
		balance = float(rows[0].size()-rows[1].size())*gap*.445
	var plate_width := minf(gap - 13, 191) if count > 1 else minf(size.x*.265, 242)
	var y := size.y - 94.0
	for side in 2:
		var row: Array = rows[side]
		for i in row.size():
			var id: String = row[i]
			var x := size.x*.5 + balance + (-1 if side == 0 else 1)*(offset + i*gap)
			var foot := Vector2(roundf(x), y)
			if align<1. and previous.has(id): foot=Vector2(previous[id].foot).lerp(foot,align)
			var action := str(board.target_actions.get(id, board.target_actions.get("all","") if side == 1 else ""))
			var hit_key := action + "|" + id
			var eligible := active and action != ""
			var highlight: bool = eligible and (board.hovered_slot == hit_key or (action.ends_with(":all") and board.hovered_slot.begins_with(action+"|")))
			var acting: bool = active and id == b.turn
			var art_id := actor_key(b, id)
			var title := unit_name(b, id, prefs)
			var height := minf(y - 93., size.y * (.624 if count < 3 else .58))
			var width := minf(gap * 1.11, offset*1.94)
			if art_id == "imp": height *= .69
			if count == 1: width = minf(size.x*.34, size.y*.83)
			elif art_id == "boss" or Gallery.FINAL.has(art_id):
				# The wide, trailing mantle must clear the edge without shrinking its wearer.
				width = minf(gap*1.32,(size.x-x-5)*2.)
				height = minf(y - 93.,size.y*.655)
			if eligible:
				var radius := minf(gap*.494, offset*.96) if count > 1 else offset*.91
				board.hit_areas[hit_key] = Rect2(foot.x-radius, foot.y-height, radius*2., height+80.).intersection(Rect2(Vector2.ZERO,size))
			var current: Dictionary = b.units.get(id, {})
			var aura := ALLY if side == 0 else FOE
			shadow_ring(board, foot, plate_width, acting, eligible, highlight, aura)
			var shade := FOCUS if acting else (aura if highlight else PAPER)
			marks[id]=paint_actor(board,id,art_id,foot,Vector2(width,height),side,b.mirror,highlight,frame,clip)
			var panel := foot + Vector2(0, 28)
			if current.is_empty():
				caption(board, panel, title, plate_width, 19, shade)
				diamonds(board, panel+Vector2(0,24), b.position_ap(i,row.size()), b.position_ap(i,row.size()), aura)
			else:
				vitals(board, prefs, panel, current, title, plate_width, shade, aura)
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
		for shot in frame.visible:
			shot.posed=true
			if elapsed>=shot.start+.118: shot.fired=true
		InkFX.draw(board,clip,frame,marks,prefs,board.stage.mono)
	header(board, b, prefs, size, active, sweep, friendly_fire)

static func backdrop(board,size:Vector2,train:bool,frame:Dictionary) -> void:
	var punch:float=frame.focus*.051
	board.stage.scene(board,(11.8 if train else 13.5)*(1.-punch),1.-94./size.y,.196116-.334*punch)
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
		if b.cart_fight: return "smuggler"
		if b.gate_fight: return "guard"
		if b.creature != "": return b.creature
		if b.merchant != "": return b.merchant
		if b.trial: return "judge"
	return id.trim_prefix("mirror_")

static func unit_name(b, id: String, prefs) -> String:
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
	var size := span * .43
	board.draw_set_transform(foot,0,Vector2(1,.155))
	board.draw_circle(Vector2.ZERO,size,Color("#0b0713ae"),true,-1,true)
	board.draw_circle(Vector2.ZERO,size*.72,Color("#090810ad"),true,-1,true)
	if acting or eligible:
		var tint := FOCUS if acting else hue
		board.draw_circle(Vector2.ZERO,size,Color(tint,.27 if hovered else .12),true,-1,true)
		board.draw_arc(Vector2.ZERO,size,0,PI,48,tint,8.0 if hovered else 5.0,true)
	board.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not eligible: return
	for sign_ in [-1,1]:
		var tip := foot + Vector2(sign_*(size-7 if hovered else size),-3)
		var base := tip + Vector2(12*sign_,0)
		board.draw_colored_polygon(PackedVector2Array([tip,base-Vector2(0,6),base+Vector2(0,6)]),FOCUS if hovered else hue)

static func pose(unit:Node3D,slot:String,clip:Dictionary,frame:Dictionary) -> void:
	for shot in frame.visible:
		if shot.source==slot and not shot.posed: unit.set_meta("acting",true)
		if shot.fired or clip.clock<shot.start+.118 or not shot.aims.has(slot): continue
		var note:Dictionary=shot.aims[slot]
		if note.loss>0: unit.set_meta("hurt",true)

static func paint_actor(board,slot:String,key:String,foot:Vector2,bounds:Vector2,side:int,mirror:bool,hovered:bool,frame:Dictionary,clip:Dictionary) -> Dictionary:
	var facing:=1. if side==0 else -1.
	var swing:float=frame.strike if frame.source==slot else 0.
	var recoil:float=frame.hurt.get(slot,0.)
	var height:=minf(bounds.x*1.29,bounds.y)*(.98 if not hovered else 1.024)
	if slot in ["archer","guard"] and key not in ["archer","guard"]: height*=.73 if slot=="guard" else .59
	var slack:float=minf(foot.x,board.size.x-foot.x)-height*.36
	recoil*=clampf(slack/maxf(height*.26,1.),.09,1.)
	var range_px:=minf(bounds.x*.161,58.)
	var offset:=Vector2(facing*range_px*(swing-.62*recoil),-9.*swing-8.*recoil)
	offset+=Vector2(3.8,2.4)*frame.jump
	var lean:=facing*(.126*recoil-.097*swing)
	var yaw:=facing*(.64 if not hovered else .37)
	if mirror and side==1: yaw*=1.24
	var stretch:float=1.+.057*swing+.014*frame.focus-.036*recoil
	var unit:Node3D=board.stage.puppet(slot,key,foot+offset,height*stretch,yaw,lean)
	pose(unit,slot,clip,frame)
	var center:=foot+offset-Vector2(0,height*.406)
	# Approximate the gesture tip in cel space, independent of the actor rig.
	var reach:Vector2={"scavenger":Vector2(.437,.611),"sheriff":Vector2(.411,.651),
		"thief":Vector2(.433,.602),"smuggler":Vector2(.388,.588),"plague":Vector2(.414,.578)}.get(key,Vector2(.329,.571))
	var hand:=foot+offset+Vector2(facing*reach.x,-reach.y)*height*stretch
	return {"center":center,"hand":hand,"height":height,"side":side,"art":key,"foot":foot,"span":bounds.x}

static func vitals(board,prefs,at: Vector2,unit: Dictionary,title: String,span: float,shade: Color,hue: Color) -> void:
	caption(board,at,title,span,19,shade)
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
		clip.clock=t
		board.queue_redraw(),clip.clock,clip.length,clip.length-clip.clock)
