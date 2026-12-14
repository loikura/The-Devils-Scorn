extends RefCounted
## Walkable maquettes. Decorations stay on their parent footprints. The host
## builds the meshes and expands footprints by the walker's collision radius.
const WHITE:="e3daca"
const STONE:="807582"
const INK:="252230"
const SHADE:="433b4c"
const IRON:="5f6573"
const GLINT:="a9a1a0"
const BRASS:="b6804a"
const GOLD:="e6b768"
const WARM:="ffe4a5"
const RED:="813446"
const BERRY:="522637"
const OAK:="693f39"
const CEDAR:="966149"
const TEAL:="35575b"
const PEACOCK:="508486"
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

var m
var blocks:Array

static func build(id:String, mason, barriers:Array)->void:
	var town:=new()
	town.m=mason
	town.blocks=barriers
	match id:
		"借火驿道":town._station()
		"无针钟楼":town._clock()
		"昨日法庭":town._court()
		"不散场马戏团":town._circus()
		"失页书库":town._archive()
		"赊命酒馆":town._inn()
		"断旗军营":town._camp()
		"黑蜡陈列馆":town._wax()
		"沉井铸币厂":town._mint()
		_:push_warning("Unknown district "+id)

func block(x:float,z:float,w:float,d:float)->void:
	blocks.append(Rect2(x-w*.5,z-d*.5,w,d))

func slab(x:float,z:float,w:float,d:float,h:float,c:String)->void:
	block(x,z,w,d)
	m.box(x,h*.5,z,w,h,d,c)

func rug(x:float,z:float,w:float,d:float,cloth:String,edge:String)->void:
	m.box(x,.019,z,w,.012,d,cloth)
	for side in [-1.,1.]:
		m.box(x+(w*.5-.12)*side,.029,z,.04,.006,d-.18,edge)
		m.box(x,.029,z+(d*.5-.12)*side,w-.18,.006,.04,edge)
		for k in int(w/.16):
			m.box(x-w*.5+.08+.16*k,.019,z+d*side*.5,.054,.017,.19,edge)

func floor_ring(x:float,z:float,r:float,width:float,ink:String)->void:
	var start:=Vector3(x+r,.036,z)
	for i in range(1,49):
		var angle:=TAU*i/48.
		var finish:=Vector3(x+r*cos(angle),.036,z+r*sin(angle))
		m.bar(start,finish,width,ink,4)
		start=finish

func column(x:float,z:float,h:float,w:=.6,c:=STONE)->void:
	block(x,z,w*1.33,w*1.33)
	m.drum(x,h*.5,z,w,h,w,c,.87,8)
	for p in [.12,.32,h-.29,h-.071]:
		m.drum(x,p,z,w*1.33,.135,w*1.33,SHADE,1.,8)
		m.drum(x,p+.074,z,w*1.22,.037,w*1.22,BRASS,1.,8)
	for a in [-.29,.29]:
		m.box(x+a*w,h*.5,z+.408*w,.048,h-.72,.07,GLINT)

func candle(x:float,y:float,z:float,h:=.30)->void:
	m.drum(x,y+h*.5,z,.126,h,.126,WHITE,.94,6)
	m.drum(x,y+h+.10,z,.103,.21,.103,WARM,.015,6)

func arch(x:float,y:float,z:float,w:float,h:float,c:String,trim:String)->void:
	var r:=w*.5
	var sh:=h-r
	m.box(x,y+sh*.5,z,w,sh,.134,c)
	m.coin(x,y+sh,z,w,w,.138,c,20)
	m.arc(x,y+sh,z+.076,r,r,.062,trim,0.,PI,16)
	for side in [-1.,1.]:
		m.box(x+r*side,y+sh*.5,z+.069,.118,sh,.141,trim)
	m.box(x,y,z+.06,w+.3,.124,.21,trim)

func flag(x:float,y:float,z:float,w:float,h:float,c:String)->void:
	m.bar(Vector3(x-.68*w,y,z),Vector3(x+.68*w,y,z),.05,BRASS)
	m.box(x,y-h*.417,z,w,h*.835,.057,c)
	m.tri(Vector3(x-w*.5,y-h*.83,z),Vector3(x+w*.5,y-h*.83,z),Vector3(x,y-h,z),c)
	m.box(x,y-.38*h,z+.047,w*.38,w*.38,.038,GOLD,.7854)
	m.box(x,y-.38*h,z+.07,w*.22,w*.22,.029,c,.7854)
	for side in [-1.,1.]:
		m.box(x+.436*w*side,y-.416*h,z+.037,.038,h*.832,.026,BRASS)

func crates(x:float,z:float,high:bool)->void:
	var n:=3 if high else 2
	block(x,z,2.24,1.11)
	for i in n:
		m.save(Vector3(x+[-.56,.56,-.31][i],.475 if i<2 else 1.437,z))
		m.box(0,0,0,1.046,.938,1.041,OAK)
		for s in [-1.,1.]:
			m.box(.446*s,0,0,.108,.96,1.082,CEDAR)
			m.box(0,.411*s,.534,1.,.093,.065,CEDAR)
			m.box(0,0,.532,.086,1.164,.059,CEDAR,s*.846)
			m.box(0,.477,s*.405,1.074,.061,.088,IRON)
		m.restore()

func gear(x:float,y:float,z:float,r:float,teeth:int,paint:String)->void:
	m.arc(x,y,z,r,r,.115*r,paint,0.,TAU,teeth*2)
	m.arc(x,y,z+.034,r*.815,r*.815,.042*r,SHADE,0.,TAU,teeth*2)
	for i in teeth:
		m.save(Vector3(x,y,z),r,0.,TAU*i/teeth)
		m.box(0,1.108,0,2.97/teeth,.211,.20,paint)
		if i%3==0:m.box(0,.44,0,.113,.887,.146,paint)
		m.restore()
	m.coin(x,y,z,.473*r,.473*r,.494*r,IRON,12)
	m.coin(x,y,z+.26*r,.244*r,.244*r,.057*r,GOLD,8)

# Track 9. Boiler runs along X. Walk into the open waiting room below.
func _station()->void:
	for i in 32:m.box(-11.58+i*.75,.038,-8.38,.21,.076,2.677,OAK)
	for s in [-1.,1.]:m.box(0,.102,-8.38+.988*s,24.,.086,.106,IRON)
	block(1.,-8.38,16.525,3.295)
	m.save(Vector3(.0,0.,-8.38))
	m.box(.75,1.195,0.,16.,.376,2.472,INK)
	m.box(.77,1.346,1.25,16.19,.143,.126,BRASS)
	for i in [-6.292,-4.877,-1.82,1.615,3.66,5.705,7.61]:
		var r:=.664 if i<0 or i>7. else .978
		for s in [-1.,1.]:
			m.coin(i,r+.12,1.133*s,r*2.,r*2.,.232,INK,20)
			m.arc(i,r+.12,1.279*s,r*.843,r*.843,.062,BRASS,0.,TAU,20)
			for j in 5:m.box(i,r+.12,1.261*s,.073,r*1.685,.102,IRON,j*PI/5.)
			m.coin(i,r+.12,1.331*s,.32,.32,.171,GLINT,12)
	m.beam(Vector3(1.618,.89,1.46),Vector3(5.706,.89,1.46),.152,.106,GLINT)
	m.beam(Vector3(1.618,.89,1.528),Vector3(3.78,1.779,1.528),.126,.102,BRASS)
	m.bar(Vector3(.447,2.599,0),Vector3(7.44,2.599,0),1.138,TEAL,20)
	for i in 5:
		var u:=.62+i*1.597
		m.bar(Vector3(u,2.599,0),Vector3(u+.12,2.599,0),1.197,BRASS,20)
	m.bar(Vector3(7.44,2.599,0),Vector3(7.81,2.599,0),1.207,INK,20,.81)
	m.bar(Vector3(7.774,2.599,0),Vector3(7.961,2.599,0),.812,IRON,20)
	m.box(4.09,2.837,1.14,6.475,.088,.091,BRASS)
	m.drum(6.683,4.213,0,.769,1.35,.769,INK,1.42)
	m.drum(6.683,4.937,0,1.328,.223,1.328,BRASS)
	m.drum(6.683,5.067,0,1.187,.127,1.187,INK)
	for u in [1.624,3.46]:
		m.drum(u,3.722,0,.941,1.038,.941,BRASS,.77)
		m.ball(u,4.222,0,.757,.44,.757,GOLD)
	m.box(-1.185,2.836,0.,3.352,2.884,2.438,RED)
	m.box(-1.185,4.355,0.,3.752,.19,2.817,INK)
	m.box(-1.185,4.257,1.341,3.729,.075,.101,BRASS)
	for u in [-2.143,-1.184,-.222]:
		arch(u,2.593,1.22,.676,1.294,WARM,BRASS)
		m.box(u,3.134,1.329,.04,1.088,.048,INK)
	m.box(-5.187,1.918,0.,4.054,1.108,2.315,TEAL)
	for u in range(12):m.ball(-6.788+u*.292,2.389,0,.933,m.r(.54,.972),1.95,INK,0.,7)
	m.restore()
	# Ticket office, with an accessible gap at its right.
	slab(-7.63,-3.571,6.541,.254,3.17,TEAL)
	block(-7.63,-3.381,6.543,.624)
	slab(-10.744,-1.05,.304,4.99,2.61,TEAL)
	for i in 3:arch(-9.531+i*1.984,1.192,-3.397,1.426,1.774,WARM,OAK)
	slab(-8.589,1.337,4.337,.637,1.113,OAK)
	m.box(-8.59,1.153,1.337,4.519,.142,.812,CEDAR)
	for x in [-10.217,-6.971]:candle(x,1.225,1.272)
	crates(1.21,2.16,false)
	crates(6.495,-.452,true)
	crates(8.858,-.452,false)
	for i in [-1.,1.]:
		column(i*10.58,-5.947,3.432,.434,IRON)
		m.ball(i*10.58,3.54,-5.947,.57,.712,.57,WARM)

func _bell(x:float,z:float,y:float,sz:float)->void:
	m.save(Vector3(x,y,z),sz)
	m.drum(0.,.226,0.,1.662,.35,1.662,BRASS,.75,14)
	m.drum(0.,.805,0.,1.246,.832,1.246,BRASS,.763,14)
	m.drum(0.,1.354,0.,.978,.289,.978,BRASS,.437,14)
	m.drum(0.,.086,0.,1.758,.128,1.758,GOLD)
	m.drum(0.,1.105,0.,1.102,.127,1.102,INK)
	m.ball(0.,-.115,0.,.49,.487,.49,SHADE)
	m.restore()

func _clock()->void:
	slab(0,-9.15,8.3,1.32,7.683,STONE)
	block(0,-8.36,6.6,.435)
	for s in [-1.,1.]:
		column(s*3.521,-8.176,8.278,.876)
		m.drum(s*3.521,9.147,-8.176,1.489,1.843,1.51,INK,.021,8)
		m.box(s*2.45,4.12,-8.393,.154,6.933,.288,BRASS)
	m.coin(0,5.14,-8.334,5.46,5.46,.486,INK,48)
	m.coin(0,5.14,-8.053,5.027,5.027,.124,WHITE,48)
	for r in [2.444,1.891,.523]:m.arc(0,5.14,-7.936,r,r,.056,BRASS,0.,TAU,48)
	for i in 60:
		m.save(Vector3(0,5.14,-7.93),1.,0.,TAU*i/60.)
		m.box(0,2.165,0,.123 if i%5==0 else .046,.414 if i%5==0 else .114,.089,INK)
		m.restore()
	m.coin(0,5.14,-7.973,.321,.321,.153,SHADE)
	for axis in [Vector3(-7.13,2.918,-6.07),Vector3(-9.73,1.259,-5.743)]:
		m.box(axis.x,axis.y*.5,-6.481,.41,axis.y,.273,SHADE)
		m.bar(Vector3(axis.x,axis.y,-6.491),axis,.117,INK)
	gear(-7.13,2.918,-6.07,2.38,21,BRASS)
	gear(-9.73,1.259,-5.743,1.012,12,IRON)
	block(-7.43,-6.052,6.67,1.317)
	for i in [0,1,2]:
		var x:float=4.98+i*2.46
		for j in [-1.,1.]:column(x+j*1.072,-5.677,4.31,.28,OAK)
		m.box(x,4.269,-5.677,2.46,.27,.386,OAK)
		m.bar(Vector3(x,2.776,-5.677),Vector3(x,4.25,-5.677),.051,INK)
		_bell(x,-5.677,1.671-i*.273,.745+i*.079)
		slab(x,-5.677,2.251,1.46,.36,SHADE)
	for side in [-1.,1.]:
		rug(side*5.111,.818,2.712,8.381,TEAL,BRASS)
		slab(side*7.837,2.111,1.974,2.149,.217,IRON)
		_bell(side*7.837,2.111,.378,.848)
	slab(-.76,.64,3.419,3.374,.187,SHADE)
	m.drum(-.76,.218,.64,3.38,.116,3.38,IRON)
	m.drum(-.76,.288,.64,2.97,.122,2.97,INK)
	for i in 12:
		m.save(Vector3(-.76,.371,.64),1.,i*TAU/12.)
		m.box(0,0,1.187,.125,.133,.524,GOLD)
		m.restore()

func _court()->void:
	slab(0,-9.574,23.68,.474,5.25,STONE)
	for i in 7:
		var x:=i*3.42-10.26
		column(x,-9.02,5.654,.59,WHITE)
		if i<6:arch(x+1.711,.936,-9.279,2.22,3.843,TEAL,BRASS)
	m.box(0,5.676,-9.,23.72,.23,1.19,GLINT)
	rug(0,-1.,3.667,15.681,RED,GOLD)
	block(0,-8.164,.16,.16)
	slab(0,-6.55,7.88,1.38,1.723,OAK)
	m.box(0,1.752,-6.55,8.22,.126,1.651,CEDAR)
	for j in range(-4,5):
		m.box(j*.848,.9,-5.842,.735,1.26,.092,CEDAR)
		m.box(j*.848,.9,-5.777,.486,.793,.066,OAK)
	for s in [-1.,1.]:
		flag(s*6.832,5.525,-8.55,1.44,3.98,RED)
		for i in 3:
			var z:=i*2.33-2.77
			slab(s*7.,z,5.847,.795,.501,OAK)
			m.box(s*7.,.77,z-.263,5.847,.723,.127,CEDAR)
			m.box(s*7.,1.178,z-.254,6.041,.079,.216,BRASS)
		for j in 3:candle(3.29*s,1.835,-6.926+j*.366,.573-j*.127)
		var x:float=s*1.979
		m.drum(x,3.517,-8.163,1.62,.189,1.62,BRASS,1.214,16)
		for j in [-1.,1.]:
			m.bar(Vector3(x+j*.816,3.562,-8.163),Vector3(x,4.976,-8.163),.038,GOLD)
	m.bar(Vector3(-2.31,4.965,-8.16),Vector3(2.31,4.965,-8.16),.104,BRASS)
	m.drum(0,3.654,-8.164,.167,4.612,.167,GOLD)
	m.coin(0,4.966,-8.142,.622,.622,.345,BRASS)
	slab(.421,.879,2.113,1.046,1.098,OAK)
	m.box(.42,1.144,.91,2.29,.161,1.249,BRASS)
	m.box(.427,1.242,.856,1.561,.027,.858,WHITE,0.,-.124)
	m.coin(.524,.84,1.433,.461,.461,.092,BRASS)

func _circus()->void:
	rug(-1.147,5.,2.447,8.,BERRY,GOLD)
	m.drum(0,.013,-1.41,13.74,.022,13.74,RED,1.,48)
	for r in [6.62,6.35,2.336]:floor_ring(0,-1.41,r,.031,GOLD)
	for i in 18:
		m.save(Vector3(0,.042,-1.41),1.,TAU*i/18.)
		m.tri(Vector3(-.353,0,2.226),Vector3(.353,0,2.226),Vector3(0.,0,4.976),GOLD if i%2==1 else BERRY)
		m.restore()
	for i in range(-1,2):
		var x:=i*6.598
		slab(x,-8.917,6.44,.423,4.547,RED)
		block(x,-8.721,4.173,.676)
		arch(x,0.,-8.64,3.394,4.136,INK,GOLD)
		for s in [-1.,1.]:
			column(x+s*2.599,-8.471,4.764,.517,WHITE)
			for j in 4:
				m.ball(x+s*1.888,.547+j*.722,-8.561,.166,.166,.166,WARM,0.,7)
		# Folded stage canopy, frosting and hanging bulbs.
		for k in range(-4,5):
			var u:=x+k*.72
			var c:=WHITE if k%2==0 else RED
			m.tri(Vector3(x,7.288,-8.743),Vector3(u-.367,4.612,-7.763),Vector3(u+.367,4.612,-7.763),c)
			m.coin(u,4.601,-7.766,.72,.807,.239,c)
			m.ball(u,4.187,-7.743,.114,.171,.124,WARM,0.,6)
		m.drum(x,7.612,-8.746,.089,1.434,.089,GOLD)
		m.tri(Vector3(x,8.266,-8.76),Vector3(x,7.566,-8.76),Vector3(x+1.22,8.102,-8.76),RED)
	for i in [-1,0,1]:
		var x:float=i*4.055
		var z:float=-1.483+cos(PI*i)*1.064
		block(x,z,1.746,1.746)
		m.drum(x,.399,z,1.68,.788,1.68,WHITE,.98)
		for y in [.102,.745]:m.drum(x,y,z,1.782,.123,1.782,BRASS)
		for j in 12:
			m.save(Vector3(x,.394,z),1.,j*PI/6.)
			m.box(.0,.0,.818,.306,.306,.051,RED,PI*.25)
			m.restore()
	for x in [-8.392,8.392]:
		crates(x,2.889,false)
		crates(x,-3.732,true)

func shelf(x:float,z:float,w:float,h:int)->void:
	var tall:=h*.62+.171
	slab(x,z,w,.847,tall,OAK)
	for side in [-1.,1.]:
		m.box(x+side*(w*.5-.061),.5*tall,z+.408,.137,tall,.306,CEDAR)
	for i in h:
		var y:=i*.62+.127
		m.box(x,y,z+.448,w,.057,.271,BRASS)
		var left:=x-.5*w+.155
		while left<x+.5*w-.376:
			var d:float=m.r(.114,.246)
			var high:float=m.r(.36,.548)
			m.box(left+.5*d,y+high*.5+.033,z+.466,d-.013,high,.213,m.pick([TEAL,RED,WHITE,SHADE,PEACOCK]))
			var stripe:=Vector3(left+.014,y+high*.666,z+.577)
			var edge:=stripe+X*(d-.028)
			m.quad(stripe,edge,edge+Y*.03,stripe+Y*.03,BRASS)
			left+=d
	m.box(x,tall,z,w+.086,.128,1.208,CEDAR)

func _archive()->void:
	for i in 3:
		var x:=i*7.68-7.68
		shelf(x,-9.204,7.215,8)
		shelf(x,-4.743+1.393*i,4.382,3 if i==1 else 4)
		m.box(x,1.989 if i==1 else 2.61,-4.71+1.393*i,.49,.082,.78,WHITE)
		shelf(x+1.,3.377 if i!=2 else 1.465,4.679,2)
	for x in [-3.823,3.823]:
		column(x,-8.742,5.734,.577)
	for x in [-10.69,10.69]:
		shelf(x,6.193,2.,3)
	for i in 23:
		m.box(m.r(-6.8,6.8),.033+i*.00041,m.r(-6.,6.),.302,.015,.41,WHITE,0.,m.r(-2.,2.))
	for x in [-.812,.812]:m.box(x,2.412,-7.72,.073,4.988,.11,BRASS,0.,0.,-.134)
	for j in 11:m.box(0,.23+.412*j,-7.434-.054*j,1.674,.071,.077,CEDAR)
	block(0.,-7.773,1.768,1.114)

func _inn()->void:
	slab(-.1,-9.7,23.687,.287,4.89,OAK)
	block(0,-9.415,23.679,.6)
	block(-2.418,-9.113,8.728,.506)
	for x in [-10.,-6.,-2.,2.,6.,10.]:column(x,-9.351,4.874,.434,CEDAR)
	for x in [-8.,-4.,4.,8.]:arch(x,1.282,-9.51,2.275,2.793,BRASS,INK)
	m.box(0.,4.798,-9.18,23.84,.336,.645,CEDAR)
	for i in 4:
		m.box(-2.418,.847+i*.836,-9.113,8.728,.1,.492,INK)
		for j in 15:bottle(-6.34+j*.539,.897+i*.836,-9.081)
	slab(-2.511,-5.484,9.447,1.226,1.268,OAK)
	m.box(-2.511,1.309,-5.484,9.713,.137,1.505,CEDAR)
	for i in 12:
		var x:=i*.788-6.848
		m.box(x,.615,-4.83,.077,1.22,.138,BRASS)
		if i%2==0:bottle(x,1.386,-5.528)
		else:candle(x,1.386,-5.528)
	for i in range(3):
		var x:float=-6.5+i*6.628
		var z:float=1.523+sin(i*2.)*2.617
		block(x,z,2.63,2.63)
		m.drum(x,.415,z,.51,.83,.51,OAK)
		m.drum(x,.87,z,2.536,.138,2.536,CEDAR,1.,20)
		candle(x,.935,z)
		for s in [-1.,1.]:
			bottle(x+s*.593,.938,z+.22*s)
			m.drum(x+.249*s,.952,z-.624*s,.619,.038,.619,WHITE,1.,12)
		for j in range(3):
			var q:=x+1.564*sin(j*TAU/3.)
			var t:=z+1.564*cos(j*TAU/3.)
			m.drum(q,.254,t,.246,.482,.246,OAK)
			m.drum(q,.528,t,.813,.143,.813,RED)
			block(q,t,.767,.767)
	for x in [5.351,7.259,9.159]:
		block(x,-8.243,1.931,2.474)
		m.coin(x,1.168,-8.243,1.91,1.91,2.081,CEDAR,16)
		m.arc(x,1.168,-7.2,.827,.827,.09,INK,0.,TAU,16)
		m.coin(x,1.104,-7.106,.243,.243,.334,GOLD,10)
		m.box(x,.146,-8.232,1.728,.285,1.891,INK)
	for i in 7:m.box(6.049,.038,-5.491+i*.271,2.483,.061,.253,OAK)
	m.box(6.049,.086,-4.673,2.466,.05,.109,BRASS)
	m.arc(6.049,.088,-4.006,.126,.065,.019,GOLD,0.,PI,8)

func bottle(x:float,y:float,z:float)->void:
	var c:String=m.pick([RED,TEAL,PEACOCK,BRASS])
	m.drum(x,y+.156,z,.207,.319,.207,c,.923,7)
	m.drum(x,y+.343,z,.19,.073,.19,c,.445,7)
	m.drum(x,y+.437,z,.077,.126,.077,c,1.,7)
	m.drum(x,y+.166,z,.217,.093,.217,WHITE,.993,7)

func _camp()->void:
	for i in 42:
		var h:float=m.r(1.71,2.704)
		m.drum(-11.48+i*.557,h*.5,-9.705,.482,h,.482,OAK,.854,7)
		m.drum(-11.48+i*.557,h+.241,-9.705,.413,.493,.413,CEDAR,.023,7)
	block(0,-9.733,23.76,.595)
	slab(0,-9.47,23.49,.161,1.315,OAK)
	for s in [-1.,1.]:
		var x:float=s*7.46
		for j in [-1.,1.]:
			var edge:float=x+j*2.99
			m.quad(Vector3(x,4.723,-9.12),Vector3(x,4.723,-3.922),Vector3(edge,.03,-3.922),Vector3(edge,.03,-9.12),TEAL if s<0. else RED)
			m.tri(Vector3(x,4.723,-9.122),Vector3(x,0.,-9.122),Vector3(edge,0.,-9.122),BERRY)
			m.tri(Vector3(x,4.723,-3.921),Vector3(x+j*1.311,0.,-3.921),Vector3(edge,0.,-3.921),CEDAR)
			block(x+j*2.111,-6.495,1.804,5.201)
			m.bar(Vector3(x,4.734,-3.882),Vector3(edge,.05,-3.882),.067,GOLD)
			m.bar(Vector3(x,4.734,-6.55),Vector3(edge,.05,-6.55),.044,BRASS)
		m.bar(Vector3(x,4.716,-9.324),Vector3(x,4.716,-3.57),.106,OAK)
		crates(x,2.231,true)
	slab(-.695,.379,1.678,1.676,.281,IRON)
	m.bar(Vector3(-.695,0.,.379),Vector3(-1.59,5.762,.379),.105,OAK)
	for i in 11:
		var h:=5.541-.195*i
		var l:=1.624+sin(i*.712)*.786
		m.box(-1.56+l*.5+.03*i,h,.365,l,.23,.064,RED)
		m.box(-1.16+.03*i,h,.427,.077,.207,.032,GOLD)
	for i in 3:
		var x:=i*1.58-1.88
		var z:=-6.043+cos(i*PI)*.419
		block(x,z,1.397,1.397)
		m.drum(x,.679,z,1.434,1.223,1.434,RED)
		for y in [.11,1.29]:m.drum(x,y,z,1.52,.123,1.52,BRASS)
		m.drum(x,1.372,z,1.38,.061,1.38,WHITE)
		for j in 8:
			m.save(Vector3(x,.674,z),1.,j*PI*.25)
			m.box(0.,0.,.69,.047,1.24,.047,WHITE,(-1. if j%2 else 1.)*.43)
			m.restore()

func effigy(x:float,z:float,s:float,pose:int)->void:
	block(x,z,1.804*s,1.804*s)
	m.save(Vector3(x,0,z),s)
	m.drum(0,.155,0,1.79,.311,1.79,SHADE,.84,8)
	m.drum(0,.452,0,1.27,.359,1.27,STONE,1.,8)
	m.drum(0,.612,0,1.53,.079,1.53,BRASS,1.,8)
	m.box(0,.465,.669,.672,.246,.068,GOLD)
	m.drum(0,1.208,0,1.22,1.199,1.22,INK,.51,12)
	m.drum(0,1.845,0,.578,.469,.578,INK,1.604)
	m.ball(0,2.427,.054,.657,.723,.622,INK)
	m.ball(0,2.429,.261,.526,.617,.323,GLINT)
	for j in [-1.,1.]:
		m.box(j*.116,2.47,.416,.11,.049,.04,INK,j*.184)
		var h:float=[1.63,2.338,2.941][posmod(pose+(1 if j>0 else 0),3)]
		var hand:=Vector3(j*.677,h,.34)
		m.bar(Vector3(j*.245,1.981,0),hand,.176,INK,8,.627)
		m.ball(hand.x,h,.342,.195,.25,.183,WHITE)
	for k in range(8):
		var a:=TAU*k/8.
		var d:float=m.r(.127,.711)
		m.drum(.39*sin(a),1.708-d*.5,.39*cos(a),.101,d,.098,SHADE)
	for k in range(-2,3):
		m.drum(k*.105,2.801,.027,.119,.559-absf(k)*.106,.117,GOLD,.015,6)
	m.restore()

func _wax()->void:
	block(0,-9.421,23.66,.549)
	slab(0,-9.631,23.578,.334,5.802,SHADE)
	for i in 5:
		var x:float=(i-2)*4.537
		arch(x,.321,-9.387,3.994,5.196,RED,BRASS)
		if i!=2:effigy(x,-7.551,.947,i)
		else:effigy(x,-6.831,2.011,1)
	rug(0,.797,3.54,16.48,BERRY,BRASS)
	for s in [-1.,1.]:
		effigy(s*4.76,-1.786*s,1.105,2 if s>0 else 1)
		effigy(s*9.48,-.591,.924,0)
		effigy(s*7.113,5.731,.668,1)
		for j in 6:
			var z:=-8.677+j*2.831
			column(11.332*s,z,1.28,.492,SHADE)
			for k in range(-1,2):candle(11.332*s+.16*k,1.34,z,m.r(.218,.727))
	effigy(-.32,2.982,.729,0)

func _mint()->void:
	slab(0,-9.676,23.8,.352,4.894,SHADE)
	slab(0,-7.344,6.989,3.58,.486,IRON)
	block(0,-5.9,3.985,2.256)
	for x in [-2.821,2.821]:
		column(x,-6.786,5.833,1.14,IRON)
		m.box(x,3.001,-6.25,.322,5.226,.126,GOLD)
	m.box(0,5.841,-6.813,7.179,.786,2.013,TEAL)
	m.box(0,5.849,-5.771,6.911,.481,.106,INK)
	for k in range(-7,8):m.box(k*.44,5.846,-5.703,.173,.477,.046,GOLD,.349)
	m.drum(0,4.613,-6.754,1.741,2.011,1.741,IRON)
	m.drum(0,3.574,-6.754,3.317,.491,3.317,BRASS)
	m.drum(0,3.186,-6.754,3.015,.369,3.015,INK)
	m.drum(0,.846,-6.754,3.397,.787,3.397,BRASS)
	m.drum(0,1.231,-6.754,3.941,.276,3.941,IRON)
	m.drum(0,1.479,-6.754,2.981,.183,2.981,GOLD)
	for s in [-1.,1.]:
		gear(s*5.661,3.23,-8.855,2.318,24,BRASS)
		gear(s*9.445,2.277,-8.677,1.571,18,IRON)
		block(s*7.347,-8.875,8.273,1.677)
		slab(7.261*s,-1.184,1.753,7.164,.73,TEAL)
		for j in 14:
			var z:=-4.446+.5*j
			m.bar(Vector3(7.261*s-.813,.828,z),Vector3(7.261*s+.813,.828,z),.234,IRON,10)
			if j%4==0:m.drum(7.261*s,1.14,z,.782,.116,.782,GOLD)
		crates(8.121*s,5.611,false)
	block(-.698,1.036,4.753,4.753)
	m.drum(-.698,.083,1.036,4.568,.157,4.568,INK,1.,32)
	for r in [2.271,2.184,1.983]:
		for j in range(32):
			m.save(Vector3(-.698,.235,1.036),1.,TAU*j/32.)
			m.box(0,0,r,.39,.277,.144,BRASS if j%4 else GOLD)
			m.restore()
	for i in range(7):
		var x:float=m.r(2.957,4.737)
		var z:float=m.r(-3.77,-2.05)
		m.drum(x,.211,z,.764,.422,.764,BRASS)
		m.drum(x,.457,z,.695,.086,.695,GOLD)
	block(3.843,-2.914,2.61,2.552)



