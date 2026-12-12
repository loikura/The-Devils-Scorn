extends RefCounted
## Ink scenery and silhouettes for the playable build, in canvas coordinates.
const SKY := Color("#252335")
const MIST := Color("#504257")
const INK := Color("#191822")
const CLOTH := Color("#665365")
const PAPER := Color("#ecd7af")
const RED := Color("#a94248")
const BRASS := Color("#c89e64")

static func poly(c: Control, at: Vector2, points: Array, color: Color, scale_: float = 1.) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in points: pts.append(at+p*scale_)
	c.draw_colored_polygon(pts,color)
	pts.append(pts[0])
	c.draw_polyline(pts,color,0.8,true)

static func skyline(c: Control, heading: float, chapter: String) -> void:
	var scale_ := clampf(minf(c.size.y/280.0,c.size.x/720.0),1.0,3.0)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_)
	var w := c.size.x/scale_
	var h := c.size.y/scale_
	var court := chapter == "昨日法庭"
	var grave := chapter == "预葬墓园"
	c.draw_rect(Rect2(Vector2.ZERO,c.size),SKY)
	var moon := Vector2(w*.76+cos(heading)*35,h*.22)
	c.draw_circle(moon,31.,Color("#a99a8c"),true,-1.0,true)
	c.draw_circle(moon-Vector2(10,10),30.,SKY,true,-1.0,true)
	for i in range(-1,ceili(w/58.)+2):
		var x := i*58.+sin(heading)*35.
		var top := h*.46-18.*sin(i*1.83)
		var tint := MIST.darkened(.18)
		if court:
			c.draw_rect(Rect2(x,top,46,h-top),tint)
			poly(c,Vector2(x,top),[Vector2(-6,0),Vector2(23,-24),Vector2(50,0)],tint)
			c.draw_line(Vector2(x+23,top-38),Vector2(x+23,top-20),tint,2)
			c.draw_rect(Rect2(x+17,top+9,4,12),SKY)
		elif grave:
			c.draw_arc(Vector2(x,top+12),10,PI,TAU,12,tint,3,true)
			c.draw_rect(Rect2(x-10,top+12,20,h),tint)
			c.draw_line(Vector2(x+24,top+27),Vector2(x+20,top-22),tint,4)
			c.draw_line(Vector2(x+12,top-10),Vector2(x+31,top-12),tint,3)
		else:
			poly(c,Vector2(x,top),[Vector2(-34,54),Vector2(2,-37),Vector2(28,54)],tint)
	c.draw_rect(Rect2(0,h*.55,w,h*.45),Color("#332c38"))
	for i in 5:
		var y := h*(.56+.084*i)
		c.draw_line(Vector2(0,y),Vector2(w,y-3),Color("#473a47"),1)
	for side in [0,1]:
		var x := 8. if side == 0 else w-9.
		var d := 1. if side == 0 else -1.
		var limb := PackedVector2Array([Vector2(x,h*.76),Vector2(x+d*7,h*.4),Vector2(x+d*2,h*.23),Vector2(x+d*42,h*.15),Vector2(x+d*74,h*.04)])
		c.draw_polyline(limb,INK,6,true)
		c.draw_polyline(PackedVector2Array([limb[2],limb[2]+Vector2(d*26,-25),limb[2]+Vector2(d*29,-50)]),INK,3,true)

	c.draw_set_transform(Vector2.ZERO)

static func traveler(c: Control, foot: Vector2, tint: Color, scale_: float, stride_: float = 0.) -> void:
	var bob := sin(stride_)*1.5
	var at := foot-Vector2(0,absf(bob)*scale_)
	c.draw_line(at+Vector2(-3,-11)*scale_,foot+Vector2(-6-bob,0)*scale_,INK,3*scale_)
	c.draw_line(at+Vector2(3,-11)*scale_,foot+Vector2(6+bob,0)*scale_,INK,3*scale_)
	poly(c,at,[Vector2(-7,-38),Vector2(4,-39),Vector2(11,-25),Vector2(17,-8),Vector2(5,-11),Vector2(-5,-6),Vector2(-16,-10),Vector2(-9,-25)],tint,scale_)
	poly(c,at,[Vector2(-10,-38),Vector2(-5,-50),Vector2(3,-55),Vector2(12,-42),Vector2(9,-33),Vector2(-3,-30)],tint.lightened(.18),scale_)
	poly(c,at,[Vector2(0,-45),Vector2(9,-43),Vector2(6,-36),Vector2(1,-36)],INK,scale_)
	c.draw_line(at+Vector2(-6,-33)*scale_,at+Vector2(5,-12)*scale_,tint.lightened(.32),1.5*scale_)
	var lamp := at+Vector2(17,-16)*scale_
	c.draw_line(at+Vector2(7,-28)*scale_,lamp-Vector2(0,5)*scale_,INK,2.5*scale_)
	c.draw_circle(lamp,6*scale_,Color(BRASS,.18))
	c.draw_rect(Rect2(lamp-Vector2(2,3)*scale_,Vector2(4,6)*scale_),BRASS)

static func cabinet(c: Control, at: Vector2, scale_: float) -> void:
	var s := scale_
	poly(c,at,[Vector2(-32,-5),Vector2(-28,-66),Vector2(0,-83),Vector2(30,-65),Vector2(33,-5)],INK,s)
	c.draw_rect(Rect2(at+Vector2(-24,-57)*s,Vector2(48,43)*s),CLOTH)
	c.draw_rect(Rect2(at+Vector2(-19,-51)*s,Vector2(38,30)*s),Color("#33242d"))
	var eye := at+Vector2(0,-37)*s
	poly(c,eye,[Vector2(-16,0),Vector2(-7,-6),Vector2(4,-7),Vector2(16,0),Vector2(6,6),Vector2(-5,6)],PAPER,s)
	c.draw_circle(eye,5*s,RED)
	c.draw_circle(eye,2*s,INK)
	c.draw_line(at+Vector2(-26,-14)*s,at+Vector2(26,-14)*s,BRASS,2*s)
	for leg in [-22,22]: c.draw_line(at+Vector2(leg,-12)*s,at+Vector2(leg,0)*s,INK,4*s)
