extends RefCounted
const Clay = preload("res://paper_kiln.gd")
const INK := "353249"
const WOOD := "754445"
const PINE := "28606b"
const TEAL := "369997"
const SEA := "70b7ab"
const GOLD := "e7a341"
const SUN := "ffdb7a"
const SILK := "fff0cc"
const RED := "bc4f3a"
const MELON := "e97548"
const WALL := "eed4a8"
const SLATE := "454f68"

static func pane(m:Clay,x:float,y:float,z:float,width:=.45,height:=.64,shutters:=true) -> void:
	m.box(x,y,z,width+.13,height+.13,.085,WOOD)
	m.box(x,y,z+.05,width+.04,height+.04,.08,INK)
	m.box(x,y,z+.1,width-.05,height-.06,.025,SUN)
	m.box(x,y,z+.12,.04,height,.025,WOOD)
	m.box(x,y+.045,z+.12,width,.035,.025,WOOD)
	m.box(x,y-height*.5-.05,z+.065,width+.22,.087,.22,SILK)
	if shutters:
		for side in [-1.,1.]:
			var wx: float = x+(width*.5+.14)*side
			m.box(wx,y,z+.04,.15,height+.06,.095,PINE,side*.055)
			m.box(wx,y,z+.085,.095,height-.06,.03,TEAL)

static func dial(m:Clay,x:float,y:float,z:float,r:float,clock:=false) -> void:
	m.save(Vector3(x,y,z),r)
	m.coin(0,0,.0,2.25,2.25,.22,WOOD)
	m.coin(0,0,.09,2.,2.,.16,GOLD)
	m.coin(0,0,.2,1.65,1.65,.1,SILK if clock else INK)
	if clock:
		for i in 12:
			var angle := TAU*i/12.
			m.box(.68*cos(angle),.68*sin(angle),.27,.14,.045,.045,INK,angle)
		m.beam(Vector3(0,0,.29),Vector3(.22,.54,.29),.075,.075,INK)
		m.beam(Vector3(0,0,.29),Vector3(-.45,.15,.29),.09,.09,INK)
		m.coin(0,0,.33,.19,.19,.06,RED)
	else:
		m.coin(0,0,.25,1.47,1.47,.05,SUN)
		m.box(0,0,.3,.1,1.5,.05,WOOD)
		m.box(0,0,.3,1.5,.1,.05,WOOD)
	m.restore()

static func flag(m:Clay,x:float,y:float,z:float,color:=RED) -> void:
	m.drum(x,y+.43,z,.044,.95,.044,WOOD)
	m.ball(x,y+.93,z,.12,.12,.12,SUN)
	m.tri(Vector3(x,y+.86,z),Vector3(x,y+.51,z),Vector3(x+.68,y+.76,z-.075),color)

static func bunting(m:Clay,a:Vector3,b:Vector3,dip:float,count:int) -> void:
	m.curve(a,b,dip,.014,WOOD)
	for i in count:
		var t := (i+.45)/count
		var p := a.lerp(b,t)-Vector3.UP*(4.*dip*t*(1.-t))
		var width := (b-a)*(.32/count)
		m.tri(p-width,p+Vector3(.05,-.245,.015),p+width,[RED,SILK,TEAL,GOLD][i%4])

static func house(m:Clay,color:String,roof:String,shop:=false,clock:=false) -> void:
	# Cream plaster, exposed framing, overhanging eaves and individually coloured tile runs.
	m.box(0,.18,0,2.89,.36,2.42,"9e7367")
	m.box(0,1.31,0,2.72,2.31,2.25,color)
	for side in [-1.,1.]:
		m.tri(Vector3(-1.355,2.45,side*1.12),Vector3(1.355,2.45,side*1.12),Vector3(.15,3.55,side*1.12),color)
		for sign_x in [-1.,1.]:
			m.box(sign_x*1.30,1.3,side*1.105,.09,2.36,.11,WOOD)
		m.box(0,1.54,side*1.12,2.76,.09,.1,WOOD)
		m.box(0,2.39,side*1.12,2.76,.09,.1,WOOD)
		pane(m,.72*side,1.98,side*1.12,.53,.53)
		m.save(Vector3(side*1.36,0,0),1.,side*PI*.5)
		pane(m,0,1.82,0,.56,.66)
		pane(m,-.55,.77,0,.44,.52,false)
		m.restore()
		var near := Vector3(.13,3.60,0)
		var far := Vector3(side*1.65,2.31,0)
		m.beam(near,far,.21,2.9,WOOD)
		for j in 5:
			var t := float(j)*.20
			var raised := Vector3(side*.071,.08,0)
			var a := near.lerp(far,t)+raised
			var b := near.lerp(far,t+.217)+raised
			m.beam(a,b,.133,2.95,roof)
			for k in 3:
				var splice := Vector3(0,0,m.r(-1.24,1.24))+raised*.3
				m.beam(a+splice,b+splice,.13,.112,Color(roof).lightened(m.r(.05,.22)).to_html(false))
		m.beam(near+Vector3(0,0,1.49),far+Vector3(0,0,1.49),.081,.056,GOLD)
	m.bar(Vector3(.13,3.72,-1.5),Vector3(.13,3.72,1.5),.118,roof)
	m.box(-.78,3.38,-.35,.41,1.28,.44,"a36350",.08)
	m.box(-.83,3.97,-.35,.56,.17,.54,"703f3e",.08)
	m.box(-.84,4.04,-.35,.38,.09,.35,INK,.08)
	dial(m,.12,2.86,1.165,.315,clock)
	pane(m,-.63,1.97,1.13,.45,.5)
	m.box(-.63,.78,1.18,.82,1.44,.13,WOOD)
	m.box(-.63,.71,1.24,.65,1.34,.085,PINE)
	m.box(-.63,1.035,1.3,.41,.43,.038,SUN)
	m.box(-.63,.42,1.30,.44,.4,.048,TEAL)
	m.ball(-.415,.65,1.34,.086,.086,.086,GOLD)
	for step in 3:
		m.box(-.63,.105-step*.042,1.39+step*.18,.97+step*.12,.15,.27,"cca57f")
	pane(m,.63,.89,1.15,.74,.65,false)
	if shop:
		for i in 9:
			var x := (i-4)*.312
			var dye := SILK if i%2 else roof
			m.box(x,1.52,1.55,.312,.075,.84,dye,0.,0.,.285)
			m.box(x,1.305,1.96,.312,.166,.05,dye)
			m.ball(x,1.226,1.962,.31,.18,.048,dye,0,8)
		for side in [-1,1]: m.drum(side*1.23,.69,1.88,.08,1.39,.08,WOOD)
		m.box(.55,.36,1.73,1.21,.72,.58,WOOD)
		m.box(.55,.755,1.72,1.31,.1,.67,GOLD)
		for i in 6:
			m.ball(.065+i*.2,.9,1.71,.187,.23,.18,[RED,SUN,SEA][i%3])
	else:
		for i in 4:
			m.box(.32+i*.21,.48,1.43,.16,.49,.14,[TEAL,WALL,MELON,GOLD][i])
		m.box(.62,.36,1.51,.96,.21,.14,WOOD)

static func tower(m:Clay,paint:String,roof:String) -> void:
	m.drum(0,1.42,0,1.95,2.84,1.95,paint,.81,12)
	m.drum(0,.23,0,2.12,.44,2.12,"806768",.95,12)
	for i in 6:
		m.save(Vector3.ZERO,1.,i*TAU/6.)
		pane(m,0,2.15,.83,.36,.57,false)
		m.restore()
	m.drum(0,2.82,0,2.12,.23,2.12,WOOD)
	m.drum(0,3.24,0,2.72,.73,2.72,roof,.57,14)
	m.drum(.05,3.82,0,1.6,.60,1.6,roof,.57,14,-.14)
	m.drum(.19,4.47,0,.95,.98,.95,roof,.04,14,-.22)
	m.ball(.29,4.99,0,.23,.23,.23,SUN)
	flag(m,.29,4.99,0)

static func lamp(m:Clay,x:float,y:float,z:float,h:=1.8) -> void:
	m.drum(x,y+h*.5,z,.089,h,.089,INK,.75)
	m.drum(x,y+.18,z,.20,.36,.20,INK,.55)
	m.drum(x,y+h,z,.38,.08,.38,GOLD)
	m.drum(x,y+h+.23,z,.25,.40,.25,SUN,1.35,6)
	m.drum(x,y+h+.5,z,.54,.23,.54,INK,.07,6)
	m.ball(x,y+h+.645,z,.103,.103,.103,GOLD)

static func bird(m:Clay) -> void:
	# A crowned postal rook; the circular holes are a row of lit mail slots.
	m.ball(0,1.15,0,2.41,2.72,2.08,SILK,0,18)
	m.ball(0,2.16,0,1.34,1.93,1.56,SILK,-.17,16)
	m.ball(.20,2.86,0,1.13,1.13,1.25,SILK,0,18)
	for side in [-1.,1.]:
		m.ball(-.60,1.26,side*.71,1.5,1.63,.56,SLATE,.52)
		m.ball(.36,2.95,side*.56,.125,.146,.078,INK)
		m.ball(.39,2.98,side*.596,.039,.042,.019,SILK)
		m.ball(.18,2.77,side*.59,.24,.10,.051,"eea684")
	m.bar(Vector3(.58,2.92,0),Vector3(1.08,3.2,0),.188,GOLD,8,.05)
	m.bar(Vector3(.62,2.80,0),Vector3(1.09,2.87,0),.125,GOLD,8,.04)
	m.drum(.17,3.40,0,.70,.2,.68,GOLD,1.13,8)
	for i in 6:
		var axis := Vector3(cos(TAU*i/6.),0,sin(TAU*i/6.))
		m.bar(Vector3(.17,3.45,0)+axis*.30,Vector3(.17,3.84,0)+axis*.52,.144,GOLD,5,.02)
	for i in 7:
		var a := -.79+.255*i
		m.ball(.74*sin(a),2.14,.856*cos(a),.106,.143,.10,INK)
	m.arc(0,1.56,1.044,.155,.155,.034,GOLD,0,TAU,12)
	m.coin(0,1.56,1.025,.117,.117,.05,RED)

static func locomotive(m:Clay) -> void:
	m.box(0,.54,0,6.4,.28,1.62,INK)
	m.box(0,.702,0,6.28,.10,1.73,RED)
	for i in 13:
		m.box((i-6)*.54,.014,0,.29,.1,2.18,WOOD)
	for side in [-1.,1.]: m.box(0,.102,side*.64,7.25,.135,.105,SLATE)
	m.bar(Vector3(-1.45,1.42,0),Vector3(2.7,1.42,0),.72,"315865",18)
	for x in [-1.18,.05,1.67,2.68]:
		m.bar(Vector3(x,1.42,0),Vector3(x+.09,1.42,0),.75,GOLD,18)
	m.box(-2.115,1.64,0,1.84,1.98,1.82,PINE)
	m.box(-2.115,2.73,0,2.19,.16,2.03,RED)
	m.box(-2.115,2.85,0,2.0,.09,1.8,MELON)
	for side in [-1,1]:
		m.save(Vector3(-2.08,0,side*.93),1.,PI if side<0 else 0.)
		for x in [-.39,.39]: pane(m,x,2.,0,.51,.73,false)
		m.box(0,1.38,.04,1.75,.062,.08,GOLD)
		m.restore()
		for i in 5:
			var x := (i-2)*1.205
			m.coin(x,.56,side*.856,.95,.95,.14,INK)
			m.coin(x,.56,side*.956,.756,.756,.094,RED)
			for k in 4:
				m.box(x,.56,side*1.022,.71,.06,.05,GOLD,PI*.25*k)
			m.coin(x,.56,side*1.049,.231,.231,.061,INK)
		m.box(0,.473,side*1.096,5.038,.098,.06,SILK)
		m.bar(Vector3(-1.34,1.33,side*.78),Vector3(2.59,1.33,side*.78),.046,GOLD)
	m.drum(1.9,2.36,0,.475,.83,.475,INK,1.47)
	m.drum(1.9,2.775,0,.79,.112,.79,GOLD)
	m.drum(1.9,2.849,0,.575,.06,.575,INK)
	m.drum(-.26,2.24,0,.52,.46,.52,RED)
	m.ball(-.26,2.48,0,.56,.33,.56,GOLD)
	m.bar(Vector3(2.71,1.42,0),Vector3(2.97,1.42,0),.589,INK,16)
	m.bar(Vector3(2.98,1.42,0),Vector3(3.08,1.42,0),.233,SUN,16)
	for j in range(-3,4):
		m.beam(Vector3(2.96,.66,j*.225),Vector3(3.42,.17,j*.257),.12,.13,RED)

static func smoke(m:Clay,x:float,y:float,z:float,size:float) -> void:
	# Pack a per-puff time offset into the vertex tint for the plume shader.
	for i in 11:
		var r := m.r(.242,.349)*size
		var stamp := Color(float(i)/11.,size*.72,0.).to_html(false)
		m.ball(x+m.r(-.064,.064),y+.14*size,z+r*.15,r*1.31,r,r,stamp,0.,9)
