extends RefCounted
## Small pieces of the same printed deck, drawn in local ink coordinates.
const Items = preload("res://core/table_items.gd")
const Cards = preload("res://core/table_cards.gd")
const INK := Color("#271d28")
const GOLD := Color("#ddb678")
const PAPER := Color("#f2ddaf")
const RUBY := Color("#ad3c43")
const DARK := Color("#141221")
const COURT := [
	["scavenger","thief","thief","scavenger"],
	["patient","sheriff","sheriff","patient"],
	["judge","smuggler","smuggler","judge"],
	["plague","pacifist","pacifist","plague"]
]
const BRIEF := {
	Items.STAMP:"Turn your diamond into a spade at reveal.",
	Items.FILE:"Lower a rival J, Q or K by one rank.",
	Items.COIN:"Your 2–6 gains two ranks at reveal.",
	Items.COFFIN:"Pass to reclaim your card unless your rival claims it.",
	Items.CLAIM:"Take the card your rival discards when passing.",
	Items.COAT:"Swap both picks at the next draft.",
	Items.CROWN:"Turn your Jack into the ace of spades.",
	Items.OBIT:"Turn the rival ace into a 10.",
	Items.VEIL:"Turn rival hearts into clubs and lower them one rank.",
	Items.KISS:"Two red cards? Yours gains three ranks, up to ace.",
	Items.SHOE:"Two black cards? The rival loses three ranks, down to 2.",
	Items.SCOPE:"Spy on the next pick. The gloves can fool you.",
	Items.TICKET:"Discard a card and draw a replacement.",
	Items.HOOK:"Swap one card for a random rival card.",
	Items.PURSE:"Steal a random stored item before the next draft.",
	Items.GLOVE:"Disguise your next four choices, even to a spyglass.",
	Items.WRIT:"Cancel a rival’s solo pass. Their pass is spent.",
	Items.DANCE:"Pick a color. The rival must play it if possible."
}
const PALETTE := {
	"common": Color("#2b4548"),
	"theft": Color("#283650"),
	"fraud": Color("#4b3256"),
	"lust": Color("#6a303e")
}
var canvas: Control
var prefs
var k: float
var pose := Transform2D.IDENTITY
static var styles := {}

static func item_hint(item: String, language) -> String:
	return language.t(Items.SHORT.get(item,"试玩样品，无主动效果。"),BRIEF.get(item,"Sample. No active effect."))

func _init(board: Control, scale_: float) -> void:
	canvas = board
	prefs = board.get_node("/root/Preferences")
	k = scale_

func origin(point := Vector2.ZERO, zoom := 1., rotate := 0.) -> void:
	var local := Transform2D(rotate,Vector2.ONE*zoom,0.,point)
	canvas.draw_set_transform_matrix(Transform2D(0.,Vector2.ONE*k,0.,Vector2.ZERO)*pose*local)

func present(center: Vector2, offset: Vector2, tilt: float, width := 1., height := 1.) -> void:
	pose = Transform2D(tilt,Vector2(width,height),0.,center+offset)*Transform2D(0.,-center)
	origin()

func reset() -> void:
	pose = Transform2D.IDENTITY
	origin()

func path(points: Array, color: Color, weight := 1.2) -> void:
	var array := PackedVector2Array()
	for i in range(0,points.size(),2):
		array.append(Vector2(points[i],points[i+1]))
	canvas.draw_polyline(array,color,weight,true)

func shape(points: Array, color: Color) -> void:
	var array := PackedVector2Array()
	for i in range(0,points.size(),2):
		array.append(Vector2(points[i],points[i+1]))
	canvas.draw_colored_polygon(array,color)

func medallion(at: Vector2, radius: float, color: Color, weight := 1.) -> void:
	canvas.draw_arc(at,radius,0,TAU,48,color,weight,true)

func diamond(at: Vector2, x: float, y: float, tint: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		at+Vector2(-x,0),at+Vector2(0,-y),at+Vector2(x,0),at+Vector2(0,y)
	]),tint)

func panel(rect: Rect2, tint: Color, radius := 5., edge := Color.TRANSPARENT, width := 1) -> void:
	var key := Vector4i(tint.to_rgba32(),edge.to_rgba32(),roundi(radius),width)
	if not styles.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = tint
		box.set_corner_radius_all(roundi(radius))
		if edge.a:
			box.set_border_width_all(width)
			box.border_color = edge
		if styles.size()>=128: styles.clear()
		styles[key] = box
	canvas.draw_style_box(styles[key],rect)

func flourish(center: Vector2, radius: float, t: float) -> void:
	# Cubic easing approaches 1 with sub-pixel deltas. Suppress degenerate stars.
	if t<=.02 or t>=.98: return
	for i in 10:
		var direction := Vector2.from_angle(i*2.4)
		var at := center+direction*radius*(.6+.66*t+.12*(i%3))
		var r := (4.+i%3)*sin(t*PI)
		diamond(at,r*.48,r,Color(PAPER,sin(t*PI)))
		diamond(at,r,r*.26,Color(GOLD,sin(t*PI)))

func bat(c: Vector2, radius: float, ink: Color) -> void:
	for sign_ in [-1,1]:
		var x := Vector2(sign_*radius,0)
		var y := Vector2(0,radius)
		var wing := PackedVector2Array()
		for p in [Vector2(.15,-.12),Vector2(.58,-.52),Vector2(1,-.49),Vector2(.9,-.25),Vector2(.88,.11),Vector2(.71,.09),Vector2(.6,.29),Vector2(.43,.22),Vector2(.31,.42),Vector2(.12,.27)]:
			wing.append(c+x*p.x+y*p.y)
		canvas.draw_colored_polygon(wing,ink)
		canvas.draw_colored_polygon(PackedVector2Array([c+x*.29,c+x*.36-y*.56,c+y*.03]),ink)
	canvas.draw_circle(c,radius*.36,ink,true,-1,true)
	for sign_ in [-1,1]:
		var eye_at := c+Vector2(sign_*.154,.006)*radius
		canvas.draw_circle(eye_at,radius*.082,DARK,true,-1,true)
		canvas.draw_circle(eye_at-Vector2.ONE*radius*.024,radius*.03,PAPER,true,-1,true)
	diamond(c+Vector2(0,radius*.45),radius*.12,radius*.19,RUBY)

func print_actor(center: Vector2, span: Vector2, id: String, enabled: bool) -> void:
	var portrait: Texture2D = preload("res://ink_actor.gd").portrait(id)
	if not portrait: return
	var dimensions := portrait.get_size()
	dimensions *= minf(span.x/dimensions.x,span.y/dimensions.y)
	canvas.draw_texture_rect(portrait,Rect2(center-dimensions*.5,dimensions),false,Color.WHITE if enabled else Color("#928989"))

func text(at: Vector2, words: String, width: float, height: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var px := height
	while px>12 and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width:
		px-=1
	var offset := (font.get_ascent(px) - font.get_descent(px))*.5
	canvas.draw_string(font,(at+Vector2(-width*.5,offset)).round(),words,HORIZONTAL_ALIGNMENT_CENTER,width,px,tint)

func eye(at: Vector2, radius: float, tint: Color) -> void:
	for sign in [-1,1]:
		var edge := PackedVector2Array()
		for i in 17:
			var p := float(i)/16
			edge.append(at+Vector2((2*p-1)*radius,sign*sin(p*PI)*radius*.43))
		canvas.draw_polyline(edge,tint,1.3,true)
	medallion(at,radius*.36,tint,1.5)
	diamond(at,radius*.12,radius*.31,tint)

func suit(at: Vector2, kind: int, radius: float, color: Color) -> void:
	var side := Vector2.RIGHT*radius
	var down := Vector2.DOWN*radius
	if kind == 1:
		diamond(at,radius*.72,radius,color)
		return
	if kind != 2:
		canvas.draw_colored_polygon(PackedVector2Array([
			at-down*.37,at+side*.12+down*.58,at+side*.38+down*.93,
			at-side*.38+down*.93,at-side*.12+down*.58
		]),color)
	if kind == 0:
		for delta in [-down*.53,side*.44+down*.11,-side*.44+down*.11]:
			canvas.draw_circle(at+delta,.47*radius,color,true,-1,true)
		return
	var point := down if kind == 2 else -down
	for sign in [-1,1]:
		canvas.draw_circle(at+side*.399*sign-point*.27,.464*radius,color,true,-1,true)
	canvas.draw_colored_polygon(PackedVector2Array([
		at+side*.79-point*.018,at+point*.91,at-side*.79-point*.018,at-point*.42
	]),color)

func card_back(rect: Rect2, lit := false) -> void:
	var c := rect.get_center()
	var w := rect.size.x
	panel(rect,Color("#882f46"),8,GOLD if lit else Color("#e3b67b"),2)
	var border := rect.grow(-w*.085)
	panel(border,Color("#371b32"),5,Color("#d99c60"))
	var brass := Color("#eac080") if lit else Color("#c99962")
	if w > 68:
		for i in range(16):
			var dir := Vector2.from_angle(PI*i/8.0)
			canvas.draw_line(c+dir*w*.24,c+dir*w*.36,Color("#bc885c82"),.9,true)
		for sx in [-1,1]:
			for sy in [-1,1]:
				var corner := border.get_center()+Vector2(sx*(border.size.x*.5-10),sy*(border.size.y*.5-10))
				diamond(corner,3,6,brass)
				canvas.draw_line(corner,corner-Vector2(sx*14,0),brass,1.,true)
				canvas.draw_line(corner,corner-Vector2(0,sy*20),brass,1.,true)
	diamond(c,w*.32,w*.49,brass)
	diamond(c,w*.30,w*.46,Color("#6b2640"))
	for side in [-1,1]:
		diamond(c+Vector2(0,side*w*.36),w*.035,w*.052,brass)
	canvas.draw_circle(c,w*.235,Color("#351a30"),true,-1,true)
	medallion(c,w*.235,brass)
	bat(c,w*.32,PAPER if lit else GOLD)

func playing_card(rect: Rect2, face: int, enabled: bool, chosen: bool) -> void:
	var ink := RUBY if Cards.color(face) == "red" or face==53 else INK
	var page := Color("#f9eacd") if enabled else Color("#948c7d")
	var w := rect.size.x
	var h := rect.size.y
	var center := rect.get_center()
	panel(rect,page,9,Color("#ffbf5d") if chosen else Color("#64393b"),3 if chosen else 1)
	panel(rect.grow(-4),Color.TRANSPARENT,6,Color("#be996d" if enabled else "#716654"))
	if face>=52:
		var name_: String = prefs.t(Cards.label(face),"HIGH JOKER" if face==53 else "LOW JOKER")
		if w<88: name_ = prefs.t(Cards.label(face),"HI" if face==53 else "LO")
		text(center-Vector2(0,h*(.245 if h<108 else .325)),name_,w-9,int(minf(20,w*.25)),ink)
		if w<53 or h<98:
			eye(center+Vector2(0,h*.12),w*.31,ink)
			return
		medallion(center+Vector2(0,h*.08),w*.34,Color("#bb855f"))
		print_actor(center+Vector2(0,h*.09),Vector2(w*.85,h*.65),"swindler" if face==53 else "thief",enabled)
		for sign in [-1,1]: diamond(center+Vector2(w*.36*sign,h*.34),w*.036,w*.055,ink)
		return
	var value: String = Cards.FACES[face>>2]
	var font_size := roundi(clampf(w*.33,17,31))
	var pip := face%4
	if w<76 or h<98:
		text(center-Vector2(0,h*.219),value,w-9,font_size,ink)
		suit(center+Vector2(0,h*.177),pip,w*.26,ink)
	else:
		for sign in [-1,1]:
			var corner := center+Vector2((w*.5-18)*sign,(h*.5-20)*sign)
			text(corner,value,34,font_size-4,ink)
			suit(corner-Vector2(0,sign*22),pip,7,ink)
		var rank := Cards.rank_of(face)
		var accent := Color("#bf8e5b") if enabled else Color("#716451")
		if rank <= 10:
			var columns := rank>=4
			var rows := 2 if rank<=5 else (3 if rank<=8 else 4)
			for j in rows:
				var y := (j/float(rows-1)-.5)*h*.58
				var dx := w*.153 if columns else 0.
				suit(center+Vector2(dx,y),pip,w*.083,ink)
				if columns: suit(center+Vector2(-dx,y),pip,w*.083,ink)
			if rank in [3,5,9]: suit(center,pip,w*.083,ink)
			if rank in [7,8,10]:
				suit(center-Vector2(0,h*.145),pip,w*.083,ink)
				if rank!=7: suit(center+Vector2(0,h*.145),pip,w*.083,ink)
		else:
			var radius := w*.265
			for j in 24:
				var direction := Vector2.from_angle(PI*j/12.)
				canvas.draw_line(center+direction*radius,center+direction*(radius+(5 if j%3==0 else 2)),accent,.85,true)
			medallion(center,radius,accent)
			print_actor(center+Vector2(0,h*.016),Vector2(w*.62,h*.56),COURT[rank-11][pip],enabled)
			var crest := center-Vector2(0,h*.305)
			match rank:
				11:
					for sign in [-1,1]: canvas.draw_line(crest+Vector2(sign*9,5),crest-Vector2(sign*9,5),accent,2,true)
				12:
					for sign in [-1,1]: medallion(crest+Vector2(sign*5,0),6,ink,1.6)
					diamond(crest,3,7,accent)
				13:
					canvas.draw_colored_polygon(PackedVector2Array([
						crest+Vector2(-12,-5),crest+Vector2(-5,0),crest+Vector2(0,-8),
						crest+Vector2(5,0),crest+Vector2(12,-5),crest+Vector2(8,6),crest+Vector2(-8,6)
					]),ink)
				14: eye(crest,13,ink)
			diamond(center+Vector2(0,h*.31),3,7,accent)

func item_plate(rect: Rect2, item: String, title: String, hot: bool, stamped: bool) -> void:
	var c := rect.get_center()
	var hue := Color("#4d3935")
	for family in Items.LIVE_POOLS:
		if item in Items.LIVE_POOLS[family]:
			hue = PALETTE[family]
			break
	var rim := Color("#ffdc94") if hot or stamped else Color("#c59e66")
	panel(rect,hue.lightened(.08) if hot else hue,16,rim,2)
	panel(rect.grow(-6),Color.TRANSPARENT,11,Color("#d8b07185"))
	var y := rect.end.y-25
	var emblem := Vector2(c.x,rect.position.y+(rect.size.y-34)*.51)
	var radius := minf(rect.size.x*.23,rect.size.y*.268)
	canvas.draw_circle(emblem,radius,hue.darkened(.25),true,-1,true)
	medallion(emblem,radius,Color("#dbb97e99"))
	medallion(emblem,radius+4,Color("#e7c68a65"))
	for step in 24:
		var v := Vector2.from_angle(step*PI/12.)
		canvas.draw_line(emblem+v*(radius-1.5),emblem+v*(radius-3.8),Color("#ecc38898"),.9,true)
	for sign in [-1,1]:
		var d := Vector2(sign,0)
		var start := emblem+d*(radius+4)
		var end := Vector2(c.x+sign*(rect.size.x*.5-19),emblem.y)
		canvas.draw_line(start,end,Color("#c09864"),1,true)
		diamond(end,3,5,rim)
		var corner := Vector2(c.x+sign*(rect.size.x*.5-17),rect.position.y+18)
		diamond(corner,3.,5.,rim)
		canvas.draw_line(corner-d*4,corner-d*15,Color("#d5b67d88"),1.,true)
		canvas.draw_line(corner+Vector2(0,6),corner+Vector2(0,15),Color("#d5b67d88"),1.,true)
	origin(emblem,radius/28.,-.12 if hot else 0.)
	item_engraving(item)
	origin()
	panel(Rect2(rect.position+Vector2(9,rect.size.y-40),Vector2(rect.size.x-18,30)),Color("#1e10285b"),7.)
	for side in [-1,1]:
		canvas.draw_line(Vector2(c.x+side*12.,y-17),Vector2(c.x+side*(rect.size.x*.5-17.),y-17),Color("#d5b67d88"),1,true)
	bat(Vector2(c.x,y-17),9.,rim)
	text(Vector2(c.x,y),title,rect.size.x-22,19,PAPER)
	if stamped:
		var seal := rect.end-Vector2(13,rect.size.y-15)
		canvas.draw_circle(seal,13,RUBY,true,-1,true)
		eye(seal,10,PAPER)

func item_engraving(item: String) -> void:
	# The designs are printed at a 60-unit diameter. Items with similar silhouettes
	# use different cut-outs so they remain readable on a smaller screen.
	match item:
		Items.COIN:
			medallion(Vector2.ZERO,16,GOLD,3)
			medallion(Vector2.ZERO,12,PAPER)
			diamond(Vector2.ZERO,7,9,GOLD)
			diamond(Vector2.ZERO,3,4,INK)
		Items.TICKET,Items.WRIT,"地图","账本":
			shape([-17,-13,17,-13,17,-4,14,0,17,4,17,13,-17,13,-17,4,-14,0,-17,-4],PAPER)
			if item=="地图":
				path([-12,9,-7,1,1,3,6,-6,13,-7],RUBY,2)
				path([-5,-13,-5,13],GOLD)
				path([6,-13,6,13],GOLD)
			else:
				for i in 3: path([-11,-7+i*6,4,-7+i*6],INK,1.7)
				path([8,-12,8,12],RUBY,2)
				if item==Items.WRIT: canvas.draw_circle(Vector2(8,9),6,RUBY)
		Items.SCOPE:
			shape([-18,9,8,-14,16,-4,-14,15],GOLD)
			path([-16,7,-12,14,-9,12,-13,5],PAPER,3)
			path([-6,0,0,8,3,6,-3,-3],INK,2)
			path([6,-14,12,-17,19,-6,15,-3,6,-14],PAPER,3)
		Items.GLOVE:
			shape([-10,17,-9,7,-19,-3,-16,-7,-8,-2,-10,-16,-6,-17,-3,-5,-3,-21,1,-21,3,-6,6,-18,10,-17,8,-3,14,-12,17,-10,11,7,8,10,9,17],PAPER)
			diamond(Vector2(1,3),4,6,RUBY)
			path([-10,13,8,13],GOLD,2)
		Items.LEFT_HAND:
			shape([-12,18,-14,5,-21,-7,-17,-10,-9,-2,-10,-16,-6,-17,-4,-6,-3,-21,2,-21,2,-5,6,-17,10,-15,8,-2,14,-11,17,-9,10,6,9,17],GOLD)
			eye(Vector2(0,6),9,INK)
		Items.GLASS:
			path([0,-18,0,16,-11,16,11,16],GOLD,3)
			path([-19,-9,19,-15],PAPER,2.)
			for side in [-1,1]:
				var x: float = side*14.
				var y: float = 4.-side*2.
				path([x-7,y,x,y-16,x+7,y,x-7,y],PAPER,1.5)
				diamond(Vector2(x,y),8,3,GOLD)
		Items.FUTURE:
			panel(Rect2(-13,-9,26,27),Color("#36575c"),9,PAPER,2)
			panel(Rect2(-6,-17,12,9),INK,2,GOLD)
			eye(Vector2(0,4),10,GOLD)
		Items.CROWN:
			shape([-18,-11,-7,-4,0,-16,7,-4,18,-11,12,10,-12,10],GOLD)
			path([-12,14,12,14],PAPER,2)
			diamond(Vector2.ZERO,3,5,RUBY)
		Items.PURSE:
			shape([-9,-18,1,-15,11,-18,6,-8,14,3,14,11,8,17,-9,16,-15,11,-15,3,-6,-8],GOLD)
			path([-9,-8,10,-8,15,-4],PAPER,3)
			diamond(Vector2(0,5),6,8,INK)
		Items.HOOK:
			medallion(Vector2(7,-14),4,PAPER,2.6)
			path([7,-10,7,10,3,15,-6,15,-12,9,-11,0,-6,5],PAPER,3.6)
			path([1,-7,12,-7],GOLD,2)
		Items.COFFIN:
			shape([-8,-19,7,-19,13,-9,8,18,-8,18,-13,-9],GOLD)
			shape([-7,-16,6,-16,10,-8,6,15,-6,15,-10,-8],INK)
			path([0,-11,0,9],PAPER,2.5)
			path([-6,-4,6,-4],PAPER,2.5)
		Items.OBIT:
			panel(Rect2(-13,-16,26,32),INK,2,GOLD)
			text(Vector2.ZERO,"A",23,24,PAPER)
			path([-16,10,17,-10],RUBY,2)
		Items.STAMP:
			shape([-6,-7,-9,-13,-5,-18,5,-18,9,-13,6,-7,6,2,15,6,15,14,-15,14,-15,6,-6,2],GOLD)
			suit(Vector2(0,-11),3,7,INK)
			path([-15,18,15,18],PAPER,2)
		Items.FILE,"磨刀石":
			shape([-19,9,7,-16,15,-9,-10,17],PAPER)
			for n in 5: path([-13+4*n,6-4*n,-7+4*n,12-4*n],INK,1.3)
			path([8,-10,17,-17],GOLD,6)
		Items.CLAIM,Items.COAT:
			shape([-13,-9,-4,-18,4,-18,13,-9,13,16,-13,16],PAPER)
			canvas.draw_circle(Vector2(0,-12),3,INK)
			if item==Items.CLAIM:
				path([0,-4,0,11],INK,3)
				path([-6,1,6,1],INK,3)
			else:
				text(Vector2(0,4),"13",24,16,INK)
		Items.DANCE:
			path([-7,8,-7,-12,12,-16,12,5],PAPER,3)
			path([-7,-7,12,-11],PAPER,2)
			for p in [Vector2(-11,10),Vector2(8,7)]: canvas.draw_circle(p,5,GOLD,true,-1,true)
		Items.VEIL:
			shape([-17,13,-12,-11,0,-18,12,-11,17,13,7,10,0,16,-7,10],INK)
			eye(Vector2(0,-2),11,GOLD)
			path([-17,13,-12,-11,0,-18,12,-11,17,13],PAPER,1.6)
		Items.KISS:
			shape([-20,0,-8,-8,0,-5,8,-8,20,0,9,8,0,10,-9,8],Color("#ed8b84"))
			path([-15,0,-5,-1,0,1,5,-1,15,0],INK,2)
			diamond(Vector2(12,13),2.5,4.5,PAPER)
		Items.SHOE:
			shape([-19,7,-9,3,10,-13,16,-5,13,4,11,15,8,15,8,4,0,11,-17,11],PAPER)
			path([-8,3,-1,-3,3,1,7,-5],GOLD,2)
		"侧门铜钥匙","桌角钥匙":
			medallion(Vector2(-10,-10),7,GOLD,4)
			path([-5,-5,15,15],GOLD,4)
			path([5,5,0,10],GOLD,4)
			path([11,11,6,16],GOLD,4)
		"备用止血包":
			panel(Rect2(-17,-12,34,26),PAPER,4)
			path([-7,-13,-7,-17,7,-17,7,-13],GOLD,3)
			path([-8,1,8,1],RUBY,5)
			path([0,-7,0,9],RUBY,5)
		"干粮":
			panel(Rect2(-19,-12,38,25),GOLD,12)
			for i in range(-1,2): path([i*9-3,-3,i*9+3,-10],PAPER,3)
			path([-16,5,-11,9,13,9,17,5],INK,1.5)
		"食盾蛾的蛹":
			for j in 5:
				var half := 12.-absf(j-2)*2.7
				panel(Rect2(-half,j*7-17,half*2,6),PAPER,3)
			path([-2,-12,7,-19],GOLD,2)
		"宴杯":
			shape([-15,-15,15,-15,10,-1,0,5,-10,-1],GOLD)
			path([-11,-11,11,-11],RUBY,4)
			path([0,5,0,15,-9,15,9,15],PAPER,2)
		_:
			eye(Vector2.ZERO,18,GOLD)
