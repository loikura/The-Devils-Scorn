extends RefCounted
const Clay = preload("res://paper_kiln.gd")
const Town = preload("res://paper_town.gd")
const Show = preload("res://paper_apparitions.gd")

static func stage(m:Clay,host:Node3D,chapter:String,mode:String,pal:Array) -> void:
	m.box(0,-.28,1.9,26.,.55,7.,pal[4])
	for i in range(-13,14):
		m.box(i*.775,.004,-1.414,.761,.078,.39,Color(pal[4]).lightened(.23).to_html(false))
	for side in [-1.,1.]:
		Town.lamp(m,side*5.87,0,-1.34,2.14)
		if not m.etching: m.shade(side*5.87,-.61,3.18,2.34,.384,0,true)
		m.shade(side*5.53,-.98,2.96,1.166,.312,-side*.08)
		for j in 4: m.drum(side*(5.12-j*.72),.28,-1.36,.071,.56,.071,Town.WOOD)
		m.box(side*4.4,.56,-1.36,3.12,.09,.105,Town.WOOD)
	scenery(m,chapter)
	m.flush(host,"Terrace")
	if chapter in ["明日总装厂","枕下海"]:
		var tone := {"明日总装厂":"f6f4ee","预葬墓园":"a3c1c7","枕下海":"b8aacc"}.get(chapter,"ffdeb1") as String
		for side in [-1.,1.]:
			for k in 11:
				var h := m.r(.28,.878)
				var y := m.r(.43,1.762) if chapter!="明日总装厂" else m.r(-1.18,-.468)
				m.ball(side*(1.6+k*.526),y,-8.75+.21*sin(k),2.03,h,.891,tone,0,11)
		m.flush(host,"SailingClouds",5)
	if mode=="train":
		station(m)
		m.save(Vector3(0,-.16,-2.55),1.08,-.17)
		Town.locomotive(m)
		m.flush(host,"Train")
		Town.smoke(m,1.9,2.86,0,1.19)
		m.flush(host,"Boiler",4)
		m.restore()
		return
	if chapter=="借火驿道":
		preload("res://night_vigils.gd").foundry(m)
		m.flush(host,"Kilns")
		for x in [-3.97,2.79]: Town.smoke(m,x,3.091,-5.95,.56)
		m.flush(host,"KitchenSmoke",4)
	elif chapter=="镜中":
		preload("res://night_vigils.gd").mirror(m)
		m.flush(host,"BlackMirror")
	else:
		m.save(Vector3(0,-.12,-4.),1.0)
		Show.landmark(m,chapter)
		m.restore()
		m.flush(host,"Fable")
		if chapter in ["枕下海","天王星·倒悬王庭","预葬墓园","身后戏院"]:
			m.save(Vector3(0,0,-5.))
			Show.stars(m,78)
			m.restore()
			m.flush(host,"Sparks",2)

static func fishing(m:Clay) -> void:
	for i in range(-4,5):
		m.ball(i*2.,-.52,-6.,4.,1.71,3.35,"829958",0.,12)
	m.save(Vector3(-.45,-.15,-4.96),.84,.16)
	Town.bird(m)
	m.restore()
	for side in [-1.,1.]:
		m.save(Vector3(side*3.35,.17,-5.82),.74,-side*.28)
		Town.house(m,Town.SEA if side<0 else Town.WALL,Town.RED,true)
		m.restore()
	Town.bunting(m,Vector3(-7.,3.68,-4.),Vector3(-2.99,2.71,-4.3),.68,9)

static func scenery(m:Clay,chapter:String) -> void:
	# The floor continues behind the puppets. Viewers see only the far arc of the seal.
	for rad in [1.36,1.54]:
		for i in 32:
			var a := TAU*i/32.
			m.box(rad*cos(a),.018,rad*sin(a),.012,.005,.301,"f1d89a",0.,-a)
	for side in [-1.,1.]:
		var color := "f1d38d" if chapter!="第零行" else "56c6b3"
		for i in 3:
			var x: float = side*(3.31+.72*i)
			m.box(x,.336,-1.36,.051,.041,.56,color,0,PI*.5,.695)
			m.box(x,.336,-1.36,.051,.041,.56,color,0,PI*.5,-.695)
		if chapter=="照常镇":
			for i in 4:
				var x: float = side*m.r(5.708,6.37)
				var z := m.r(-1.12,-.55)
				m.drum(x,.151,z,.364,.329,.364,"905555",1.294,8)
				m.drum(x,.33,z,.538,.069,.538,"dc8250")
				for k in 4:
					var dx := m.r(-.339,.339)
					m.ball(x+dx,.541,z+m.r(-.144,.144),.22,.68,.181,"59866a" if k%2 else "88a775",-dx*2.)
	match chapter:
		"明日总装厂":
			for i in 47:
				var x := m.r(-7.,7.)
				var w := m.r(.731,1.8)
				m.ball(x,m.r(-.69,-.419),m.r(-9.4,-5.8),w*1.39,w,w,"f7f7f6",0.,11)
			for i in range(-10,11):
				m.box(i*.75,3.612,-3.11,.039,.96,.03,"202020",.88 if i%2 else -.88)
			for y in [3.391,3.945]: m.box(0,y,-3.11,16.,.078,.123,"181820")
			for side in [-1.,1.]:
				m.box(side*6.21,1.209,-3.11,.173,5.,.164,"22222b")
				m.curve(Vector3(side*6.622,3.26,-3.14),Vector3(side*3.3,3.412,-3.14),.597,.018,"22222b")
				m.curve(Vector3(side*6.622,3.06,-3.14),Vector3(side*4.22,3.412,-3.14),.834,.014,"22222b")
		"昨日法庭":
			for i in 5:
				m.box(0,-.473+i*.096,-4.-i*.178,6.681-.341*i,.102,1.967,"dbb09a")
			for side in [-1.,1.]:
				for i in 3:
					var x: float = side*(3.14+1.306*i)
					m.drum(x,1.39,-5.,.561,3.36,.561,"d6baa3",.943,14)
					for y in [.115,.325,2.707,2.95]:
						m.drum(x,y,-5.,.743,.183,.743,"ffe3b5")
					for j in 5:
						var a := .3+.626*j
						m.drum(x+.263*cos(a),1.501,-5.+.263*sin(a),.063,2.031,.063,"eed3b2")
				m.box(side*4.3,3.20,-5.,4.644,.36,1.13,"a56354")
				m.box(side*4.3,3.015,-5.,4.678,.089,1.176,Town.GOLD)
				m.box(side*4.,2.43,-4.69,.827,1.432,.11,"873944")
				m.tri(Vector3(side*4.-.414,1.721,-4.635),Vector3(side*4.,1.394,-4.635),Vector3(side*4.+.414,1.721,-4.635),"873944")
				m.box(side*4.,2.18,-4.562,.421,.421,.031,Town.GOLD,.785)
		"身后戏院":
			m.box(0,.44,-6.,12.,1.72,1.241,"4a2a49")
			for row in 3:
				for i in range(-10,11):
					var x := i*.421+(row%2)*.21
					var y := -.246+row*.211
					m.ball(x,y,-3.14-row*.146,.341,.43,.291,Town.INK,0,8)
					for s in [-1.,1.]: m.ball(x+s*.067,y+.058,-2.998-row*.146,.044,.042,.02,Town.SUN)
			for side in [-1.,1.]:
				for i in 5:
					m.ball(side*(2.934+i*.44),.78,-3.69,.488,.18,.53,Town.GOLD)
		"第零行":
			for side in [-1.,1.]:
				for i in 8:
					var x: float = side*(1.63+i*.669)
					var y := .444+(i%3)*.184
					m.box(x,y,-4.,.512,y*2.,.508,"173849")
					for j in 5: m.box(x,y*1.721-j*.122,-3.73,.323,.037,.011,"49bfb5" if j%2 else "26686f")
				m.bar(Vector3(side*6.86,3.6,-4.),Vector3(side*.746,1.808,-5.),.03,"75d9ba")
		"预葬墓园":
			for i in 20:
				var x := m.r(-7.,7.)
				var z := m.r(-6.,-3.21)
				if absf(x)<1.36: continue
				m.save(Vector3(x,-.338,z),m.r(.464,.749),m.r(-.28,.28),m.r(-.23,.23))
				m.box(0,.525,0,.246,1.316,.351,Town.SLATE)
				m.box(0,.745,0,.835,.167,.354,Town.SLATE)
				m.restore()
				m.ball(x,-.606,z,1.72,.91,1.323,"486560",0.,9)
		"照常镇":
			for side in [-1.,1.]:
				m.save(Vector3(side*5.36,-.29,-6.11),.725,side*.236)
				Town.tower(m,"eed0a8",Town.RED if side<0 else Town.TEAL)
				m.restore()
				for i in 11:
					var x: float = side*(1.42+i*.576)
					var z := m.r(-4.21,-3.11)
					m.ball(x,m.r(-.26,-.054),z,1.432,m.r(.47,.97),1.311,"758e53" if i%2 else "5c7a47",0.,9)
					m.ball(x,.13,z+.25,.094,.121,.102,Town.SUN)
			if chapter=="借火驿道":
				for i in 6:
					m.box(0,.282-i*.057,-4.048+i*.238,1.243+i*.086,.085,.325,Town.WALL)
					for side in [-1.,1.]:
						m.box(side*(.739+i*.043),.324-i*.057,-4.048+i*.238,.18,.196,.325,Town.SILK)
		"枕下海","天王星·倒悬王庭":
			for side in [-1.,1.]:
				for i in 9:
					var x: float = side*(1.667+i*.621)
					var w := m.r(.719,1.557)
					m.ball(x,m.r(-.767,-.565),m.r(-8.5,-6.23),w*1.56,w,w,"afa9c8" if i%2 else "857eab",0.,11)
			if chapter=="枕下海":
				for i in 8:
					var x := (i-3.5)*1.68
					var y := m.r(1.82,2.642)
					m.bar(Vector3(x,y,-7.625),Vector3(x,3.58,-7.625),.009,Town.SUN)
					m.box(x,y,-7.623,.161,.161,.084,Town.SUN,.785)

static func station(m:Clay) -> void:
	# Riveted ticket hall, suspended clock, tracks and a line of oil lamps.
	for side in [-1.,1.]:
		for i in 2:
			var x:float = side*(4.92+i*.524)
			m.box(x,1.661,-4.55,.184,4.29,.327,Town.INK)
			m.box(x,.672,-4.55,.348,1.46,.541,Town.PINE)
			m.box(x,1.372,-4.55,.41,.138,.62,Town.GOLD)
		m.beam(Vector3(side*4.94,2.026,-4.52),Vector3(side*3.36,3.928,-4.52),.102,.219,Town.INK)
		m.curve(Vector3(side*5.,3.36,-4.21),Vector3(side*.27,3.422,-4.19),.681,.031,Town.INK)
		for k in 6:
			var t := (k+.5)/6.
			var y := 3.355-2.724*t*(1.-t)
			var x:float = side*lerpf(5.,.27,t)
			m.drum(x,y-.09,-4.21,.016,.216,.016,Town.WOOD)
			m.ball(x,y-.188,-4.21,.118,.165,.118,Town.SUN)
	for y in [3.398,3.735]: m.box(0,y,-4.48,15.,.126,.217,Town.INK)
	Town.dial(m,0,3.067,-4.26,.414,true)
	m.box(0,-.052,-2.931,17.,.195,3.787,Town.SLATE)
	for i in 44:
		m.box(i*.331-7.27,.022,-1.011,.276,.01,.106,Town.GOLD)
