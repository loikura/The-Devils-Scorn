extends RefCounted
const Clay = preload("res://paper_kiln.gd")
const Town = preload("res://paper_town.gd")
const SUN := "ffcf68"
const INK := "2b2641"
const GOLD := "d39549"
const ICE := "acf2e8"
const PEARL := "fff1d8"
const SKY := "667eb9"

static func landmark(m:Clay,name:String) -> void:
	match name:
		"明日总装厂": crane(m)
		"昨日法庭": scales(m)
		"预葬墓园": crypt(m)
		"天王星·倒悬王庭": orbit(m)
		"身后戏院": stage(m)
		"第零行": circuit(m)
		"照常镇": stone(m)
		"枕下海": whale(m)
		"借火驿道": preload("res://night_vigils.gd").foundry(m)

static func stars(m:Clay,amount:int) -> void:
	for i in amount:
		var p := Vector3(m.r(-7.1,7.1),m.r(-.4,3.65),m.r(-2.,.0))
		var y := m.r(.03,.14)
		m.box(p.x,p.y,p.z,.023,y*2,.022,SUN)
		m.box(p.x,p.y,p.z,y*1.42,.02,.021,SUN)

static func whale(m:Clay) -> void:
	m.coin(.16,1.63,-1.27,2.77,2.77,.11,"ffe9ce",48)
	m.arc(.16,1.63,-1.22,1.484,1.484,.012,GOLD,0.,TAU,48)
	for i in 6:
		var p := Vector3(m.r(-.8,1.04),m.r(.62,2.72),-1.19)
		m.coin(p.x,p.y,p.z,.206,.143,.06,"f6d7b4")
	m.save(Vector3(-.18,1.27,.15),1.,-.16,.087)
	var whale_body := m.vertices.size()
	m.ball(-.42,0,0,2.59,1.255,1.05,"282742",-.08,22)
	m.ball(-.56,-.205,.03,2.184,.949,1.059,"827e9b",-.074,20)
	m.bar(Vector3(.23,-.026,0),Vector3(1.61,.399,0),.449,"2c2a47",16,.18)
	m.ball(1.52,.606,0,.769,.256,.294,"282741",-.612)
	m.ball(1.883,.49,0,.767,.24,.24,"282741",.332)
	for side in [-1.,1.]:
		m.ball(-.847,.081,side*.51,.153,.073,.061,"e6b377",-.26)
		m.ball(-.854,.079,side*.544,.023,.071,.029,INK)
		for k in 9:
			var x := -1.39+.106*k
			m.bar(Vector3(x,-.084,side*.557),Vector3(x+.069,-.39+.12*cos(float(k)*.51),side*.509),.011,INK,5,.22)
		m.ball(.21,-.38,side*.566,1.019,.332,.276,"465493",-.59)
	m.curve(Vector3(-1.54,-.104,.48),Vector3(-.51,-.107,.562),-.052,.021,INK)
	for i in 8:
		m.ball(-1.076+.157*i,.356+.054*sin(i),.404,.048,.043,.043,ICE)
	for i in 4:
		m.arc(-1.53-.23*i,.32+.24*i,.36,.053+i*.018,.053+i*.018,.007,ICE,0.,TAU,12)
	m.animate(whale_body,3)
	m.restore()
	m.curve(Vector3(-2.9,1.91,.247),Vector3(2.78,2.041,.20),1.48,.018,"d55769",19)
	for i in 4:
		var x := -5.68+i*3.79
		var y := m.r(1.7,2.73)
		m.bar(Vector3(x,y,0),Vector3(x,4,0),.011,GOLD)
		m.ball(x,y,0,.182,.29,.206,SUN)

static func crane(m:Clay) -> void:
	# Articulated iron horizon: arch, cables under tension and a suspended, unpainted sun.
	var line := "232328"
	for x in [-2.69,-1.53]:
		m.beam(Vector3(x,-1.,0),Vector3(x+.51,.75,0),.32,.42,"939191")
		m.beam(Vector3(x,-1.,.246),Vector3(x+.51,.75,.246),.173,.05,"f3f2eb")
	m.ball(-1.7,.65,0,3.72,.854,1.49,"c9c6c3")
	m.box(-1.79,.785,.34,3.41,.088,.778,line,-.038)
	for i in 5:
		var x := -3.018+i*.458
		var y := 1.201+i*.08
		m.box(x,y,0,.463,y-.6,.554,"eeebe6" if i%2 else "b9b7b7")
		m.box(x,y+.043,.314,.411,.117,.115,line)
		m.drum(x,y+.677,.053,.093,.89,.085,"979799")
	for i in 16:
		var a := PI-i*PI/31.
		var x := 1.20+2.54*cos(a)
		var y := .78+2.11*sin(a)
		m.box(x,y,0,.272,.634,.704,line,a-PI*.5)
		m.box(x,y,.053,.247,.596,.712,"f2efe9" if i%3 else "dddadd",a-PI*.5)
		m.coin(x+.188*cos(a),y+.17*sin(a),.413,.053,.053,.045,line,7)
	m.box(1.742,2.89,0,1.198,.41,.57,"c5c4c4")
	m.box(1.862,2.69,.179,1.398,.065,.322,line)
	for x in [-.782,1.71]:
		var y := 2.142 if x<0 else 2.754
		for i in 4:
			m.coin(x,y,.482+i*.036,1.-.197*i,1.-.197*i,.058,[line,"cacbcc",line,"f7f6f3"][i],24)
	for side in [-1.,1.]:
		var anchor := Vector3(1.7+side*.14,2.715,.27)
		var pulley := Vector3(1.7+side*.335,1.794,.27)
		for j in 10:
			var start := m.vertices.size()
			m.bar(anchor.lerp(pulley,j*.1),anchor.lerp(pulley,j*.1+.11),.014,line)
			m.animate(start,1,j*.1)
	var lifting := m.vertices.size()
	m.coin(1.7,.962,.25,1.864,1.864,.087,line,40)
	m.coin(1.7,.962,.306,1.81,1.81,.08,"ffffff",40)
	m.arc(1.7,.962,.356,1.001,1.001,.031,line,1.04,2.089,12)
	for i in 16:
		var a := i*TAU/16.
		m.box(1.7+1.03*cos(a),.962+1.03*sin(a),.301,.088,.012,.029,line,a)
	m.animate(lifting,1)
	for i in 12:
		var x := -6.+i*.52
		m.box(x,.46,.596,.55,.1,.37,line)
		m.box(x,.482,.739,.49,.061,.175,"d6d3d2")
		m.box(x,.152,.67,.062,.65,.108,line)
		if i in [4,5,6]:
			m.box(x,.605,.592,.478,.183,.19,line)
			for j in range(3): m.box(x-.133+j*.122,.63,.698,.086,.083,.021,"fffefe")

static func scales(m:Clay) -> void:
	m.drum(0,1.,0,.297,2.6,.297,GOLD,.68,13)
	var crossbar := m.vertices.size()
	m.box(0,2.337,0,4.124,.128,.172,GOLD,-.119)
	m.lever(crossbar)
	m.ball(0,2.34,0,.34,.34,.357,Town.RED)
	m.drum(0,2.731,0,.422,.671,.422,SUN,0.,6)
	for side in [-1.,1.]:
		var weighing := m.vertices.size()
		var tip := Vector3(side*1.835,2.34-.218*side,0.)
		for d in [-1.,1.]: m.bar(tip,tip+Vector3(d*.552,-1.115,0),.018,GOLD)
		m.drum(tip.x,tip.y-1.247,0,.256,.313,.37,GOLD,4.46,14)
		m.ball(tip.x,tip.y-1.005,0,.4,.34,.35,Town.RED if side<0 else ICE)
		m.animate(weighing,2,side)

static func orbit(m:Clay) -> void:
	m.ball(0,1.61,0,2.31,2.31,2.31,"8fcad8",.16,28)
	for i in 3:
		var last := Vector3.ZERO
		for k in 57:
			var a := k*TAU/56.
			var radius := 2.719-.18*i
			var p := Vector3(0,1.601,0)+Vector3(radius*cos(a),.109*radius*sin(a),-.97*radius*sin(a)).rotated(Vector3.BACK,.268)
			if k>0: m.bar(last,p,.034+i*.018,[GOLD,ICE,PEARL][i],6)
			last = p
	var moon := m.vertices.size()
	m.ball(0.,1.601,.0,.374,.374,.374,SUN)
	m.animate(moon,4)
	m.arc(0,1.548,-.28,1.52,1.52,.012,GOLD,0,TAU,40)
	for i in range(-4,5):
		var x := i*1.112
		m.save(Vector3(x,3.61,-1.),.24 if abs(i)<3 else .41,0.,PI)
		Town.tower(m,"d2c9df",INK)
		m.restore()

static func stage(m:Clay) -> void:
	for side in [-1.,1.]:
		for i in 6:
			m.ball((2.9+i*.541)*side,1.412,.0,.94,5.,.75,"731d39" if i%2 else "a13341",side*.274)
		for i in 4:
			m.ball((.451+i*.794)*side,3.13,.12,1.6,1.,.65,"ad3e4c",side*.27)
		m.arc(0,.411,.14,2.935,2.884,.091,GOLD,.0,PI,32)
	for sign in [-1,1]:
		m.save(Vector3(.564*sign,1.572,.245),1.,.0,sign*.193)
		var mask := m.vertices.size()
		m.ball(0,0,0,.98,1.438,.334,PEARL if sign<0 else GOLD)
		for x in [-.218,.218]: m.ball(x,.121,.157,.236,.094,.033,INK,-x*sign)
		m.curve(Vector3(-.272,-.238,.153),Vector3(.272,-.238,.153),.147*sign,.035,INK)
		m.animate(mask,6,sign)
		m.restore()

static func circuit(m:Clay) -> void:
	for side in [-1.,1.]:
		for i in 6:
			var x: float = side*(4.19-.483*i)
			m.box(x,1.28,-i*.333,.203,5.1-i*.374,.28,INK)
			m.box(x-side*.045,1.28,.16-i*.333,.036,5.-i*.374,.061,ICE)
			m.box(x*.5,3.831-i*.187,-i*.333,abs(x),.161,.28,Town.PINE)
	m.arc(0,1.47,.308,.811,1.14,.08,ICE,0.,TAU,27)
	m.box(0,1.467,.031,.142,1.56,.133,SUN)

static func stone(m:Clay) -> void:
	for i in 36:
		var x := -5.352+i*.233
		var y := .121+i*.056
		m.box(x,y,0,.231,.091,1.25,Town.WALL)
		m.box(x,y*.5-.17,0,.214,y+.167,1.04,"a5624e" if i%2 else "a96e4d")
	var rock := m.vertices.size()
	m.ball(.654,2.286,0,1.387,1.413,1.363,"805e63",.135,10)
	m.animate(rock,5,1.412)
	for x in [-3.41,4.11]:
		m.save(Vector3(x,.35,-1.),.566)
		Town.tower(m,Town.WALL,Town.RED)
		m.restore()

static func crypt(m:Clay) -> void:
	m.box(0,.72,0,2.62,1.971,.91,Town.SLATE)
	m.coin(0,1.706,0,2.62,2.541,.89,Town.SLATE)
	m.coin(0,1.599,.479,1.98,1.956,.081,INK)
	m.box(0,.662,.466,1.973,1.984,.106,INK)
	m.arc(0,1.67,.591,1.062,1.032,.063,ICE,.0,PI,20)
	m.ball(0,1.489,.665,1.179,.998,.563,PEARL)
	m.box(0,.967,.694,.827,.383,.412,PEARL)
	for x in [-.205,.205]:
		m.ball(x,1.436,.931,.242,.304,.123,INK)
		m.box(x,.884,.92,.073,.182,.063,INK)
	for side in [-1.,1.]:
		m.box(side*1.086,.85,.525,.148,1.69,.172,ICE)
		for i in 4:
			var x: float = side*(1.834+i*.572)
			m.box(x,.63,0,.358,1.755,.29,Town.SLATE)
			m.drum(x,1.76,0,.544,.533,.54,INK,.0,5)
