extends RefCounted
const C=preload("res://core/chapters.gd")
const Skyworks=preload("res://future/skyworks.gd")
const LOCAL=["无声岗哨","失物橱窗","熄火的蒸汽列车","终章门楼","扎克的契约厅","赌桌"]
const REST=["岔路","回头路","极乐世界","灰烬公证所","渡鸦邮局","无名渡口","借火驿","耳语酒屋","当铺","奸商摊位"]
const HALL="守夜礼拜堂"
const SOLAR="明日总装厂"
const MIRROR="镜像队伍"
const TINT={
	SOLAR:["eeecf5","d9deef"], "天王星·倒悬王庭":["222d46","111728"],"身后戏院":["382832","1a1521"],
	"第零行":["111c2a","0b1219"],"照常镇":["79655a","453d4d"],"枕下海":["243957","35304f"],MIRROR:["48434b","23212b"],
	"预葬墓园":["3d444a","162132"],"岔路":["54483d","233039"],"极乐世界":["c0afb3","635a71"],
	"灰烬公证所":["4d3434","271722"],"沉井铸币厂":["494347","221c27"],"无名渡口":["334453","182032"],
	"回头路":["3d514c","253538"],"借火驿道":["5b4d48","2e2735"],"断旗军营":["51403e","30272c"]
}
static func names()->Array:
	return C.REGIONS+REST+C.FINALS.keys()+[MIRROR,HALL]+LOCAL

static func build(id:String,m,b:Array,stage:Node3D)->void:
	var colors:Array=TINT.get(id,["4e4350","211a28"])
	if id==SOLAR:
		sun(m,b,stage)
		return
	m.box(0,-.24,0,24.6,.48,20.6,colors[0])
	m.box(0,-.58,0,24.95,.19,20.92,"937457")
	m.box(0,-.85,0,24.4,.47,20.4,"292439")
	if id in C.FINALS or id==MIRROR: preload("res://future/terminals.gd").build(id,m,b)
	elif id in REST: preload("res://future/wayhouses.gd").build(id,m,b)
	elif id in LOCAL: preload("res://future/stops.gd").build(id,m,b)
	elif id=="预葬墓园":grave(m,b)
	else: preload("res://future/districts.gd").build(id,m,b)

static func grave(m,b:Array)->void:
	for side in [-1.,1.]:
		for j in 30:
			var z:=j*.64-9.4
			var x:float=side*(.35+3.64*pow(sin(PI*j/30.),1.2))
			for k in 3:
				var tone:String=["686779","716d7b","5d6372","73717c"][(k*2+j*j+j/3)%4]
				m.box(x+(k-1)*.697,.008+.002*(j%2),z,.68,.022,.618,tone,0.,.066*cos(j*.4))
			for k in [-1,1]:
				m.box(x+1.17*k,.025,z,.126,.05,.6,"848290")
			if j%4==2:
				m.shade(x+1.34*side,z,2.63,2.63,.35,0.,true)
				m.drum(x+1.34*side,.111,z,.114,.182,.114,"dcbd8b")
				m.drum(x+1.34*side,.25,z,.081,.124,.081,"fff1ac",.06,5)
		for j in 14:
			var x:float=side*(6.+j%3*1.92)
			var z:float= -8.+floorf(j/3.)*3.54+m.r(-.21,.21)
			m.save(Vector3(x,0,z),1.,m.r(-.13,.13))
			var h:float=m.r(.62,1.68)
			m.box(0,.11,0,1.32,.22,.74,"595863")
			m.box(0,.5*h,0,.82,h,.37,"7c818c")
			m.coin(0,h,0,.82,.82,.368,"7c818c")
			m.box(0,h-.18,.19,.06,.47,.03,"332c3e")
			m.box(0,h-.11,.19,.28,.06,.03,"332c3e")
			for t in 3:
				m.box(0,.188+.108*t,.198,.47-.07*t,.028,.024,"474454")
			for t in 9:
				var u:float=m.r(-.62,.62)
				m.bar(Vector3(u,0,.35),Vector3(u+m.r(-.14,.18),m.r(.11,.394),.385),.037,m.pick(["495647","455659","744046"]),4,.03)
			if j%3==0:
				for k in 5:
					var u:float=m.r(.18,.52)
					m.ball(u,.22,.34,.164,.146,.144,m.pick(["763045","bb4554","cb715d"]),0.,5)
			m.restore()
			b.append(Rect2(x-.66,z-.39,1.32,.78))
		for k in [0,1,4,5]:
			var x:float=side*(1.55+k*.49)
			m.drum(x,1.56,-8.3,.42,3.12,.42,"979298",.7)
			m.box(x,2.955,-8.3,.57,.14,.57,"af915d")
		m.box(side*2.84,1.5,-8.77,3.22,3.,1.1,"433849")
		# Two real leaded lancets with stone tracery, kept clear of the entrance.
		var col:float=2.77*side
		for i in range(-2,3):
			var h:=1.87-.176*absi(i)
			m.box(col+i*.145,.54+h/2.,-8.19,.123,h,.08,["ab5360","de9e67","f8d575","a44c55","8c8199"][i+2])
		for j in [-1.,1.]:
			m.beam(Vector3(col+j*.48,1.99,-8.13),Vector3(col,2.63,-8.13),.11,.19,"978189")
			m.box(col+j*.47,1.266,-8.13,.134,1.54,.19,"978189")
		m.box(col,.452,-8.07,1.17,.176,.32,"ae967f")
		for h in [.91,1.56]:m.box(col,h,-8.106,.81,.072,.079,"332333")
		m.arc(col,1.63,-8.08,.295,.305,.045,"352e50",0.,TAU,16)
		m.shade(col,-7.91,3.4,4.9,.43,0.,true)
		for k in 5:
			var y:=k*.276+.14
			m.box(side*1.23,y,-8.08,.24,.254,.694,"a9999b")
		m.beam(Vector3(side*1.24,1.41,-8.08),Vector3(0,2.93,-8.08),.21,.694,"a9999b")
		b.append(Rect2(side*2.84-1.61,-9.32,3.22,1.25))
		m.beam(Vector3(4.74*side,3.,-8.39),Vector3(0,5.71,-8.39),.4,2.3,"302737")
	m.tri(Vector3(-4.5,3,-8),Vector3(0,5.63,-8),Vector3(4.5,3,-8),"635969")
	m.box(0,5.9,-8.3,.13,1.38,.16,"c29452")
	m.box(0,6.13,-8.3,.81,.14,.15,"c29452")
	m.coin(0,4.,-7.97,1.07,1.07,.091,"d39252")
	m.arc(0,4.,-7.87,.61,.61,.066,"312643",0.,TAU,24)
	for i in 8:
		var a:=TAU*i/8.
		m.bar(Vector3(0,4.,-7.85),Vector3(cos(a)*.57,4.+sin(a)*.57,-7.85),.034,"362e40")
	m.coin(0,4.,-7.81,.23,.23,.092,"ffdd82")
	for j in 3:
		m.box(0,.29,-3.5+j*2.57,1.3,.58,1.79,"33303a")
		m.box(0,.62,-3.5+j*2.57,1.41,.13,1.91,"726e7b")
		var depth:float=-3.5+j*2.57
		m.box(0,.699,depth,.087,.04,1.17,"b89d77")
		m.box(0,.7,depth-.22,.54,.04,.079,"b89d77")
		for side in [-1.,1.]:
			m.box(side*.54,.7,depth,.044,.045,1.76,"574250")
		b.append(Rect2(-.71,-4.46+j*2.57,1.42,1.92))

static func mount(parent:Node3D,child:Node3D,p:Vector3)->void:
	parent.add_child(child)
	child.position=p

static func sun(m,b:Array,stage:Node3D)->void:
	# Three floating decks, joined by twin bypasses. The negative space between
	# their rails is excluded from both manual walking and click navigation.
	for z in [-7.,0.,7.]:
		var half:=11.95 if z!=0. else 8.75
		m.box(0,-.21,z,2.*half+.96,.42,5.15,"f4f1eb")
		for y in [-.42,-.68]:
			m.box(0,y,z,2.*half+1.,.087,5.28,"b38a5d")
		m.box(0,-.54,z,2.*half+.77,.28,5.06,"88869b")
		for s in [-1.,1.]:
			for i in 2:m.box(0,.013,z+(2.29+i*.12)*s,half*2.,.02,.044,"846e56")
			for j in range(-5,6):
				var x:=j*1.97
				if absf(x)>half:continue
				if (z==7. and s>0.) or (z==-7. and s<0.) or absf(x)<2.6 or absf(x)>7.:
					m.box(x,.32,z+s*2.46,.16,.64,.16,"aa915e")
					m.drum(x,.72,z+s*2.46,.247,.24,.247,"ebc675",.04,4)
					if absf(x+1.)<half and (z*s>0. or absf(x+1.)<1.46 or absf(x+1.)>8.):
						m.box(x+.98,.55,z+s*2.46,1.97,.062,.07,"6b5b54")
		for ring in [1.43,1.77,1.83]:
			var p:=Vector3(ring,.031,z)
			for i in range(1,49):
				var d:=Vector3(cos(TAU*i/48.)*ring,.031,z+sin(TAU*i/48.)*ring)
				if i%12!=0:m.bar(p,d,.015,"554b55" if ring==1.77 else "ccab73",4)
				p=d
	for z in [-3.5,3.5]:
		for s in [-1.,1.]:
			m.box(s*4.98,-.207,z,4.26,.414,2.19,"e8e6ed")
			for shift in [-1.,1.]:
				m.box(s*4.98+shift*2.04,.028,z,.12,.043,2.21,"ac8746")
		b.append_array([Rect2(-13.,z-.98,10.08,1.96),Rect2(-2.88,z-.98,5.76,1.96),Rect2(7.08,z-.98,6.,1.96)])
	b.append_array([Rect2(-13.,-2.55,3.81,5.1),Rect2(9.19,-2.55,4.,5.1),Rect2(-13.,9.45,26.,1.3),Rect2(-13.,-10.75,26.,1.3)])
	for s in [-1.,1.]:
		for i in 3:
			mount(stage,Skyworks.tower([13.,18.5,23.][i]),Vector3(s*(12.8+i*5.),[-8.,-12.,-11.][i],2.-i*13.))
		mount(stage,Skyworks.arcade(31.),Vector3(s*21.,-4.5,-18.))
		mount(stage,Skyworks.arcade(37.),Vector3(s*19.,-1.8,-39.))
		for i in 3:
			var col:String=["474457","bc9761","e8c785"][i]
			m.arc(s*5.6,1.12,-11.4,5.5+i*.27,5.5+i*.27,.023+i*.007,col,.035,PI-.035,64)
		for i in 21:
			var a:=PI*i/20.
			var p:=Vector3(s*5.6,1.12,-11.4)
			var dir:=Vector3(cos(a),sin(a),0.)
			m.bar(p+dir*5.32,p+dir*(5.91 if i%5==0 else 5.62),.029,"8a744f")
	mount(stage,Skyworks.engine(),Vector3(-3.05,-1.1,-18.5))
	for i in 56:
		var x:float=m.r(13.,33.)*(-1 if i%2==0 else 1)
		var z:float=m.r(-46.,9.)
		m.save(Vector3(x,m.r(1.,13.),z),m.r(.33,1.2),m.r(-.9,.9),m.r(-1.3,1.3))
		m.drum(0,.62,0,.52,1.24,.52,"a0accc",0.,4)
		m.drum(0,-.3,0,.018,.6,.018,"665867",29.,4)
		m.restore()
