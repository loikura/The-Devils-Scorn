extends RefCounted
## Short, painted gestures in board coordinates. No textures from the actor
## hierarchy and no random draws: a frame is a function of the shot clock.
const Gallery = preload("res://gallery.gd")
const PAPER:=Color("#fff5cd")
const SUN:=Color("#ffbc58")
const BLOOD:=Color("#f34b48")
const BLUE:=Color("#85dafa")
const JADE:=Color("#8ff6bf")
const INK:=Color("#221320")
const PLUM:=Color("#ed96c6")
const VIOLET:=Color("#c6b0ff")
const LIME:=Color("#c8e16e")
const O:=Vector2.ZERO
const X:=Vector2.RIGHT
const Y:=Vector2.DOWN
static var halo:GradientTexture2D

static func wash(c, pos:Vector2, r:Vector2, tone:Color) -> void:
	if halo==null:
		halo=GradientTexture2D.new()
		halo.width=160
		halo.height=160
		halo.fill=GradientTexture2D.FILL_RADIAL
		halo.fill_from=Vector2(.5,.5)
		halo.fill_to=Vector2(1.,.5)
		var ink:=Gradient.new()
		ink.offsets=PackedFloat32Array([0.,.18,.53,1.])
		ink.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.77),Color(1,1,1,.19),Color.TRANSPARENT])
		halo.gradient=ink
	c.draw_texture_rect(halo,Rect2(pos-r,r*2.),false,tone)

static func dart(c,start:Vector2,tip:Vector2,w:float,col:Color) -> void:
	if w<.22 or start.distance_squared_to(tip)<.85 or col.a < .018: return
	var side:=(tip-start).normalized().orthogonal()*w
	c.draw_colored_polygon(PackedVector2Array([start+side,tip,start-side]),col)
	c.draw_line(start,tip,col,.69,true)

static func star(c,p:Vector2,r:float,tint:Color,angle:=.19) -> void:
	for i in 4: dart(c,p,p+X.rotated(angle+PI*.5*i)*r*(1. if i%2 else .65),r*.168,tint)
	c.draw_circle(p,r*.153,tint,true,-1,true)

static func ring(c,p:Vector2,r:float,tint:Color,t:float) -> void:
	for j in 3:
		var a:=j*TAU/3.+t*1.82
		c.draw_arc(p,r,a,a+1.82,24,tint,1.75,true)
		c.draw_arc(p,r*.902,a,a+1.18,17,tint,1.1,true)
		star(c,p+X.rotated(a)*r,r*.134,tint,a)

static func slash(c,p:Vector2,r:float,face:float,angle:float,t:float,tint:Color,alpha:float) -> void:
	if t<=0. or t>=1. or alpha<.008: return
	# Circular brush stroke with a warm edge, a broad calligraphic belly and a
	# taper cut to a point. Sweep direction follows the actual source.
	var ux:=Vector2(face*cos(angle),sin(angle))
	var uy:=Vector2(-face*sin(angle),cos(angle))
	var begin:=-1.43+1.65*t*t
	var end:=minf(1.28,-1.35+6.2*t)
	if end-begin<.03: return
	var axis:=PackedVector2Array()
	var outer:=PackedVector2Array()
	for i in 25:
		var u:=i/24.
		var a:=lerpf(begin,end,u)
		var n:=ux*sin(a)+uy*cos(a)
		var k:=pow(maxf(0.,sin(u*PI)),.8)*(1.-.39*t)
		axis.append(p+(n-uy*.795)*r)
		outer.append(n*k*r*.166)
	for band in 3:
		var polygon:=PackedVector2Array()
		var top:float=[1.45,1.06,.54][band]
		var bottom:float=[-.53,-.029,.21][band]
		var tone:Color=[tint.darkened(.59),tint,PAPER][band]
		for i in axis.size(): polygon.append(axis[i]+outer[i]*top)
		for i in range(23,0,-1): polygon.append(axis[i]+outer[i]*bottom)
		c.draw_colored_polygon(polygon,Color(tone,alpha))
	var echo:=PackedVector2Array()
	for i in range(4,22): echo.append(axis[i]+outer[i]*1.898)
	c.draw_polyline(echo,Color(PAPER,.91*alpha),1.32,true)

static func sparks(c,p:Vector2,r:float,t:float,tone:Color,damage:bool) -> void:
	if t<0 or t>=1.: return
	var a:=pow(1.-t,1.05)
	var k:=1.-pow(1.-t,2.6)
	wash(c,p,Vector2.ONE*r*1.52,Color(tone,.44*a))
	for i in (15 if damage else 8):
		var d:=X.rotated(i*2.39996+.223)
		var inner:=p+d*r*(.084+k*(.38+.172*(i%3)))
		var end:=p+d*r*(.389+k*(1.+.208*cos(i*5.2)))
		var col:=Color(tone if i%3 else PAPER,a)
		dart(c,inner,end,(.025+.018*(i%3))*r*a,col)
		if i%4==1: star(c,end,r*.085*a,Color(PAPER,a))
	star(c,p,r*(.84 if damage else .55)*a,Color(PAPER,a),.39)

static func shield(c,p:Vector2,r:float,face:float,a:float) -> void:
	var shape:=PackedVector2Array()
	for angle in [Vector2(0,-1),Vector2(.78,-.68),Vector2(.71,.14),Vector2(.46,.55),Vector2(0,.93),Vector2(-.46,.55),Vector2(-.71,.14),Vector2(-.78,-.68)]:
		shape.append(p+r*angle)
	c.draw_colored_polygon(shape,Color("#163654",a*.86))
	var corner:=PackedVector2Array([shape[0],shape[1],shape[2],shape[3],shape[4]])
	c.draw_colored_polygon(corner,Color(BLUE,a*.25))
	shape.append(shape[0])
	c.draw_polyline(shape,Color(BLUE,a),r*.101,true)
	for i in shape.size(): shape[i]=p+(shape[i]-p)*.85
	c.draw_polyline(shape,Color(PAPER,a),r*.031,true)
	star(c,p-Y*.086*r,r*.55,Color(PAPER,a),0.)
	star(c,p+Vector2(face*.671,-.611)*r,r*.288,Color(PAPER,a))

static func seal(c,p:Vector2,r:float,style:String,t:float,col:Color,a:float) -> void:
	var rim:=Color(col,a)
	var white:=Color(PAPER,a)
	ring(c,p,r,rim,t)
	match style:
		"clock","bell":
			for i in 12:
				var d:=X.rotated(i*TAU/12.)
				c.draw_line(p+d*r*.73,p+d*r*.62,white,2.,true)
			c.draw_line(p,p+X.rotated(4.*t-.18)*r*.55,white,3.,true)
			c.draw_line(p,p-Y*r*.38,white,3.,true)
		"seal":
			var wax:=Color("#8f1f35",a)
			var edge:=Color("#ffc38b",a)
			for i in 12:
				c.draw_circle(p+X.rotated(TAU*i/12.)*r*.454,r*.167,wax,true,-1,true)
			c.draw_circle(p,r*.481,wax,true,-1,true)
			c.draw_circle(p,r*.445,edge,false,r*.024,true)
			c.draw_line(p-Y*r*.31,p+Y*r*.29,edge,r*.041,true)
			c.draw_line(p+Vector2(-.263,-.16)*r,p+Vector2(.263,-.16)*r,edge,r*.034,true)
			for side:float in [-1.,1.]:
				var tray:=p+Vector2(side*.214,.097)*r
				dart(c,tray-X*r*.131,tray+X*r*.119,r*.025,edge)
				c.draw_arc(tray,r*.122,0.,PI,14,edge,r*.025,true)
				for end:float in [-1.,1.]: c.draw_line(tray-Y*r*.253,tray+X*r*end*.116,edge,r*.018,true)
			star(c,p-Y*r*.294,r*.126,edge,0.)
		"card","steal":
			var corners:=PackedVector2Array()
			for v in [Vector2(-.34,-.507),Vector2(.34,-.507),Vector2(.34,.507),Vector2(-.34,.507)]:
				corners.append(p+v.rotated(-.38)*r)
			c.draw_colored_polygon(corners,white)
			corners.append(corners[0])
			c.draw_polyline(corners,rim,2.,true)
			var mark:=Color("#9f2c43",a)
			star(c,p,r*.266,mark,-.38)
			star(c,p+(corners[0]-p)*.79,r*.083,mark,-.38)
			star(c,p+(corners[2]-p)*.79,r*.083,mark,-.38)
		"reload","digits":
			for i in 4:
				var d:=X.rotated(i*PI*.5)
				c.draw_line(p+d*r*.54,p+d*r*1.19,white,2.,true)
			star(c,p,r*.29,white,0.)
		_: star(c,p,r*.63,white,.36)

static func feather(c,p:Vector2,r:float,angle:float,tint:Color) -> void:
	var dir:=X.rotated(angle)
	var tilt:=dir.orthogonal()
	var tip:=p+dir*r
	dart(c,p,tip,r*.231,tint)
	dart(c,p,p-dir*r*.64,r*.231,tint)
	c.draw_line(p-dir*r*.91,tip,Color("#9bb67b",tint.a),1.1,true)
	for i in 3:
		var q:=p+dir*r*(.26*i-.38)
		c.draw_line(q,q+(dir*.13+tilt*.17)*r,Color("#9bb67b",tint.a),1.1,true)

static func hue(style:String,foe:bool) -> Color:
	match style:
		"ward","steal","reload","digits":return BLUE
		"heal","feather":return JADE
		"poison","decay":return LIME
		"card","seal","gust":return PLUM
		"chain","clock":return VIOLET
		"ember":return Color("#ff6b2f")
		_:return BLOOD if foe else SUN

static func flight(c,u:Vector2,v:Vector2,t:float,r:float,style:String,tone:Color) -> void:
	if t<0. or t>.37 or u.distance_squared_to(v)<r*r*.163: return
	var travel:=clampf((t-.018)/.124,0.,1.)
	var a:=clampf((.37-t)/.255,0.,1.)
	if travel<=.001: return
	var direction:=(v-u).normalized()
	var face:=signf(direction.x)
	var start:=u+direction*minf(u.distance_to(v)*.038,r*.107)
	var point:=start.lerp(v,travel)
	var tail:=start.lerp(v,clampf(travel-.385,0.,1.))
	if style=="stone":
		point.y-=sin(travel*PI)*r*.614
		tail.y-=sin(maxf(travel-.385,0.)*PI)*r*.614
		dart(c,point,tail,r*.12,Color(tone,.76*a))
		if travel<1.:
			var shape:=PackedVector2Array()
			for i in 8: shape.append(point+X.rotated(i*PI*.25+t*12.)*r*(.172+.039*sin(i)))
			c.draw_colored_polygon(shape,INK)
			shape.append(shape[0])
			c.draw_polyline(shape,Color(PAPER,a),2.,true)
			dart(c,point-Y*.082*r,point+X*.082*r,r*.035,Color(SUN,a))
	elif style=="poison":
		for j in 7:
			var k:=maxf(0.,travel-j*.111)
			var bubble:=start.lerp(v,k)+Y*r*(.32*sin(k*TAU+1.12*j)-.19*sin(PI*k))
			var radius:=r*(.056+.031*sin(2.74*j))
			c.draw_circle(bubble,radius,Color(tone,a*.49),true,-1,true)
			c.draw_arc(bubble,radius,PI*1.174,PI*1.536,8,Color(PAPER,a),1.23,true)
	elif style=="chain":
		var count:=maxi(2,roundi(start.distance_to(point)/13.))
		for i in count:
			var k:=i/float(count)
			var link:=start.lerp(point,k)+Y*sin(PI*k)*r*.25
			c.draw_circle(link,4.,Color(tone,a),false,2.,true)
			c.draw_line(link-direction*4.,link+direction*4.,Color(PAPER,a),1.,true)
	elif style in ["ward","heal","reload","feather","gust","steal","card","clock","seal"]:
		for j in 3: star(c,point-direction*14.*j-Y*18.*sin(travel*PI+j),r*(.109-j*.019),Color(PAPER,a))
	elif style in ["ray","digits"]:
		for i in [-1,0,1]: dart(c,point+Y*i*11.,start+Y*i*17.,r*(.045 if i else .104),Color(tone,a*(.46 if i else 1.)))
		c.draw_line(start,point,Color(PAPER,a),2.73,true)
		star(c,point,r*.209,Color(PAPER,a))
	else:
		for j in 3:
			var y:float=(j-1)*.106*r
			var p:=point-direction*.192*j*r+Y*y
			var end:=start.lerp(tail,.31+j*.19)+Y*y*1.85+X*face*r*.05
			dart(c,p,end,r*(.028 if j!=1 else .084),Color(tone,a*.796))
			if j==1: dart(c,p,end,r*.031,Color(PAPER,a))

static func brush(c,style:String,hit:Dictionary,u:Vector2,v:Vector2,t:float,r:float,face:float,tone:Color) -> void:
	# A one-point move reads as one decisive stroke. Keep the enemy and
	# the number visible even when several basic hits resolve together.
	if style in ["stone","chain"]: flight(c,u,v,t,r,style,tone)
	if style=="ray" and t>.028 and t<.192:
		var travel:=smoothstep(.028,.127,t)
		var end:=u.lerp(v,travel)
		var origin:=u.lerp(v,smoothstep(.073,.192,t))
		dart(c,end,origin,2.3,Color(tone,.76))
		c.draw_line(origin,end,PAPER,1.15,true)
	if t<.07 or t>=.422:return
	var k:=(t-.07)/.352
	var a:=sin(pow(k,.64)*PI)
	var p:=v-Y*r*k*.19
	if hit.hits>0 and hit.loss==0:
		shield(c,p,r*.43,face,a)
		return
	match style:
		"heal":
			for d in [X,Y]: c.draw_line(p-d*r*.29,p+d*r*.29,Color(tone,a),4.,true)
		"ward": shield(c,p+X*r*.46*face,r*.61,face,a)
		"reload","steal","card","seal","clock":
			seal(c,p,r*.53,style,k,tone,a*.89)
		"gust","feather":
			feather(c,p,r*.49,-.81+.5*k,Color(tone,a))
		"poison","decay":
			for j in 3:
				var q:=p+Vector2((j-1)*r*.281,-k*r*.61+.22*r*sin(j*2.))
				c.draw_circle(q,r*.121,Color(tone,a*.64),true,-1,true)
		"bell":
			c.draw_arc(p,(.16+.63*k)*r,0.,TAU,36,Color(tone,a),1.9,true)
		"slice","twin","chain":
			slash(c,p,.80*r,face,-.61,k,tone,a)
		_: pass
	if hit.hits<=0:return
	for n in mini(3,hit.hits):
		var age:=clampf((t-.115-n*.055)/.186,0.,1.)
		if age<=0. or age>=1.:continue
		var origin:=p+Vector2(7.*n,-4.*n)
		for j in 4:
			var d:=X.rotated(j*1.57+.313*n+.252)
			dart(c,origin+d*r*age*.19,origin+d*r*(.33+age*.36),2.1*(1.-age),Color(PAPER,1.-age))

## Motes scatter from the original planted foot, not from the current
## moving sprite. The takeoff trail never slides back as the actor returns.
static func footwork(c,shot:Dictionary,source:Dictionary,t:float,mono:bool)->void:
	if not source.has("foot") or t<.054 or t>=.347:return
	if shot.style not in ["slice","hammer","twin","steal"]:return
	var origin:Vector2=source.foot
	var face:=1. if source.side==0 else -1.
	var width:=minf(93.,source.height*.50)
	var age:=(t-.054)/.293
	var lift:=1.-pow(1.-age,2.1)
	var alpha:=(1.-age)*smoothstep(0.,.13,age)
	var heavy:bool=shot.ap>=3
	var tint:=Color.WHITE if mono else hue(shot.style,source.side==1)
	for i in (8 if heavy else 4):
		var drift:=(.19+.32*cos(i*1.71)+.6*lift)*width
		var p:=origin+Vector2(-face*drift,-sin(age*PI)*width*(.1+.03*(i%4)))
		var size:=1.+float(i%3)
		c.draw_rect(Rect2(p.round(),Vector2(size*1.5,size)),Color(tint,.66*alpha))
	if heavy:
		for i in 3:
			var dot_:Vector2=origin-Vector2(face,-face*.216)*width*(lift+.12*i)-Y*i*4.
			dart(c,dot_,dot_+X*face*width*(.72-.14*i),alpha*1.8,Color(PAPER,.55*alpha))

## The hit flash stays on the floor beneath the victim. Two broken,
## elliptical waves and falling cinders only accompany an unblocked
## three-point (or stronger) hit. The numbers stay readable above them.
static func ground_burst(c,dest:Dictionary,t:float,r:float,tone:Color)->void:
	var age:=(t-.12)/.367
	if age<=0. or age>=1.:return
	var k:=1.-pow(1.-age,2.7)
	var strength:=pow(1.-age,1.5)
	var foot:Vector2=dest.center+Y*dest.height*.496
	var width:=r*(.42+1.48*k)
	wash(c,foot,Vector2(1.33,.32)*width,Color(tone,.42*strength))
	for i in 2:
		var curve:=PackedVector2Array()
		for j in 16:
			var angle:=(.16+.79*j/15.+i)*PI
			curve.append(foot+Vector2(cos(angle),.186*sin(angle))*width)
		c.draw_polyline(curve,Color(tone.lerp(PAPER,.45),.75*strength),1.+2.*strength,true)
	for i in 11:
		var s:=sin(i*6.717+.48)
		var alt:=(.31+.47*absf(cos(i*2.16)))*r
		var p:=foot+Vector2(s*width,-alt*4.*age*(1.-age))
		var unit:=maxf(1.,floor((2.+i%3)*strength))
		c.draw_rect(Rect2(p.round(),Vector2(unit,unit)),Color(PAPER if i%3 else tone,strength))

static func high_sign(c,shot:Dictionary,source:Dictionary,t:float,mono:bool) -> void:
	if source.is_empty() or shot.ap<3 or t>.529:return
	var k:=clampf(t/.529,0.,1.)
	var a:=sin(pow(k,.716)*PI)
	var p:Vector2=source.center
	var r:=minf(102.,source.height*.40)
	var tone:=Color.WHITE if mono else hue(shot.style,source.side==1)
	if shot.get("signature",false) and shot.style=="chain":
		for i in [-1,0,1]:
			var caught:=p+Vector2(.19*i,-.10+.16*abs(i))*r
			var anchor:=Vector2(caught.x+r*i*.56,0.)
			c.draw_line(anchor,caught,Color(PAPER,.74*a),1.,true)
			star(c,caught,6.,Color(BLOOD,a))
	elif shot.style=="clock" and shot.ap==5:
		# The watch grants an ally a full turn. The casting dial loses one
		# revolution while the recipient's smaller hands wind forward.
		var dia:=r*(.78+.49*smoothstep(.0,.79,k))
		var ink:=Color(tone,.76*a)
		c.draw_arc(p,dia,0.,TAU,64,ink,2.1,true)
		c.draw_arc(p,dia*.936,0.,TAU,64,ink,1.,true)
		for j in 48:
			var d:=X.rotated(j*TAU/48.-.11*k)
			var hour:=j%4==0
			c.draw_line(p+d*dia*.936,p+d*dia*(.791 if hour else .889),ink,2. if hour else 1.,true)
		for j in 2:
			var d:=X.rotated(-PI*.5-k*TAU*(1. if j==0 else .25))
			dart(c,p,p+d*dia*(.89 if j==0 else .59),2.8,Color(PAPER,a))
		star(c,p,8.,Color(tone,a))
	elif shot.style=="card":
		for i in [-1,1]:
			var q:=p+Vector2(i*(.31+.36*k),-.21-.51*k)*r
			feather(c,q,r*.253,-1.54+i*.27,Color(tone,a))
	else:
		wash(c,p,Vector2.ONE*r*1.48,Color(tone,a*.25))

static func signature(c,style:String,p:Vector2,r:float,t:float,mono:bool) -> void:
	if t<=0. or t>.44:return
	var k:=t/.44
	var alpha:=sin(pow(k,.58)*PI)
	var white:=Color(PAPER,alpha)
	match style:
		"hammer":
			# A press bears down, then stops at the line of impact.
			var head:=p-Y*r*1.85*(1.-smoothstep(.0,.128,t))
			c.draw_line(head-X*r*.77,head+X*r*.77,Color(INK,alpha),6.,true)
			c.draw_line(head-X*r*.73,head+X*r*.73,Color(Color.WHITE,alpha),2.,true)
			for i in range(-3,4):
				var a:=head+X*r*i*.21
				c.draw_line(a-Y*4.,a-Vector2(.105,.22)*r,Color(INK,alpha),4.,true)
		"clock":
			# The ring itself turns upside down as the two positions switch.
			var orbit:=PackedVector2Array()
			for i in 57:
				var delta:=Vector2(cos(i*TAU/56.),.398*sin(i*TAU/56.))
				orbit.append(p+delta.rotated(k*PI)*r*1.15)
			c.draw_polyline(orbit,Color(SUN,alpha),2.,true)
			c.draw_circle(orbit[0],5.,white,true,-1,true)
		"digits":
			var tint:=Color(JADE,alpha)
			for column in [-1,1]:
				for i in 4:
					var point:=p+Vector2(.86*column,(i-2)*.36+(.6*k-.19))*r
					if (i+column+int(k*6.))%3==0:
						c.draw_line(point-Y*6.,point+Y*6.,tint,2.,true)
					else:
						c.draw_circle(point,4.2,tint,false,1.8,true)
		"ray":
			var h:=smoothstep(.01,.13,t)
			var tip:=p+Y*r*(h*2.42-1.92)
			var eye:=tip-Vector2(.12,1.68)*r
			var trail:=PackedVector2Array()
			for j in 18:
				var f:=j/17.
				trail.append(eye+Vector2(r*.43*sin(f*6.+k*3.)*f,-f*r*1.82))
			c.draw_polyline(trail,Color(BLOOD,alpha),1.7,true)
			c.draw_line(eye,tip,white,2.4,true)
			c.draw_circle(eye,3.6,white,false,1.5,true)
	if mono and style=="hammer":
		for side:float in [-1.,1.]:
			var base:=p+X*r*.77*side
			dart(c,base,base+Vector2(.55*side,.12)*r,3.,Color(INK,alpha))

static func effect(c,shot:Dictionary,aim:Dictionary,source:Dictionary,dest:Dictionary,t:float,mono:bool) -> void:
	var style:String=shot.style
	if style in ["miss","silence"]: return
	var face:float=1. if source.get("side",0)==0 else -1.
	var tone:=Color.WHITE if mono else hue(style,face<0)
	var center: Vector2 = dest.center
	var r:=clampf(dest.height*.34,42.,105.)*minf(.51+shot.ap*.119,1.11)
	var from:Vector2=source.get("center",center)
	if center.x!=from.x:
		var hand:Vector2=source.get("hand",from)
		if (center.x-from.x)*face>0. and absf(center.x-hand.x)>r*.351: from=hand
		face=signf(center.x-from.x)
	if shot.ap<=1:
		brush(c,style,aim,from,center,t,r,face,tone)
		return
	var signature_move:bool=shot.get("signature",false)
	if signature_move and style!="chain":
		signature(c,style,center,r,t,mono)
	elif style=="steal": flight(c,center,from,t,r,style,tone)
	else: flight(c,from,center,t,r,style,tone)
	var k:=clampf((t-.069)/.489,0.,1.)
	if k<=0. or k>=1.:return
	var a:=sin(pow(k,.694)*PI)
	var rise:=1.-pow(1.-k,2.6)
	var p:=center+Vector2(0,(.141-rise*.241)*r)
	var marked:=style in ["clock","bell","steal","card","seal","reload","digits"]
	if marked or style in ["heal","ward","feather","gust","poison","decay"]:
		wash(c,p,Vector2.ONE*r*1.44,Color(tone,a*.293))
	if marked and not (signature_move and style=="clock"):
		seal(c,p,r*(.368+rise*.417),style,k,tone,a)
	elif style=="ward":
		p.x+=face*r*.628
		p.y+=r*.112
		shield(c,p,r*(.34+.224*rise),face,a)
		ring(c,p,r*(.627+.286*rise),Color(tone,a*.72),k)
	elif style in ["heal","feather"]:
		for j in 6:
			var q:=p+Vector2(sin(j*2.134)*.841,1.1-1.924*fmod(k*1.24+j*.279,1.))*r
			if style=="feather": feather(c,q,r*.188,.268*k+j,Color(tone,a))
			else: star(c,q,r*.132,Color(PAPER,a))
		if style=="heal":
			c.draw_circle(p,r*.388,Color("#143638",.76*a),true,-1,true)
			c.draw_circle(p,r*.39,Color(tone,a),false,2.,true)
			for d in [X,Y]: c.draw_line(p-r*d*.234,p+r*d*.234,Color(tone,a),r*.164,true)
	elif style in ["poison","decay"]:
		for j in 8:
			var q:=p+Vector2(.711*sin(j*2.78+k),.98-1.47*fmod(k*.54+j*.37,1.))*r
			c.draw_circle(q,r*(.137+.117*cos(j)),Color(tone,.223*a),true,-1,true)
			c.draw_arc(q,r*(.137+.117*cos(j)),3.271,4.96,12,Color(PAPER,a),1.48,true)
		ring(c,p,r*(.35+rise*.561),Color(tone,a),k)
	elif style=="gust":
		for j in 2: slash(c,p+Y*(j-.5)*r*.289,r*.81,face,.17-.25*j,k,tone,a)
	if aim.hits<=0:return
	var blocked:bool=aim.loss==0
	if blocked: shield(c,p,r*.542,face,a)
	elif shot.ap>=3: ground_burst(c,dest,t,r,tone)
	var hit_time:=t-.107
	for n in mini(3,aim.hits):
		var progress:float=(hit_time-.071*n)/.321
		if progress<0. or progress>=1.: continue
		var impact:=center+Vector2((.143 if n==1 else -.139)*face*r,n*17.-9.)
		var ink:Color=PAPER if mono else (BLUE if blocked else tone)
		if style in ["stone","hammer"]:
			for j in 8:
				var d:=X.rotated(j*.787-.15)
				var q:=impact+d*r*(.276+progress*.838)+Y*r*.686*progress*progress
				var z:=r*.142*(1.-progress)*(.71+.41*cos(j))
				dart(c,q,q+d*z*2.,z*.74,Color("#633544",1.-progress))
				dart(c,q+d*z*1.713,q-d*z*.512,z*.48,Color(PAPER,a))
		elif style=="ray" and not signature_move:
			for j in 4:
				var a0:=j*PI*.5+.186+progress*.52
				c.draw_arc(impact,r*(.416+.512*progress),a0,a0+1.336,18,Color(ink,a),2.4,true)
				var ray:=X.rotated(a0)
				dart(c,impact+ray*r*.521,impact+ray*r*(.961+.329*progress),r*.029,Color(PAPER,a))
		elif style not in ["poison","decay","card","clock","seal","bell","digits","ray"]:
			var angle:float=[-.703,.534,-.31][n]
			slash(c,impact,r*1.072,face,angle,progress,ink,1.-progress*progress)
			if style=="twin": slash(c,impact,r*.835,face,.72,(progress-.155)*1.16,ink,a)
		sparks(c,impact,r*(1.13 if aim.fell else .77),progress,ink,shot.ap>=3 and not blocked)
	if aim.fell:
		for j in 9:
			var d:=X.rotated(j*2.323)
			var q:=center+d*r*(.3+1.19*k)+Y*r*k*k*.45
			feather(c,q,r*(.061+.038*(j%3)),j+3.*k,Color(PAPER,a))

static func word(c,center:Vector2,value:String,font_size:int,col:Color,brush:=false) -> void:
	var font:Font=Gallery.display_font() if brush else ThemeDB.fallback_font
	var dims:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
	var point:=(center+Vector2(-dims.x*.5,(font.get_ascent(font_size)-font.get_descent(font_size))*.5)).round()
	c.draw_string_outline(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,6,Color(INK,col.a))
	c.draw_string(font,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,col)

static func pop(c,hit:Dictionary,dest:Dictionary,t:float,prefs,mono:bool,caption:String,offset:float) -> void:
	if t<.121 or t>.66:return
	var k:=clampf((t-.121)/.539,0.,1.)
	var a:=clampf((1.-k)*3.74,0.,1.)
	var face:=1. if dest.side==0 else -1.
	var h:float=dest.height
	var shift:=minf(h*.469,dest.get("span",200.)*.411)
	var p:Vector2=dest.center+Vector2(face*shift,-h*.124-39.*(1.-pow(1.-k,2.34))-offset)
	p.x=clampf(p.x,56.,c.size.x-56.)
	p.y=maxf(82.,p.y)
	var size:=int(clampf(h*.18,29.,56.)*(1.+.207*sin(minf(k*4.,1.)*PI)))
	var text:=""
	var tone:=PAPER
	if hit.miss:
		text={"怠惰":"Sloth","免伤":"Immune","落空":"Miss","闪避":"Dodge"}.get(caption,caption) if prefs.language=="en" else caption
		size=24
	elif hit.loss>0:
		text="−"+str(hit.loss)
		tone=Color("#ff9a75") if dest.side==0 else PAPER
	elif hit.heal>0:
		text="+"+str(hit.heal)
		tone=JADE
	elif hit.hits>0:
		text=prefs.t("格挡","Block")
		size=24
		tone=BLUE
	if text!="": word(c,p,text,size,Color(PAPER if mono else tone,a))
	var below:=p+Vector2(0,size*.51+13 if text!="" else 0.)
	if hit.hits>1:
		word(c,below,prefs.t("%d 连击","%d hits")%hit.hits,17,Color(PAPER if mono else SUN,a))
		below.y+=23
	if hit.guard!=0:
		word(c,below,prefs.t("盾 ","Guard ")+"%+d"%hit.guard,21,Color(PAPER if mono else BLUE,a))

static func chime(c,shot:Dictionary,source:Dictionary,t:float) -> void:
	if source.is_empty() or t>=.33: return
	var self_hit:bool=shot.aims.has("boss")
	var strong:bool=shot.toll==4
	var hue_:Color=BLUE if self_hit else (BLOOD if strong else SUN)
	var position:Vector2=source.hand
	var k:=t/.33
	var size:float=source.height*(.09 if not strong else .19)
	var radius:=size*(.23+1.27*k)
	var alpha:=1.-smoothstep(.13,1.,k)
	wash(c,position,Vector2.ONE*size,Color(hue_,.6*alpha))
	for i in 2:
		var angle:=PI*i+PI*.25+k*.48
		c.draw_arc(position,radius,angle,angle+PI*.79,20,Color(hue_,alpha),1.6,true)
	if self_hit:
		# A blue ripple doubles back to the source, even if the shield has
		# been spent on the three preceding hits.
		var from:=position-Vector2(size*2.,-.19*size)
		var current:=from.lerp(position,smoothstep(.0,.13,t))
		if t<.19: dart(c,current,from.lerp(current,k),4.,Color(BLUE,alpha))

static func draw(c,clip:Dictionary,state:Dictionary,marks:Dictionary,prefs,mono:bool) -> void:
	var notes:=[]
	var title:=""
	for shot in state.visible:
		var t:float=clip.clock-shot.start
		var source:Dictionary=marks.get(shot.source,{})
		if shot.has("toll"): chime(c,shot,source,t)
		footwork(c,shot,source,t,mono)
		high_sign(c,shot,source,t,mono)
		if shot.title!="" and shot.style!="miss" and t<.427: title=shot.title
		for id in shot.aims:
			if not marks.has(id):continue
			var hit:Dictionary=shot.aims[id]
			effect(c,shot,hit,source,marks[id],t,mono)
			notes.append([id,hit,t,shot.title])
	var levels:={}
	notes.reverse()
	for note in notes:
		var id:String=note[0]
		var offset:float=levels.get(id,0.)
		if note[2]>=.121:
			pop(c,note[1],marks[id],note[2],prefs,mono,note[3],offset)
			levels[id]=offset+27.
	c.set_meta("showing_move",title!="")
	if title!="":
		var label:String=prefs.word(title)
		if prefs.language=="en":
			label={"第四声":"Fourth toll","第四声折返":"Toll reflected","第四声中断":"Toll interrupted"}.get(title,label)
		word(c,Vector2(c.size.x*.5,89),label,23,Color.WHITE if mono else PAPER,prefs.language!="en")
