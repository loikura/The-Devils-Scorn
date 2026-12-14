extends RefCounted
## Four tapered strips share corner seams and a single mesh with the stage.
## Exterior heights rise with distance from the playable rectangle. The near
## band stays low enough for a camera orbiting any of the four edges.
const INK:="282634"
const IRON:="494651"
const OCHRE:="9c7857"
const FIRE:="edb86e"
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const KINDS:={
	"预葬墓园":"necropolis","岔路":"wood","回头路":"wood","无声岗哨":"wood",
	"借火驿道":"rail","熄火的蒸汽列车":"rail","借火驿":"rail","沉井铸币厂":"mill",
	"无针钟楼":"clock","昨日法庭":"court","失页书库":"book","赊命酒馆":"inn",
	"断旗军营":"camp","黑蜡陈列馆":"wax","不散场马戏团":"circus",
	"极乐世界":"heaven","灰烬公证所":"cinder","渡鸦邮局":"town","无名渡口":"sea",
	"耳语酒屋":"inn","当铺":"vault","奸商摊位":"town","失物橱窗":"vault",
	"终章门楼":"court","扎克的契约厅":"cinder","赌桌":"inn",
	"天王星·倒悬王庭":"sky","身后戏院":"opera","第零行":"data",
	"照常镇":"town","枕下海":"dream","镜像队伍":"mirror"
}
var m
var place:String
var kind:String
var half:float
var earth:="433948"
var wall:="706072"
var accent:=FIRE

static func build(id:String,mason)->void:
	if not KINDS.has(id):return
	var scene:=new()
	scene.m=mason
	scene.place=id
	scene.kind=KINDS[id]
	# Cosmetic variation must not consume the layout's random stream.
	var state:int=mason.rng.state
	mason.rng.state=absi(id.hash())*10073+91
	scene.palette()
	for turn in 4:
		scene.half=12.8 if turn%2==0 else 10.8
		var edge:=10.8 if turn%2==0 else 12.8
		mason.save(Vector3.ZERO,1.,turn*PI*.5)
		mason.save(Vector3(0,0,-edge))
		scene.band()
		mason.restore()
		mason.restore()
	mason.rng.state=state

func palette()->void:
	match kind:
		"wood","necropolis":
			earth="27303a" if kind=="necropolis" else "2a383b"
			wall="55596a" if kind=="necropolis" else "48555c"
			accent="8dc8c0" if place=="回头路" else FIRE
		"camp","cinder":
			earth="473335"
			wall="79554b"
			accent="e18053"
		"sea","dream","sky":
			earth="22354e"
			wall="526687"
			accent="aec9d9"
		"data","mirror":
			earth="171f32"
			wall="465570"
			accent="69d1c3" if kind=="data" else "b695bc"
		"heaven":
			earth="6b6375"
			wall="c2aaa0"
			accent="ffe1af"
		"inn","vault","town":
			earth="413035"
			wall="845c53"
		"wax","opera","circus":
			earth="3b283c"
			wall="70384b"
			accent="de9868"
		"rail","mill":
			earth="33303b"
			wall="5d5960"

func strip(near:float,far:float,a:float,b:float,c:String)->void:
	m.quad(Vector3(-half-near,a,-near),Vector3(half+near,a,-near),
		Vector3(half+far,b,-far),Vector3(-half-far,b,-far),c)

func band()->void:
	var room:=kind in ["book","court","wax","vault","inn","opera","clock","cinder"]
	var ether:=kind in ["dream","sky","data","mirror","heaven"]
	var level:= -.23 if room else (-1.45 if ether else -.63)
	strip(0,2.2,level,level-.12,earth)
	strip(2.2,13.,level-.12,level-.7,earth)
	strip(13.,39.,level-.7,-2.1,earth)
	if room:
		floor_tiles()
		m.save(Vector3(0.,0.,-.9))
		colonnade()
		m.restore()
		return
	if ether:
		aether()
		if kind!="data":
			for j in 26:
				var x:float=m.r(-half,half)
				var z:float=m.r(-9.6,-1.45)
				var r:float=m.r(.055,.176)
				m.drum(x,-1.46,z,r,.22,r,accent if j%4==0 else wall,.33,4)
		return
	if kind in ["rail","mill","town"]:waterway()
	if kind in ["wood","necropolis","camp","circus"]:
		for j in 13:
			var x:float=m.r(-half,half)
			var d:float=m.r(3.4,8.6)
			var r:float=m.r(1.2,3.45)
			m.drum(x,-1.15,-d,r,m.r(1.1,2.34),r*.77,INK if j%2==0 else wall,.42,6)
		for j in 15:
			var x:float=m.r(-half,half)
			var d:float=m.r(2.7,5.85)
			m.drum(x,-.5,-d,.53,1.02,.68,IRON,.02,4,m.r(-.48,.48))
	for i in 14:
		var x:float=m.r(-half,half)
		var z:float=m.r(-2.6,-.6)
		if kind=="sea":
			m.box(x,-.605,z,m.r(.51,2.37),.048,.09,"607486")
		else:
			m.drum(x,-.63,z,m.r(.4,1.8),m.r(.37,1.7),.9,wall,.49,5,m.r(-.21,.21))
	match kind:
		"wood","necropolis":
			for j in 10:
				var x:float=(j-4.5)*3.54+m.r(-.53,.53)
				var d:float=m.r(6.3,11.8)
				tree(x,d)
			for j in 14:
				var x:float=(j-6.5)*4.1
				var z:float=m.r(-24.,-17.)
				pine(x,z,m.r(5.3,9.8))
			for j in 4:spire((j-1.5)*11.+m.r(-4.,4.),-28.,m.r(8.,15.))
			if kind=="necropolis":
				for j in 10:
					var x:float=2.52*(j-4.5)
					m.box(x,.04,-3.3,.41,1.9,.51,wall)
					m.box(x,.68,-3.3,1.33,.32,.48,wall)
		"rail","mill","town":
			for j in 9:
				var x:float=(j-4)*4.7
				facade(x,m.r(-16.4,-15.2),m.r(3.4,5.91))
			for j in 11:
				var x:float=(j-5)*5.4
				facade(x,m.r(-27.,-22.),m.r(6.3,11.9))
			if kind=="rail":
				for j in 2:m.box(0,-.55,-1.62-j*1.61,2.*half,.16,.18,"76747b")
				for j in 18:m.box((j-8.5)*1.2,-.68,-2.4,.28,.26,2.67,INK)
		"camp","circus":
			for j in 7:
				var x:float=(j-3)*4.4
				tent(x,m.r(-11.,-8.),m.r(2.2,4.1))
			for j in 10:
				var x:float=(j-4.5)*6.3
				m.drum(x,0,-22.,m.r(10.,18.),m.r(9.,20.),11.,wall,.06,6)
		"sea":
			for j in 19:
				m.box(m.r(-18.,18.),-.55,m.r(-13.,-4.),m.r(.8,4.5),.035,.14,wall)
			for j in 4:
				var x:float=(j-1.5)*9.
				spire(x,-21.,m.r(6.3,11.7))
				m.drum(x,-1.,-21.,8.,3.,6.,IRON,.38,7)

func pine(x:float,z:float,h:float)->void:
	m.drum(x,h*.18-1.,z,.58,h*.53,.58,INK,.75,5)
	for i in 3:
		var w:=h*(.53-.089*i)
		m.drum(x,h*(.35+.195*i)-1.,z,w,h*.53,w,INK if i<2 else wall,.045,6)

func tree(x:float,d:float)->void:
	var p:=Vector3(x,-1.12,-d)
	var bend:float=m.r(-.64,.64)
	var fork:=p+Vector3(bend,d*.28,0)
	m.bar(p,fork,.36,INK,6,.6)
	for i in 3:
		var j:=i-1.
		var elbow:=fork+Vector3(j*1.35,d*.105,m.r(-.52,.52))
		var tip:=elbow+Vector3(m.r(-.6,.6)+j*.45,d*.13,.07)
		m.bar(fork,elbow,.163,INK,5,.54)
		m.bar(elbow,tip,.1,INK,4,.06)
		m.bar(elbow,tip+Vector3(j*.78,.39,-.18),.069,INK,4,.02)

func spire(x:float,z:float,h:float)->void:
	m.drum(x,h*.24-1.,z,2.64,h*.68,2.64,wall,.87,8)
	m.drum(x,h*.585-1.,z,3.02,.34,3.02,INK,1.,8)
	m.drum(x,h*.81-1.,z,2.94,h*.42,2.94,INK,.036,8)
	for k in [-.43,.43]:
		m.box(x+k,h*.47-1.,z+1.092,.28,h*.13,.12,accent)
	m.box(x,h-.6,z,.12,1.67,.12,OCHRE)

func facade(x:float,z:float,h:float)->void:
	var w:float=m.r(3.2,4.66)
	m.box(x,h*.5-1.8,z,w,h,3.15,wall)
	m.box(x,h-1.75,z,w+.3,.24,3.37,INK)
	for i in 3:
		m.box(x+w*(i-1.)*.241,h-2.8,z+1.59,.51,.93,.064,accent if m.r(0.,1.)<.4 else INK)
	if kind=="town":
		for s in [-1.,1.]:m.box(x+s*w*.26,h-.99,z,w*.65,.21,3.72,INK,-.57*s)
		m.tri(Vector3(x-w*.5,h-1.74,z+1.53),Vector3(x+w*.5,h-1.74,z+1.53),Vector3(x,h-.24,z+1.53),wall)
	else:
		var dy:float=m.r(.8,2.48)
		m.drum(x-.7,h-1.7+dy*.5,z,.91,dy,.91,IRON,.71,7)
		m.drum(x-.7,h-1.68+dy,z,.94,.21,.94,INK,1.,7)
		if kind=="mill":m.coin(x+.72,h-1.66,z+.12,2.22,2.22,.27,OCHRE,9)

func tent(x:float,z:float,h:float)->void:
	var cloth:="913c46" if kind=="circus" else "7f6951"
	m.drum(x,h*.21-.86,z,4.11,h*.51,4.11,wall,1.,8)
	m.drum(x,h*.78-.91,z,4.48,h*.66,4.48,cloth,.04,8)
	m.box(x,h-.69,z,.1,1.92,.1,INK)
	var tip:=Vector3(x,h+.23,z)
	m.tri(tip,tip+X*1.59-U*.23,tip-U*.65,"a23843")

func colonnade()->void:
	# The low aisle becomes a second, taller gallery; near columns are cut
	# to their plinths so they never sit between the camera and the party.
	for i in 5:
		var x:float=(i-2)*4.85
		m.box(x,-.08,-1.8,1.05,.79,1.08,wall)
		m.box(x,.33,-1.8,1.27,.18,1.27,OCHRE)
		m.box(x,1.89,-10.5,.87,6.23,1.02,wall)
		for y in [.08,3.53,4.6]:
			m.box(x,y,-10.5,1.13,.24,1.22,OCHRE if y==3.53 else IRON)
		if i==4:continue
		var center:=x+2.425
		var spring:=Vector3(center,3.38,-10.5)
		for j in 10:
			var a:=j*PI*.1
			var b:=(j+1)*PI*.1
			var p:=spring+Vector3(2.4*cos(a),1.41*sin(a),0.)
			var q:=spring+Vector3(2.4*cos(b),1.41*sin(b),0.)
			m.beam(p,q,.38,.49,wall)
		if kind in ["book","vault"]:
			m.box(center,1.81,-13.,4.52,5.23,.71,INK)
			for k in 4:
				var y:=.08+k*1.09
				m.box(center,y,-12.58,4.36,.17,.94,wall)
				for l in 4:
					var t:float=m.r(.42,.89)
					m.box(center+(l-1.5)*.94,y+.11+t*.5,-12.55,.78,t,.49,m.pick([wall,IRON,OCHRE,"764047"]))
		elif kind=="clock":
			m.coin(center,2.73,-11.5,3.82,3.82,.21,IRON,16)
			m.coin(center,2.73,-11.34,3.22,3.22,.17,INK,16)
			for j in 12:
				var a:=TAU*j/12.
				m.box(center+1.441*cos(a),2.73+1.441*sin(a),-11.16,.39,.12,.09,OCHRE,a)
		elif kind in ["inn","cinder","opera"]:
			for side in [-1.,1.]:
				m.box(center+side*1.32,2.16,-11.6,.88,5.34,.31,"773145",side*.19)
			m.curve(Vector3(x,4.62,-11.44),Vector3(x+4.85,4.62,-11.44),1.2,.09,OCHRE,7)
			m.drum(center,2.94,-11.44,.57,.87,.57,accent,.66,6)
		else:
			m.box(center,1.92,-12.11,.42,5.19,.43,OCHRE)
			m.drum(center,.032,-11.89,1.23,1.72,1.23,wall,.89,6)
			m.drum(center,1.89,-11.89,.96,2.16,.96,"a1938e",.45,6)
			m.ball(center,3.22,-11.89,.73,.74,.73,"a1938e",0.,6)
	m.box(0,4.98,-10.5,20.76,.35,1.47,wall)
	m.box(0,5.19,-10.5,20.96,.09,1.57,OCHRE)
	m.box(0,3.86,-20.,49.,11.02,1.,INK)
	for i in 12:
		var x:float=(i-5.5)*4.
		m.box(x,3.73,-19.36,1.78,6.82,.62,wall)
		m.box(x,3.82,-18.99,.64,4.67,.23,accent)
		m.box(x,4.38,-18.84,1.54,.26,.06,INK)

func aether()->void:
	if kind=="data":
		for i in 13:
			var x:float=(i-6)*2.31
			var h:float=m.r(2.,9.5)
			var z:float=m.r(-23.,-17.)
			m.box(x,h*.5-1.,z,1.61,h+1.,1.28,INK)
			for j in int(h/.97):
				var y:=j*.97
				if m.r(0.,1.)>.51:
					m.box(x,y,z+.69,.18,.69,.092,accent)
				else:
					m.box(x,y,z+.69,.62,.69,.092,accent)
					m.box(x,y,z+.75,.27,.41,.065,INK)
			m.box(x,-1.05,z*.5, .11,.09,-z-2.,wall)
	elif kind=="mirror":
		for i in 8:
			var x:float=(i-3.5)*3.65
			var z:float=m.r(-16.,-12.91)
			m.save(Vector3(x,0,z),1.,m.r(-.31,.31))
			m.box(0,2.32,0,3.5,7.1,.33,wall)
			m.box(0,2.32,.18,3.21,6.88,.12,INK)
			m.box(0,2.95,.31,3.2,.073,.036,accent,.8)
			m.restore()
	else:
		for i in 9:
			var x:float=(i-4)*5.22
			var z:float=m.r(-25.,-15.)
			var h:float=m.r(2.,7.8)
			if kind=="sky":
				m.drum(x,h,z,2.55,.42,2.55,wall,.8,6)
				m.drum(x,h-1.9,z,.045,3.73,.045,wall,47.,6)
				m.coin(x+.37,h+1.21,z,.49,.49,.5,accent,7)
			elif kind=="heaven":
				spire(x,z,h*1.38)
			else:
				m.ball(x,h*.6,z,2.9,2.9,2.9,wall,0.,8)
				m.arc(x,h*.6,z,2.7,.46,.081,accent,0.,TAU,14,.45)
		for i in 22:
			var x:float=m.r(-23.,23.)
			var z:float=m.r(-31.,-12.)
			var y:float=m.r(.4,6.1)
			m.drum(x,y,z,.28,.37,.28,accent,.012,4)
			m.drum(x,y-.36,z,.012,.37,.012,accent,23.,4)

func floor_tiles()->void:
	strip(.32,.54,-.20,-.21,IRON)
	strip(1.61,2.37,-.27,-.28,INK)
	strip(5.13,7.73,-.41,-.54,"542b3c" if kind!="clock" else "38304a")
	for side in [5.21,7.41]:strip(side,side+.092,-.396-(side-5.21)*.057,-.396-(side-5.21)*.057,OCHRE)
	for j in range(-9,10):
		var x:=j*1.8
		m.box(x,-.412,-6.41,.38,.08,.38,OCHRE,0.,PI*.25)
		if j%2==0:
			for z in [-3.67,-9.04]:
				m.box(x,-.366 if z>-4. else -.63,z,2.82,.094,1.62,IRON if j%4==0 else INK)
	for j in 4:
		var x:float=(j-1.5)*4.85
		m.box(x,.09,-2.72,4.64,.12,.24,wall)
		m.box(x,-.14,-2.72,4.61,.39,.13,INK)
		for k in [-1.,0.,1.]:
			m.box(x+k*1.31,.081,-2.72,.079,.56,.26,OCHRE)
	for j in [-2.,0.,2.]:
		var x:float=j*4.85
		m.drum(x,.87,-2.7,.58,.89,.58,IRON,.72,6)
		m.drum(x,1.19,-2.7,.76,.17,.76,OCHRE,1.,6)
		m.drum(x,1.32,-2.7,.45,.13,.45,accent,.43,6)

func waterway()->void:
	# A steam main and sluice paving join the factories to the apron.
	strip(4.4,10.,-.65,-.84,"273443")
	for z in [-4.29,-10.16]:
		m.box(0,-.18,z,2.*half+4.,.71,.58,IRON)
		m.box(0,.19,z,2.*half+4.,.11,.66,wall)
		for i in 7:
			var x:=4.02*(i-3)
			m.box(x,.18,z,.52,1.77,.72,IRON)
			m.box(x,1.06,z,.68,.17,.81,OCHRE)
			m.box(x,1.32,z,.41,.38,.45,accent if i%3==0 else INK)
	for j in 15:
		var z:float=m.r(-9.,-5.)
		m.box(m.r(-half,half),-.56,z,m.r(.45,2.8),.042,.083,IRON)
	for j in [-1.,1.]:
		var x:float=6.*j
		m.box(x,.15,-7.23,3.35,.41,6.92,wall)
		for i in 10:m.box(x,.38,-4.37-i*.64,3.06,.075,.525,IRON)
		for s in [-1.,1.]:
			m.box(x+s*1.72,.46,-7.23,.18,.21,6.82,OCHRE)

