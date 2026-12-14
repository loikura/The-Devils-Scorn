extends RefCounted
const Clay = preload("res://paper_kiln.gd")
const Town = preload("res://paper_town.gd")
const Show = preload("res://paper_apparitions.gd")
const Trail = preload("res://core/trail.gd")
static var fields := {}

# Rasterize just the local area of each 3D road segment once per chapter.
# One linear sample replaces a per-fragment loop over the whole network.
static func field(chapter: String,length: float) -> Texture2D:
	var key := chapter if length>40. else "fork"
	if fields.has(key): return fields[key]
	var net = Trail.for_region(chapter,length<40.)
	var scale := 5.
	var width := int((length+26.)*scale)
	var height := 200
	var data := PackedByteArray()
	data.resize(width*height)
	data.fill(255)
	var origin := Vector2(13.,20.)*scale-Vector2(.5,.5)
	var radius := 5.*scale
	for edge in net.segments:
		var a: Vector2 = edge[0]*Trail.STEP*scale + origin
		var b: Vector2 = edge[1]*Trail.STEP*scale + origin
		var lo := a.min(b)-Vector2.ONE*radius
		var hi := a.max(b)+Vector2.ONE*radius
		for y in range(maxi(floori(lo.y),0),mini(ceili(hi.y)+1,height)):
			var row := y*width
			for x in range(maxi(floori(lo.x),0),mini(ceili(hi.x)+1,width)):
				var p := Vector2(x,y)
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
				data[row+x] = mini(data[row+x],roundi(d*255./radius))
	var image := Image.create_from_data(width,height,false,Image.FORMAT_L8,data)
	fields[key] = ImageTexture.create_from_image(image)
	return fields[key]

static func make(m:Clay,host:Node3D,pal:Array,length:float,chapter:String) -> void:
	var net = Trail.for_region(chapter,length<40.)
	var earth := Color(pal[5])
	var paving := Color(pal[4])
	m.box(length*.5,-.675,0,length+13.,1.27,32.5,pal[5])
	m.etching = chapter=="明日总装厂"
	for end in [-5.5,length+5.5]:
		m.drum(end,-.715,0,12.,1.35,32.7,pal[5],1.,20)
		for side in [-1.,1.]:
			m.save(Vector3(end,0,side*4.85),.86,side*.57)
			watchtower(m,chapter)
			m.restore()
	m.flush(host,"Causeway")
	for i in range(-4,int(length*.5)+5):
		var x := float(i)*2.
		for side in [-1.,1.]:
			var edge: float = side*(15.99+sin(i*.57+side)*.58)
			m.drum(x,-.61,edge,3.83,1.17,m.r(2.9,4.34),pal[5],.88,9)
			m.drum(x,-.86,edge+side*.54,2.74,1.27,m.r(3.51,4.04),earth.lightened(.095).to_html(),.81,8)
	m.flush(host,"OuterCliffs")
	# Low roadside furniture is deliberately sparse. The inked silhouettes
	# around each bend are built independently by the chapter's atmosphere.
	var n := 0
	var lamps := []
	for edge in net.segments:
		var a: Vector2 = edge[0]*Trail.STEP
		var b: Vector2 = edge[1]*Trail.STEP
		var normal := a.direction_to(b).orthogonal()
		var count := ceili(a.distance_to(b)*.78)
		for i in count:
			n += 1
			var center := a.lerp(b,(i+.51)/count)
			for sign_z in [-1.,1.]:
				var p: Vector2 = center+normal*sign_z*m.r(2.28,2.73)
				if net.clearance(p.x,p.y)<2.08: continue
				var hue := paving.darkened(m.r(.04,.27)).to_html()
				for k in 2:
					m.drum(p.x+m.r(-.33,.33),.014,p.y+m.r(-.23,.23),m.r(.16,.52),m.r(.041,.128),m.r(.1,.39),hue,.73,6)
				var outlying: Vector2 = center+normal*sign_z*3.4
				if net.clearance(outlying.x,outlying.y)<3.13 or not net.clear_of_sites(outlying.x,outlying.y,1.6): continue
				if n%11==0 and not lamps.any(func(at): return outlying.distance_to(at)<6.):
					var last_lamp := outlying
					lamps.append(last_lamp)
					Town.lamp(m,last_lamp.x,0,last_lamp.y,1.34)
					m.shade(last_lamp.x+.32,last_lamp.y-.13,1.86,.44,.31)
					if not m.etching: m.shade(last_lamp.x,last_lamp.y,4.8,3.8,.43,.0,true)
				elif n%3==0:
					m.shade(outlying.x+.27,outlying.y-.12,2.1,1.2,.33)
					for k in 3:
						var w := m.r(.4,.85)
						m.ball(outlying.x+.2*k,w*.16,outlying.y+m.r(-.28,.28),w,w*.79,w,earth.lightened(m.r(.01,.09)).to_html(),0.,6)
		if n>42:
			m.flush(host,"Verge")
			n = 0
	m.flush(host,"Berm")
	for i in (3 if length>40 else 1):
		var at_x := .84+i*39.
		var z := -9.45
		while z > -15. and (net.clearance(at_x,z)<6. or not net.clear_of_sites(at_x,z,4.)): z -= .85
		m.save(Vector3(at_x,.0,z),.84 if chapter=="借火驿道" else .997,.14 if i%2 else -.122)
		m.drum(.0,-.569,0.,5.,1.08,4.,earth.lightened(.055).to_html(),.874,14)
		Show.landmark(m,chapter)
		m.restore()
		m.flush(host,"Horizon"+str(i))
	# No flowers or holiday bunting. Rain-swept reeds break the stone edge.
	if chapter in ["明日总装厂","第零行"]: return
	for edge in net.segments:
		var a: Vector2 = edge[0]*Trail.STEP
		var b: Vector2 = edge[1]*Trail.STEP
		var normal := a.direction_to(b).orthogonal()
		for i in ceili(a.distance_to(b)):
			var root := a.lerp(b,m.r(.06,.94))+normal*m.r(2.38,4.03)*(-1. if i%2 else 1.)
			if net.clearance(root.x,root.y)<2.28: continue
			var color := earth.lightened(m.r(.07,.23)).to_html()
			for blade in 6:
				var p := Vector3(root.x+m.r(-.22,.22),.005,root.y+m.r(-.21,.21))
				var tip := Vector3(m.r(-.191,.191),m.r(.14,.5),m.r(-.167,.17))
				var right := Vector3(.051,0,.063).rotated(Vector3.UP,blade*1.937)
				m.tri(p-right,p+right,p+tip,color if blade%2 else earth.lightened(.04).to_html())
	m.flush(host,"Rushes",3)

static func watchtower(m:Clay,chapter:String) -> void:
	match chapter:
		"昨日法庭":
			# A brass plumb weight trapped in a split obelisk.
			for y in [0.,.29]:
				m.box(0,y+.147,0,2.27-y*1.6,.294,1.9-y*1.38,"473644")
			m.box(0,.62,0,1.84,.082,1.39,"c38c55")
			for sign_x in [-1.,1.]:
				var x: float = sign_x*.66
				m.box(x,2.06,0,.364,2.86,.774,"614d59")
				m.box(x,2.03,.393,.104,2.62,.059,"b68a59")
				m.box(x,3.467,0,.578,.21,.978,"332535")
				m.drum(x,3.974,0,.811,.91,.811,"c19365",.03,4)
			m.box(0,3.09,0,1.22,.166,.562,"43303a")
			m.bar(Vector3(0,3.01,0),Vector3(0,2.23,0),.037,Town.GOLD)
			m.arc(0,2.23,0,.186,.194,.056,Town.GOLD)
			m.drum(0,1.81,0,.934,.58,.934,"b2713c",.42,12)
			m.drum(0,1.574,0,1.03,.157,1.03,"ffbf68",.91,12)
			m.drum(0,1.328,0,.036,.382,.036,"ac6634",26.,12)
			m.shade(.2,-.13,3.8,2.9,.5)
		"第零行":
			for i in 3:
				m.box((i-1)*.62,1.24,0,.526,4.78 if i==1 else 2.93,.78,"152534")
				for j in 9:
					m.box((i-1)*.62,.33+j*.243,.397,.281,.051,.029,"50edcd" if (j+i)%2 else "33908f")
			m.box(0,3.55,0,.712,.716,.757,"8beadc",.77)
		"预葬墓园":
			m.save(Vector3.ZERO,1.731)
			grave(m)
			m.restore()
			for x in [-1.,1.]:
				m.save(Vector3(x,0,.544),.77,-x*.51,-x*.16)
				grave(m)
				m.restore()
		"明日总装厂":
			for i in 3:
				var h := 2.93+cos(i*.738)
				m.drum(i*.69-.69,h*.5,0,.528,h,.53,"e1ddd9",.812)
				for y in [h-1.33,h-.062]: m.drum(i*.69-.69,y,0,.593,.129,.598,"292933")
				m.drum(i*.69-.69,h,0,.32,.097,.32,"1e1e24")
		"天王星·倒悬王庭","枕下海":
			Town.tower(m,"d5ceea","574775")
			m.arc(.0,3.05,0,1.884,.538,.057,Town.GOLD,0,TAU,25,.37)
		"身后戏院":
			Town.tower(m,"873a52",Town.INK)
			m.arc(.0,2.51,1.166,.34,.557,.056,Town.GOLD)
		_:
			m.box(0,1.65,0,1.58,3.3,1.4,"3e3740")
			m.box(0,3.3,0,1.86,.31,1.73,"655254")
			m.drum(0,3.88,0,1.95,1.24,1.96,"332d35",.05,4)
			for i in 3: m.box(i*.38-.38,2.43,.711,.17,.61,.043,"c28456")

static func tree(m:Clay,tone:String,dry:=false) -> void:
	var color := Color(tone)
	m.bar(Vector3(0.,-.16,0),Vector3(.18,2.17,0),.204,Town.WOOD,7,.38)
	for i in 4:
		var angle := i*1.96
		var y := 1.56+i*.33
		var branch := Vector3(.73*cos(angle),y,.73*sin(angle))
		m.bar(Vector3(.11,y*.58,0),branch,.108,Town.WOOD,5,.33)
		if dry:
			m.bar(branch,branch+Vector3(.15,.59,.06),.056,Town.WOOD,5,.05)
		else:
			m.ball(branch.x,y+.37,branch.z,1.69,1.63,1.5,color.darkened(.28-i*.094).to_html(),angle,8)
	if not dry: m.ball(.23,3.11,0,1.81,1.59,1.65,color.lightened(.16).to_html(),.12,9)

static func arch(m:Clay) -> void:
	for side in [-1.,1.]:
		m.box(side*1.21,1.17,0,.51,2.34,.65,"797380")
		m.box(side*1.21,.26,0,.72,.56,.86,Town.SLATE)
		m.box(side*1.21,2.33,0,.74,.19,.92,Town.WOOD)
		m.drum(side*1.21,2.82,0,1.16,.87,1.16,"672e36",0.,4)
		m.ball(side*1.21,3.24,0,.19,.19,.19,Town.GOLD)
	for i in 11:
		var a := (i+.5)*PI/11.
		m.box(cos(a)*1.19,1.94+.83*sin(a),0,.35,.439,.54,"aaa39a" if i%2 else "93867d",a-PI*.5)
	m.box(0,1.19,-.09,1.78,2.41,.18,Town.PINE)
	for i in 7: m.box(-.72+i*.24,1.19,.02,.217,2.35,.063,"35545a")
	for y in [.46,1.7]: m.box(0,y,.063,1.9,.127,.085,Town.WOOD)
	Town.dial(m,0,2.72,.29,.411,true)

static func stall(m:Clay,color:String) -> void:
	m.box(0,.29,0,2.26,.57,1.51,Town.WOOD)
	m.box(0,.63,0,2.48,.144,1.76,Town.WALL)
	for side in [-1,1]: m.box(side*1.03,1.07,0,.111,2.1,.122,Town.WOOD)
	for i in 9:
		var x := (i-4)*.281
		var c := color if i%2==0 else "956b56"
		m.box(x,2.08,0,.281,.107,2.24,c,0.,0.,.17)
		m.ball(x,1.885,1.09,.282,.325,.12,c)
		m.drum(x,.84,m.r(-.18,.35),.174,.348,.163,m.pick(["336266","9f4945","dca45e"]),.81,7)
	for side in [-1,1]: m.coin(side*.82,.311,.791,.74,.74,.164,Town.INK)

static func memorial(m:Clay) -> void:
	# A bride's open casket and the rings she never wore.
	m.box(0,.09,0,3.05,.19,1.86,"374254")
	m.box(0,.284,0,2.72,.21,1.54,"596176")
	m.box(0,.999,-.37,1.88,1.39,.46,"4c5566")
	m.coin(0,1.62,-.37,1.88,1.93,.46,"4c5566")
	m.coin(0,1.62,-.115,1.53,1.57,.056,"1b2c3f")
	m.box(0,1.124,-.115,1.53,1.02,.056,"1b2c3f")
	m.arc(0,1.62,-.064,.817,.85,.04,"a5d7cf",0.,PI,22)
	for i in 3:
		var x := (i-1)*.46
		m.box(x,.642,.319,.43,.49,.719,"5b413d")
		m.box(x,.903,.319,.45,.067,.737,"ca9356")
		m.box(x,.942,.319,.359,.021,.605,"301e35")
		m.box(x,1.167,-.018,.435,.578,.082,"854642",0.,0.,-.28)
		m.coin(x,.678,.695,.082,.12,.046,"ffd072")
	for side in [-1.,1.]:
		m.arc(side*.146,1.81,.042,.243,.256,.041,"fdd678",0.,TAU,20,side*.136)
		m.box(side*.964,1.253,-.186,.182,1.98,.389,"787780")
		m.drum(side*.964,2.356,-.186,.378,.53,.42,"7e8793",.018,5)
		m.curve(Vector3(0,2.51,.036),Vector3(side*1.12,1.962,0),.35,.04,"adb9cc",16)
		for j in 2:
			var x: float = side*(1.105-j*.24)
			m.drum(x,.75-j*.146,.4,.151,.717-j*.296,.149,"f6eabd")
			m.ball(x,1.207-j*.287,.4,.139,.267,.139,"aaf8eb",.07,7)
	m.shade(.0,.24,3.87,2.02,.43,0.,true)

static func claims(m:Clay) -> void:
	# Three lost files under a pediment, with a single suspended seal.
	m.box(0,.323,0,2.79,.65,1.424,"462331")
	m.box(0,.719,0,3.054,.174,1.596,"83543f")
	m.box(0,.789,0,3.067,.047,1.614,"d7a55b")
	m.box(0,1.38,-.509,2.58,1.61,.16,"3a2233")
	for i in 3:
		var x := (i-1)*.742
		m.box(x,.341,.725,.572,.482,.048,"742837")
		m.box(x,.456,.761,.291,.056,.047,"db9850")
		for k in range(i+3):
			m.box(x,.856+k*.064,.153,.538,.058,.654,"c9aa8e" if k%2 else "f7dec0",0.,m.r(-.23,.23))
		m.box(x,1.24,-.374,.579,.671,.104,"61343a")
		m.box(x,1.431,-.309,.227,.059,.031,"ba8250")
	for sign_x in [-1.,1.]:
		var x: float = sign_x*1.27
		m.drum(x,1.461,.06,.224,1.284,.236,"8a6961",.72,10)
		for y in [.86,2.07]: m.box(x,y,.06,.339,.113,.367,"d69d5b")
		m.beam(Vector3(0,2.682,-.06),Vector3(sign_x*1.536,2.123,-.06),.166,1.249,"644451")
		m.bar(Vector3(0,2.701,.604),Vector3(sign_x*1.535,2.15,.604),.036,"dbad66")
	for i in range(-4,5):
		var h := .52-absi(i)*.111
		m.box(i*.288,2.13+h*.5,-.04,.304,h,.933,"3e2932")
	m.box(0,2.12,0,2.847,.142,1.104,"b57c56")
	m.coin(0,2.268,.683,.526,.526,.117,"e6ac59")
	m.coin(0,2.268,.754,.408,.408,.082,"a12830")
	m.box(0,2.268,.813,.185,.18,.052,"f1b864",PI*.25)
	m.curve(Vector3(-1.27,2.04,.382),Vector3(1.27,2.04,.382),.409,.039,"c98a43")

static func butcher(m:Clay) -> void:
	# An empty late shift. Salt, wrapped parcels and three old iron hooks.
	m.box(.0,.32,.0,2.55,.64,1.42,"482b31")
	m.box(.0,.679,.0,2.783,.184,1.566,"96634b")
	m.box(.0,.312,.715,1.401,.544,.037,"753232")
	for side in [-1.,1.]:
		m.drum(side*1.162,1.412,-.212,.178,2.041,.184,"282633")
		m.box(side*.854,.361,.718,.072,.651,.052,"b2844f")
		m.box(side*.68,2.274,-.064,1.552,.166,1.582,"60353c",-side*.314)
	m.box(0,2.009,.469,2.76,.124,.139,"bf855d")
	m.box(0,1.923,-.244,2.5,.093,.104,"3d2d34")
	for i in 3:
		var x := (i-1)*.639
		m.bar(Vector3(x,1.92,-.21),Vector3(x,1.629,-.21),.035,"ae9279")
		m.arc(x+.095,1.629,-.21,.091,.107,.025,"bea084",PI,TAU,9)
		var k := m.vertices.size()
		m.ball(x,1.344,-.15,.393,.614-i*.049,.288,"752937" if i%2==0 else "9e4838",.26,9)
		m.ball(x+.099,1.16,-.076,.205,.226,.226,"ddae8b",0,7)
		m.animate(k,3,.2)
		m.box(x,.863,.413,.458,.173,.491,"aa876e",0.,.027*i)
		m.box(x,.876,.413,.07,.195,.508,"76312f")
	m.drum(1.195,1.42,.497,.303,.515,.307,"ffb757",.89,8)
	for y in [1.13,1.714]: m.drum(1.195,y,.497,.39,.082,.39,"462c27")
	m.shade(.83,.46,2.2,1.87,.56,0.,true)

static func grave(m:Clay) -> void:
	m.box(0,.123,0,1.47,.31,.92,Town.SLATE)
	m.box(0,.812,0,1.08,1.433,.52,"948e84")
	m.coin(0,1.48,0,1.08,1.09,.52,"948e84")
	m.box(0,1.294,.269,.16,.87,.058,Town.SLATE)
	m.box(0,1.379,.269,.582,.144,.063,Town.SLATE)
	for i in 3: m.box(0,.713-i*.125,.281,.691-i*.086,.046,.062,Town.SLATE)

static func landmark(m:Clay,host:Node3D,id:String,chapter:String) -> void:
	var side := 1. if id in Trail.NEAR else -1.
	var yaw := 0. if side<0 else .22
	# Façades face +Z, including the few foreground props placed low beside the road.
	m.save(Vector3(0,0,side*(6.27 if side<0 else 5.74)),1.,yaw)
	m.shade(.808,-.31,7.64 if id=="cart" else 4.52,3.51,.372,.149)
	m.shade(.0,.04,6.78 if id=="cart" else 3.37,2.53,.27,.0)
	match id:
		"inn","fork_rest","post","pawn","court":
			m.save(Vector3.ZERO,.77 if side>0 else 1.,-.16)
			Town.house(m,"68616a" if id in ["post","inn"] else "827479","593a46",id!="court",id in ["court","pawn"])
			Town.lamp(m,1.57,0,.95)
			m.flush(host,"Steeple")
			Town.smoke(m,-.81,4.03,-.36,.71)
			m.flush(host,"Hearth",4)
			m.restore()
		"cart":
			m.save(Vector3.ZERO,1.08,-.07)
			Town.locomotive(m)
			m.flush(host,"SteamEngine")
			Town.smoke(m,1.9,2.81,0,1.)
			m.flush(host,"Steam",4)
			m.restore()
		"gate": arch(m)
		"boss":
			m.save(Vector3.ZERO,1.26)
			arch(m)
			m.restore()
			for x in [-2.231,2.231]:
				Town.lamp(m,x,.0,1.12,2.491)
				m.box(x,1.43,0,.488,2.866,.435,Town.SLATE)
				m.drum(x,3.34,0,.79,.94,.786,Town.GOLD,0.,5)
		"fork_out":
			m.drum(0,1.31,0,.221,2.674,.221,Town.WOOD)
			for arm in [-1.,1.]:
				m.box(arm*.294,1.84+arm*.304,.1,1.772,.512,.203,Town.TEAL if arm<0 else Town.RED,arm*.039)
				m.tri(Vector3(arm*.96,2.013+arm*.31,.24),Vector3(arm*1.13,1.838+arm*.31,.24),Vector3(arm*.96,1.655+arm*.31,.24),Town.SILK)
			m.drum(0,2.78,0,.31,.57,.31,"806656",.08,5)
		"ash":
			for i in 8:
				m.ball(m.r(-.61,.558),.144,m.r(-.352,.388),m.r(.18,.574),.315,.376,Town.SLATE)
			m.bar(Vector3(.0,.173,.0),Vector3(.44,1.21,.04),.041,Town.GOLD)
			m.ball(.397,1.183,.04,.225,1.013,.084,Town.SILK,-.451)
		"imp":
			for i in 3:
				m.box(i*.562-.48,.299,.0,.511,.607,.62,Town.WOOD)
				m.box(i*.562-.48,.481,.0,.531,.064,.636,Town.GOLD)
			m.ball(.02,.737,.0,.681,.24,.52,Town.WALL)
			for x in [-.71,.672]:
				m.drum(x,.866,.07,.114,.51,.131,Town.SILK)
				m.ball(x,1.217,.07,.143,.26,.123,Town.GOLD)
		"dealer": stall(m,"2e3e47")
		"cabinet":
			match chapter:
				"预葬墓园": memorial(m)
				"昨日法庭": claims(m)
				_: butcher(m)
		"grave","altar","fork_shrine":
			grave(m)
			for i in range(-1,2): m.drum(i*.34,.38,.65,.16,.59,.16,Town.SILK)
			for i in range(-1,2): m.ball(i*.34,.81,.65,.145,.318,.141,Town.SUN)
		"watch":
			m.box(0,.67,0,.534,1.35,.54,Town.WOOD)
			Town.dial(m,0,1.622,.11,.71,true)
		"bell_warden":
			m.box(0,1.6,0,1.79,.158,.173,Town.WOOD)
			for x in [-.76,.76]: m.box(x,.811,0,.147,1.63,.157,Town.WOOD)
			m.drum(0,1.067,0,1.025,.88,1.025,Town.GOLD,.48,14)
			m.ball(0,.584,0,.284,.28,.28,Town.INK)
		"toll":
			Town.lamp(m,-.73,0,.11)
			for i in 7: m.box(i*.31-.69,1.+i*.076,.05,.322,.126,.16,Town.RED if i%2 else Town.SILK,.24)
		_:
			m.box(0,.316,0,1.29,.63,.81,Town.WOOD if id=="cache" else Town.TEAL)
			m.box(0,.711,0,1.38,.18,.89,Town.RED if id!="ash" else Town.SLATE)
			m.box(0,.562,.464,.24,.24,.08,Town.GOLD)
			for x in [-.44,.44]: m.box(x,.372,.443,.093,.742,.054,Town.GOLD)
	m.restore()
