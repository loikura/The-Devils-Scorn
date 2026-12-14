extends RefCounted
## Cutaway event sets. Landmarks sit north of the approach. The main aisle
## and secondary paths reconnect on foot, with no quest conditions.
const D=preload("res://future/districts.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

static func build(id:String,m,blocks:Array)->void:
	var p:=D.new()
	p.m=m
	p.blocks=blocks
	match id:
		"无声岗哨":_post(m,p)
		"失物橱窗":_cases(m,p)
		"熄火的蒸汽列车":_train(m,p)
		"终章门楼":_portal(m,p)
		"扎克的契约厅":_contract(m,p)
		"赌桌":_table(m,p)
		_:push_warning("Unknown event room "+id)

# Angled metal gate with an open arch and a low hinge post.
static func _span(m,p,x:float,z:float,r:float,high:float,ink:String)->void:
	for s in [-1.,1.]:
		p.column(x+s*r,z,high,.781,ink)
		m.box(x+s*r,high+.12,z,1.13,.25,1.19,D.SHADE)
		m.drum(x+s*r,high+.63,z,.784,1.046,.784,D.BRASS,.025,6)
	m.arc(x,high-.09,z,r,r,.288,ink,0.,PI,20)
	m.arc(x,high-.09,z+.14,r+.163,r+.163,.076,D.GOLD,0.,PI,20)
	for j in range(1,12):
		m.save(Vector3(x,high-.09,z),1.,0.,j*PI/12.-PI*.5)
		m.box(0,r,.024,.173,.845,.675,D.BRASS if j==6 else D.STONE)
		m.restore()

# No-contact checkpoint. A broken inspection railing leads to the writing
# counter. The side gate and central passage rejoin behind the booths.
static func _post(m,p)->void:
	_span(m,p,.0,-6.733,2.123,3.323,D.IRON)
	_span(m,p,8.964,-6.733,1.667,2.914,D.OAK)
	for s in [-1.,1.]:
		var x:float=s*4.648
		p.slab(x,-6.871,4.519,.641,3.937,D.STONE)
		m.box(x,3.976,-6.875,4.674,.202,1.012,D.SHADE)
		for i in 5:m.box(x-1.858+.927*i,4.295,-6.873,.515,.495,.756,D.IRON)
		p.arch(x,1.271,-6.539,2.337,1.999,D.INK,D.BRASS)
		for i in 6:m.box(x-.957+.381*i,1.901,-6.399,.086,1.128,.118,D.IRON)
		p.slab(x,-5.931,3.992,.886,1.072,D.OAK)
		m.box(x,1.116,-5.919,4.082,.115,1.056,D.CEDAR)
		m.box(x,1.195,-5.862,1.088,.032,.614,D.WHITE,0.,.124*s)
		for j in 4:m.box(x+.041*j,1.219,-6.+.097*j,.599,.016,.029,D.SHADE)
		p.candle(x+1.623*s,1.187,-6.)
	p.slab(-9.157,-6.733,4.829,.612,2.39,D.IRON)
	p.block(-9.18,-6.328,1.611,.179)
	p.flag(-9.188,3.816,-6.318,1.52,3.14,D.TEAL)
	p.crates(-8.623,-.683,true)
	p.crates(8.625,1.214,false)
	for s in [-1.,1.]:
		var z:float=s*1.621+.381
		p.block(1.52*s,z,5.98,.338)
		m.box(1.52*s,.904,z,5.986,.278,.242,D.OAK)
		for j in 10:m.box(1.52*s-2.637+j*.563,.901,z+.137,.241,.297,.04,D.WHITE,.21)
		for j in [-1.,1.]:p.column(1.52*s+2.798*j,z,1.288,.421,D.IRON)
	# In place of a name, the crest is an empty bell crossed by a mute bar.
	p._bell(0,-6.274,4.317,.729)
	m.box(0,4.731,-5.618,1.721,.129,.093,D.RED,.665)

# Three lit compartments of one window. No collision between display cases
# and the free-standing catalogues in front of them.
static func _cases(m,p)->void:
	p.slab(0,-9.042,19.303,.469,4.637,D.TEAL)
	for i in range(-1,2):
		var x:=6.23*i
		p.slab(x,-7.674,5.871,2.484,.841,D.OAK)
		p.arch(x,.923,-8.764,4.91,3.526,D.INK,D.BRASS)
		m.box(x,.913,-7.685,5.891,.162,2.518,D.CEDAR)
		m.box(x,4.655,-7.711,6.284,.245,3.183,D.OAK)
		for j in range(-4,5):
			var color:=D.BERRY if j%2==0 else D.BRASS
			m.coin(x+j*.67,4.529,-6.017,.676,.886,.284,color,10)
		for s in [-1.,1.]:
			p.column(x+s*2.71,-6.677,4.503,.353,D.CEDAR)
			for j in 3:p.candle(x+s*(1.8+j*.191),1.,-7.477,.281+j*.19)
		m.drum(x,1.135,-7.376,2.017,.29,2.017,D.RED,.933,12)
		match i:
			-1:
				m.coin(x,2.386,-7.424,2.106,2.106,.327,D.GOLD,28)
				m.coin(x,2.386,-7.212,1.873,1.873,.118,D.WHITE,28)
				m.arc(x,3.609,-7.368,.284,.288,.049,D.BRASS,0.,TAU,14)
				for j in 12:
					m.save(Vector3(x,2.386,-7.133),1.,0.,TAU*j/12.)
					m.box(0,.817,0,.047,.143,.05,D.INK)
					m.restore()
				m.bar(Vector3(x,2.386,-7.116),Vector3(x+.38,2.923,-7.116),.049,D.INK)
				m.bar(Vector3(x,2.386,-7.116),Vector3(x-.57,2.659,-7.116),.034,D.RED)
			0:
				p._bell(x,-7.465,1.482,1.372)
				m.arc(x,3.723,-7.465,.346,.37,.092,D.GOLD,0.,TAU,14)
			1:
				m.arc(x,3.273,-7.426,.671,.671,.114,D.GOLD,0.,TAU,20)
				m.box(x,1.999,-7.426,.183,1.392,.185,D.BRASS)
				for j in 2:m.box(x+.27,1.443+.331*j,-7.426,.614,.185,.191,D.GOLD)
		p.slab(x,-1.88+cos(PI*i)*1.369,1.789,1.237,1.031,D.TEAL)
		m.box(x,1.084,-1.88+cos(PI*i)*1.369,1.603,.129,1.017,D.BRASS)
		m.box(x,1.18,-1.88+cos(PI*i)*1.369,1.247,.063,.726,D.WHITE)
	for s in [-1.,1.]:
		p.shelf(s*9.69,3.208,3.622,3)
		p.rug(s*5.114,3.146,2.448,7.732,D.BERRY,D.GOLD)

# Side of the carriage has been cut away. The open loading doors face the
# player, and both cross-partitions retain their two-metre central passage.
static func _train(m,p)->void:
	for i in 25:m.box(-11.664+i*.963,.014,-3.087,.937,.024,11.876,D.OAK if i%2 else D.CEDAR)
	for z in [-8.877]:
		for i in 3:
			var x:=i*8.-8.
			m.box(x,.149,z,7.841,.298,.303,D.IRON)
			p.block(x,z,7.842,.316)
	for s in [-1.,1.]:
		p.slab(7.919*s,2.611,7.417,.252,.417,D.IRON)
		m.box(7.919*s,.467,2.611,7.417,.081,.31,D.BRASS)
		p.slab(3.416*s,2.611,1.544,.252,.381,D.IRON)
	p.slab(0,-9.374,23.68,.324,3.615,D.TEAL)
	m.box(0,3.693,-9.198,23.92,.29,.879,D.SHADE)
	for i in 9:
		var x:=i*2.557-10.226
		p.arch(x,1.173,-9.183,1.772,2.128,D.GLINT,D.BRASS)
		m.box(x,2.039,-9.011,1.762,.068,.093,D.IRON)
		m.box(x,2.213,-9.011,.059,2.009,.072,D.IRON)
		if i%3==1:
			m.box(x,3.123,-8.841,1.824,.303,.367,D.RED)
			m.box(x-.738,2.498,-8.906,.311,1.56,.343,D.RED)
	for s in [-1.,1.]:
		p.slab(s*11.529,-3.02,.319,11.628,2.662,D.TEAL)
		p.slab(s*4.37,-6.631,.39,4.606,2.391,D.IRON)
		p.slab(s*4.37,.744,.39,3.88,1.039,D.IRON)
		for i in range(2):
			var x:float=s*(6.622+2.78*i)
			for z in [-6.674,.876]:
				p.slab(x,z,1.398,2.762,.598,D.RED)
				m.box(x+s*.633,1.038,z,.25,1.149,2.762,D.BERRY)
				m.box(x+s*.633,1.621,z,.31,.094,2.832,D.BRASS)
				for t in [-1.,1.]:m.box(x,.751,z+1.301*t,1.436,.121,.153,D.CEDAR)
		p.crates(7.721*s,6.349,false)
		p.rug(s*7.894,-2.853,6.537,2.066,D.BERRY,D.GOLD)
	p.slab(0,-6.661,5.631,1.787,1.128,D.OAK)
	m.box(0,1.18,-6.661,5.931,.143,2.032,D.CEDAR)
	m.box(0,1.282,-6.611,3.121,.047,1.501,D.WHITE,0.,-.062)
	for i in 7:m.box(-1.2+i*.388,1.311,-6.627+sin(i*.81)*.298,.443,.024,.069,D.RED,0.,cos(i*.81)*-.584)
	for s in [-1.,1.]:p.candle(2.543*s,1.277,-6.581)
	p.crates(-2.219,.061,true)

# Final threshold. Pass under either circular arch, approach the other
# from the back gallery, or skirt the two leaning monuments in front.
static func _portal(m,p)->void:
	rug_cross(m,p,0.,-6.311)
	for s in [-1.,1.]:
		var x:float=4.511*s
		_span(m,p,x,-6.177,2.466,4.222,D.STONE)
		p.rug(x,-2.195,3.946,15.388,D.TEAL if s<0 else D.BERRY,D.BRASS)
		p.slab(s*9.63,-6.144,4.189,2.204,5.189,D.SHADE)
		m.box(s*9.63,5.252,-6.144,4.32,.268,2.403,D.STONE)
		for j in 4: m.box(s*9.63-1.661+j*1.114,5.603,-6.144,.596,.62,2.373,D.STONE)
		p.flag(s*9.63,5.129,-4.878,1.681,3.937,D.RED if s>0 else D.TEAL)
		p.column(s*8.214,.403,2.496,.884,D.IRON)
		m.drum(s*8.214,2.694,.403,1.23,.411,1.23,D.BRASS,1.423)
		for j in range(-2,3):p.candle(s*8.214+.188*j,2.925,.403,.786-.15*absf(j))
		# An orbital balance above each of the threshold stones.
		m.arc(x,5.179,-6.094,.942,.942,.047,D.BRASS,0.,TAU,28)
		m.arc(x,5.179,-6.094,.593,.593,.046,D.GLINT,0.,TAU,20)
		m.box(x,5.179,-6.094,.518,.518,.519,D.GOLD,.785)
		m.bar(Vector3(x,6.141,-6.094),Vector3(x,6.892,-6.094),.059,D.GOLD)
	p.slab(0,1.347,2.135,2.089,.331,D.STONE)
	m.drum(0,.912,1.347,1.675,1.197,1.675,D.IRON,.702,8)
	m.drum(0,1.541,1.347,1.489,.142,1.489,D.GOLD)
	m.box(0,1.658,1.347,1.044,.101,.763,D.WHITE)

static func rug_cross(m,p,x:float,z:float)->void:
	p.slab(x,z,3.489,2.132,6.329,D.IRON)
	m.box(x,6.465,z,3.753,.307,2.377,D.STONE)
	m.drum(x,8.022,z,3.941,3.086,2.83,D.SHADE,.019,4)
	m.coin(x,4.474,z+1.183,2.663,2.663,.284,D.BRASS,30)
	m.coin(x,4.474,z+1.348,2.44,2.44,.114,D.INK,30)
	for i in 6:
		m.save(Vector3(x,4.474,z+1.433),1.,0.,i*PI/3.)
		m.box(0,.851,0,.351,.351,.078,D.GOLD,PI*.25)
		m.restore()
	p.arch(x,.041,z+1.097,1.45,2.877,D.SHADE,D.STONE)
	p.block(x,z+1.133,1.826,.48)

# The host sits beyond a broken seven-sided signing circle. Four display
# pedestals are independently accessible, then rejoin behind the desk.
static func _contract(m,p)->void:
	p.slab(0,-9.652,21.324,.442,6.62,D.BERRY)
	for i in range(-3,4):
		var x:=i*3.056
		p.arch(x,.723,-9.372,2.589,5.286,D.INK,D.BRASS)
		p.flag(x,5.593,-9.095,1.522,4.033,D.RED if i%2 else D.TEAL)
	p.block(0,-9.232,21.344,.542)
	p.slab(0,-7.793,3.031,2.156,1.033,D.INK)
	m.box(0,2.261,-8.684,3.127,3.847,.32,D.RED)
	for s in [-1.,1.]:
		m.drum(s*1.419,2.22,-8.611,.279,4.44,.279,D.GOLD)
		m.drum(s*1.419,4.83,-8.611,.462,1.062,.462,D.GOLD,.006)
		m.box(s*1.351,1.509,-7.742,.314,.368,2.114,D.OAK)
		m.bar(Vector3(0.,3.277,-8.342),Vector3(s*1.211,4.754,-8.342),.284,D.BRASS,9,.033)
		p.column(10.071*s,-5.469,4.836,.787,D.IRON)
		p.column(10.071*s,2.071,3.366,.711,D.IRON)
		p.effigy(7.408*s,-3.189,1.042,0 if s>0 else 1)
	p.slab(0,-4.601,5.062,1.631,1.06,D.OAK)
	m.box(0,1.146,-4.601,5.294,.201,1.781,D.BRASS)
	m.box(0,1.269,-4.601,2.745,.024,1.428,D.WHITE)
	for s in [-1.,1.]:m.bar(Vector3(1.389*s,1.311,-5.334),Vector3(1.389*s,1.311,-3.869),.128,D.WHITE,8)
	for i in 6:m.box(-.35,1.292,-5.088+.167*i,1.649-.07*i,.018,.036,D.INK)
	m.drum(.821,1.316,-4.318,.467,.066,.467,D.RED)
	p.bottle(1.987,1.257,-4.897)
	m.bar(Vector3(1.981,1.709,-4.901),Vector3(2.396,2.343,-4.981),.048,D.WHITE)
	for i in range(-2,3):p.candle(-2.212,1.261,-4.517+.153*i,.52-.116*absf(i))
	for r in [1.441,2.803,3.042]:p.floor_ring(0,2.327,r,.034,D.BRASS)
	for j in 7:
		m.save(Vector3(0,.041,2.327),1.,j*TAU/7.)
		m.box(0,0,2.321,.624,.031,.624,D.RED,0.,PI*.25)
		m.restore()
	for i in 4:
		var xx:=i*4.912-7.368
		p.slab(xx,3.473,1.15,1.151,1.017,D.TEAL)
		m.box(xx,1.069,3.473,1.392,.127,1.392,D.GOLD)
		match i:
			0:
				m.box(xx,1.474,3.473,.674,.674,.674,D.WHITE,0.,.228)
				for k in range(6):m.coin(xx-.204+.302*(k%2),1.223+.209*(k/2),3.850,.106,.106,.087,D.INK,8)
			1:
				m.drum(xx,1.717,3.473,.101,1.251,.101,D.BRASS)
				m.box(xx,2.222,3.473,1.254,.072,.071,D.BRASS,-.18)
				for s in [-1.,1.]:
					m.drum(xx+s*.47,1.701-s*.084,3.473,.385,.103,.393,D.GOLD,1.233)
					m.drum(xx+s*.47,1.957-s*.084,3.473,.044,.522,.044,D.BRASS)
			2:
				m.ball(xx,1.553,3.473,.531,.682,.372,D.GOLD)
				for k in range(4):m.drum(xx-.189+k*.123,1.953,3.473,.112,.532-.051*absf(k-1.),.109,D.GOLD)
			3:
				m.ball(xx,1.493,3.473,.736,.733,.745,D.PEACOCK)
				m.drum(xx,1.935,3.473,.244,.35,.244,D.BRASS)

static func _table(m,p)->void:
	# The full perimeter is walkable. Both staggered chairs can be
	# approached from a short route and a service corridor.
	p.rug(0.,-.992,10.324,11.02,D.BERRY,D.BRASS)
	p.slab(0,-9.499,22.483,.522,4.866,D.INK)
	for j in range(-2,3):
		var x:=j*4.227
		p.arch(x,.556,-9.188,3.784,4.087,D.RED,D.GOLD)
		m.box(x,2.509,-9.008,1.631,2.763,.092,D.WHITE,.132*j)
		m.box(x,2.509,-8.901,.822,.822,.136,D.RED if j%2 else D.INK,PI*.25)
	p.block(0,-9.074,22.494,.607)
	p.block(0.,-.921,7.214,4.342)
	m.box(0,.984,-.921,7.188,.41,4.338,D.OAK)
	m.box(0,1.203,-.921,7.25,.106,4.386,D.BRASS)
	m.box(0,1.274,-.921,6.97,.098,4.081,D.TEAL)
	for i in range(-2,3):
		for s in [-1.,1.]:
			m.box(i*.826,1.336,-.963+s*1.117,.626,.016,.91,D.WHITE if s>0 else D.BERRY,0.,i*.052)
			m.box(i*.826,1.353,-.963+s*1.117,.237,.018,.237,D.RED if s>0 else D.GOLD,0.,PI*.25)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			m.drum(2.939*t,.464,-.921+s*1.693,.45,.928,.45,D.CEDAR,1.469,8)
			for i in range(3):m.drum(t*2.717,.141*i+1.414,-.921+s*1.237,.422,.138,.422,D.RED if i%2 else D.GOLD)
		var x:float=-s*.862
		var z:float=-.921+s*3.087
		p.slab(x,z,1.796,1.245,.716,D.OAK)
		m.box(x,.72,z,1.818,.212,1.283,D.RED)
		m.box(x,1.018,z+.532*s,1.831,1.327,.225,D.BERRY)
		m.box(x,1.647,z+.532*s,1.869,.149,.251,D.BRASS)
		p.shelf(9.331*s,-4.101,3.991,4)
		p.slab(8.426*s,2.172,3.131,2.179,.842,D.OAK)
		m.drum(8.426*s,.916,2.172,2.086,.123,2.086,D.GOLD,1.,24)
		for k in 12:
			m.save(Vector3(8.426*s,1.03,2.172),1.,TAU*k/12.)
			m.box(0.,0.,.773,.324,.098,.446,D.INK if k%2 else D.RED)
			m.restore()
		m.drum(8.426*s,1.213,2.172,.211,.486,.211,D.BRASS)
		m.ball(8.426*s,1.512,2.172,.331,.331,.331,D.GOLD)

