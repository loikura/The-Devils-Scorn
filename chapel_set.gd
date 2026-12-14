extends Node3D
## All surfaces are built to scale. Door, benches, grave clusters and exterior
## use the very same bounds as the navigator. Y is in metres, not pixels.
const Glass=preload("res://chapel_glass.gd")
const Gallery=preload("res://gallery.gd")
const Clay=preload("res://paper_kiln.gd")
const Dye=preload("res://chapel_medium.gdshader")
const Light=preload("res://chapel_wisp.gdshader")
const Sill:=.84
const LAMPS:=[Vector4(-1.97,2.5,.62,1.75),Vector4(1.97,2.5,.62,1.75),
	Vector4(-2.45,1.62,5.1,1.34),Vector4(5.32,1.62,10.6,1.5),Vector4(-5.32,1.62,10.6,1.5),
	Vector4(2.02,1.62,17.14,1.4),Vector4(-1.65,1.71,20.18,1.62),
	Vector4(-1.19,2.28,-11.48,1.85),Vector4(1.19,2.28,-11.48,1.85),
	Vector4(-3.69,2.2,-7.35,1.27),Vector4(3.69,2.2,-7.35,1.27),
	Vector4(-1.53,1.71,-3.08,1.3),Vector4(1.53,1.71,-3.08,1.3),Vector4(.81,1.18,9.05,1.46)]
const CLUSTERS:=[Vector2(-7.65,16.15),Vector2(-3.75,15.54),Vector2(-6.95,12.52),Vector2(-7.6,8.04),Vector2(-6.41,5.36),Vector2(-1.17,7.5),Vector2(1.55,11.42),Vector2(-1.55,12.32),Vector2(6.72,13.74),Vector2(4.24,16.88),Vector2(7.12,5.2),Vector2(7.82,10.55)]
const TREES:=[Vector2(-6.11,17.86),Vector2(5.67,15.25),Vector2(-6.38,9.99),Vector2(6.9,8.17),Vector2(-3.72,4.2),Vector2(5.17,3.13),Vector2(3.73,18.54),Vector2(-4.23,21.57),Vector2(.64,8.84)]
const STONE:="474251"
const LINE:="242132"
const HIGH:="858092"
const BLACK:="1c1c29"
const IRON:="302d3a"
const GLINT:="b29460"
const GOLD:="ddae67"
const WAX:="e4c798"
const OAK:="5d3739"
const LIT:="fff1a1"
const RUBY:="993451"
var medium:={}
var panes:={}
var colors:={}
var door:Array=[]
var ghosts:Array=[]
var tomb:Node3D
var t:=0.
var cut:=0.
var opened:=0.
var portal:=0.
var pixel:bool
var battle:bool
var m=Clay.new(8876)
var obstacles:Array[Rect2]=[]
static var library:={}
var baking:=[]
var yard_spots:Array[MeshInstance3D]=[]
var wisp_material:ShaderMaterial
var night:Environment
var lamps := LAMPS.duplicate()

static func build(low:bool,fight:bool)->Node3D:
	var root:=new()
	root.pixel=low
	root.battle=fight
	if fight:
		root.lamps[9]=Vector4(-4.77,2.2,-6.43,1.27)
		root.lamps[10]=Vector4(4.77,2.2,-6.43,1.27)
	root.m.lookout=true
	root.name="Chapel"
	root.assemble()
	return root

func solid(x:float,z:float,w:float,d:float)->void:
	obstacles.append(Rect2(x-w*.5,z-d*.5,w,d))

func dye(group:String)->ShaderMaterial:
	if medium.has(group):return medium[group]
	var mat:=ShaderMaterial.new()
	mat.shader=Dye
	mat.set_shader_parameter("rose",Gallery.texture("rose_window"))
	mat.set_shader_parameter("lancet",Gallery.texture("glass_stag"))
	mat.set_shader_parameter("ashlar",Gallery.texture("slate"))
	mat.set_shader_parameter("seating",group=="carpet")
	mat.set_shader_parameter("courtyard",group=="yard")
	mat.set_shader_parameter("pixel",pixel)
	mat.set_shader_parameter("distant",group=="skyline")
	mat.set_shader_parameter("hearth",PackedVector4Array(lamps))
	mat.set_shader_parameter("reveal",group not in ["lawns","tiles","carpet","skyline","lights","latch"] and not battle)
	mat.set_shader_parameter("outside",group in ["lawns","yard","folk","skyline","grass","thorns"])
	mat.set_shader_parameter("floor_tile",group=="tiles")
	mat.set_shader_parameter("lawn",group=="lawns")
	mat.set_shader_parameter("shake",group=="grass")
	medium[group]=mat
	return mat

func finish(group:String, host:Node3D=self)->void:
	var piece:MeshInstance3D=m.flush(host,group)
	if piece:piece.material_override=dye(group)

func assemble()->void:
	var env:=WorldEnvironment.new()
	var sky:=Environment.new()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("182037")
	night=sky
	env.environment=sky
	add_child(env)
	# Reuse immutable mesh resources on preview switches. The two render
	# treatments keep separate materials, actors, doors and navigation state.
	if library.has(battle):
		var entry:Dictionary=library[battle]
		obstacles=entry.bounds.duplicate()
		for row in entry.meshes:
			var vis:=MeshInstance3D.new()
			vis.name=row[0]
			vis.mesh=row[1]
			vis.material_override=dye(row[0])
			vis.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(vis)
	else:
		nave()
		if not battle:yard()
		var parts:=[]
		for child in get_children():
			if child is MeshInstance3D:parts.append([str(child.name),child.mesh])
		library[battle]={"bounds":obstacles.duplicate(),"meshes":parts}
	m.rng.seed=561
	if not battle:
		doors()
		for g in [Vector2(-3.82,15.74),Vector2(1.55,11.37),Vector2(-1.12,7.55),Vector2(6.78,13.7)]:
			ghost(g)
	lights()
	for l in lamps:
		if battle and l.z>0:continue
		glow(Vector3(l.x,l.y,l.z),1.48,Color("ff9b46"),.42)
		glow(Vector3(l.x,l.y,l.z),.42,Color("ffd385"),.82)
	for i in (32 if battle else 112):
		var p:=Vector3(m.r(-5.,5.),m.r(.1,3.9)+Sill,m.r(-12.7,-1.2))
		if not battle and i>=26:p=Vector3(m.r(-9.,9.),m.r(.28,4.),m.r(.3,22.6))
		glow(p,m.r(.036,.124),Color("ffcf87") if i%3==0 else Color("a7dcff"),.68,true)

func lights()->void:
	var i:=0
	for l in lamps:
		i+=1
		if battle and l.z>0:continue
		m.save(Vector3(l.x,l.y,l.z))
		if i<=7 or i==14:
			var h:float=l.y-Sill if i<=2 else l.y
			m.drum(0,-h*.50,0,.098,h*.96,.098,IRON)
			m.drum(0,-h+.13,0,.39,.25,.39,STONE,.71,8)
			m.drum(0,-.26,0,.43,.09,.43,GLINT,.77,6)
			m.drum(0,0,0,.271,.43,.27,LIT,.98,6)
			m.drum(0,.309,0,.52,.202,.52,IRON,.23,6)
			m.drum(0,.481,0,.092,.19,.092,GLINT,.0)
			for s in [-1,1]:
				m.bar(Vector3(s*.151,-.23,-.044),Vector3(s*.17,.23,-.044),.021,IRON)
		else:
			var length_:float=l.y-Sill-.267
			m.drum(0,-.267-length_*.5,0,.094,length_,.094,GLINT,.7)
			m.drum(0,-.267-length_+.049,0,.37,.124,.37,GLINT,.49)
			m.drum(0,-.27,0,.39,.09,.39,GLINT,1.32)
			for x in [-.1,0.,.1]:
				candle(x,-.27,.0,.223-absf(x)*.96)
		m.restore()
		if i==7 and not battle: finish("yard_lamps")
	finish("lights")
	
func candle(x:float,y:float,z:float,h:float)->void:
	m.drum(x,y+h*.5,z,.075,h,.075,WAX)
	m.drum(x,y+h+.072,z,.071,.15,.071,LIT,.02)

func glow(p:Vector3,w:float,color:Color,alpha:float,dust:=false)->void:
	if not wisp_material:
		wisp_material=ShaderMaterial.new()
		wisp_material.shader=Light
		wisp_material.render_priority=2
		wisp_material.set_shader_parameter("pixel",pixel)
	var vis:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,w)
	vis.position=p
	if p.z>0.:yard_spots.append(vis)
	vis.mesh=quad
	vis.extra_cull_margin=1.2
	vis.material_override=wisp_material
	vis.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ink motes and candle halos share one tiny material.
	vis.scale=Vector3(1.,1.,1.) if not dust else Vector3(1.,1.,.2)
	add_child(vis)

func cross(x:float,y:float,z:float,s:float,c:String)->void:
	m.box(x,y,z,.088*s,1.32*s,.084*s,c)
	m.box(x,y+s*.222,z,.753*s,.087*s,.083*s,c)
	for v in [-1,1]:m.box(x+v*.36*s,y+.222*s,z,.115*s,.115*s,.105*s,c,PI*.25)

func spire(x:float,y:float,z:float,h:float,w:float)->void:
	m.drum(x,y+h*.31,z,w,h*.62,w,STONE,.88,8)
	for k in [.05,.42,.52,.63]:
		m.drum(x,y+h*k,z,w*1.14,.1,w*1.14,HIGH,1.,8)
	for side in [-1,1]:
		m.box(x+side*.146*w,y+h*.345,z+w*.445,w*.115,h*.25,.052,BLACK)
		m.box(x+side*.146*w,y+h*.391,z+w*.448,w*.051,h*.15,.056,GLINT)
	m.drum(x,y+h*.813,z,w*1.23,h*.39,w*1.23,LINE,.013,8)
	m.ball(x,y+h,z,.14,.2,.14,GOLD)
	cross(x,y+h+.23,z,.35,GLINT)

func arch(x:float,y:float,z:float,r:float,h:float,w:float,paint:String)->void:
	for sign_ in [-1,1]:
		m.box(x+sign_*r,y+h*.5,z,w,h,w,paint)
		m.arc(x-sign_*.45*r,y+h,z,1.45*r,r*1.32,w*.52,paint,0. if sign_>0 else acos(-.45/1.45),acos(.45/1.45) if sign_>0 else PI,9)

func nave()->void:
	# An open arch through the complete facade. Every mass has a back face.
	m.save(Vector3.UP*Sill)
	m.box(0,-.43,-6.7,11.56,.86,13.4,"494657")
	finish("tiles")
	for side in [-1,1]:
		var group:="west" if side<0 else "east"
		m.save(Vector3(5.55*side,0,-6.7),1.,-PI*.5*side)
		Glass.lancets(m,-6.705,6.705,[-4.785,1.595] if side>0 else [-1.595,4.785],2.92,.35,5.82)
		for y in [.17,.77,4.56,5.46,5.8]:
			m.box(0,y,0,13.58,.165,.594,LINE)
			m.box(0,y+.096,0,13.48,.04,.582,HIGH)
		for i in 5:
			var a:=i*3.19-6.38
			m.drum(a,2.9,.154,.64,5.8,.64,"504d5b",.96,8)
			m.box(a,2.32,-.25,.641,4.64,.89,LINE)
			for y in [.24,.6,4.32,5.42]:
				m.box(a,y,-.12,.782,.208,1.32,HIGH)
		m.restore()
		finish(group)
	m.save(Vector3(0,0,-13.35))
	Glass.lancets(m,-5.87,-1.87,[-2.807],3.73,.41,6.24)
	Glass.lancets(m,1.87,5.87,[2.807],3.73,.41,6.24)
	Glass.round_light(m,3.394,1.62,1.87,0.,6.24,.41,true)
	m.restore()
	for s in [-1,1]:
		m.box(s*3.524,2.74,-13.12,.63,5.48,.421,LINE)
		for j in range(5):
			m.box(s*(3.55+.178*j),1.26+.174*j,-12.56,.185,2.52+.346*j,.213,GLINT if j%3==0 else STONE)
			m.box(s*(3.55+.178*j),2.5+.342*j,-12.56,.224,.084,.251,HIGH)
	m.tri(Vector3(-5.5,5.72,-13.32),Vector3(5.5,5.72,-13.32),Vector3(0,9.,-13.32),STONE)
	for s in [-1,1]:
		m.box(s*1.878,3.8,-12.63,.369,7.,.36,LINE)
		m.box(s*1.871,4.112,-12.49,.079,6.2,.169,GLINT)
	arch(0,0,-12.84,1.865,3.473,.226,HIGH)
	finish("apse")
	front()
	pews()
	m.restore()
	if battle:return
	solid(0,-13.31,11.42,.74)
	solid(0,-11.31,3.21,1.02)
	for s in [-1,1]:
		solid(s*5.45,-6.7,.65,13.5)
		solid(s*3.22,.01,4.34,.74)
		solid(s*2.07,1.19,.38,2.39)
		for j in 4:solid(s*2.895,-2.31-j*1.19,2.84,.532)
	for i in 3:solid(-3.95,-7.93-i*1.77,.988,1.589)

func front()->void:
	if battle:return
	for s in [-1,1]:
		m.save(Vector3.ZERO,1.,0. if s==1 else PI)
		Glass.lancets(m,1.7,5.696,[3.164],3.51,.51,6.16)
		Glass.fill(m,1.012,1.7,0,2.14,.51)
		m.restore()
		m.box(s*4.981,3.493,0,1.74,6.986,1.41,LINE)
		m.box(s*4.981,3.52,.213,1.56,7.04,1.205,STONE)
		for y in [.198,.639,3.923,5.761,6.953]:
			m.box(s*4.981,y,.09,1.98,.211,1.9,HIGH)
			m.box(s*4.981,y-.131,.09,2.04,.088,1.94,LINE)
		for j in range(2):
			m.box(s*(4.356+j*1.25),3.544,.78,.238,6.977,.442,STONE)
			spire(s*(4.352+j*1.25),6.983,.727,2.414,.596)
		spire(s*4.981,6.973,.0,5.012,1.693)
		m.box(s*2.161,3.25,.285,.587,6.5,.66,LINE)
		m.box(s*2.161,3.26,.637,.25,6.52,.15,HIGH)
		for slot in [-.225,.225]:
			m.box(s*4.981+slot,2.586,.857,.234,2.456,.099,BLACK)
			m.box(s*4.981+slot,2.714,.912,.05,1.67,.016,GLINT)
		for j in range(7):
			m.box(s*(2.74+j*.413),.43,.318,.328,.461,.13,LINE)
		m.box(s*3.02,.79,.45,2.361,.19,.526,HIGH)
		m.drum(s*1.299,1.09,.478,.35,2.18,.35,HIGH,.95)
		for a in [.16,1.907]:
			m.box(s*1.297,a,.478,.53,.21,.53,GLINT)
		m.beam(Vector3(2.083*s,1.9,.65),Vector3(0,3.907,.65),.191,.216,HIGH)
		spire(s*2.161,6.406,.338,2.16,.64)
	Glass.round_light(m,5.376,1.405,1.7,2.14,7.15,.51,false)
	for side in [-1.,1.]:
		m.quad(Vector3(1.7*side,6.156,.241),Vector3(5.41*side,6.156,.241),Vector3(3.59*side,7.15,.241),Vector3(1.7*side,7.15,.241),STONE)
	m.tri(Vector3(-3.59,7.15,.24),Vector3(3.59,7.15,.24),Vector3(0,9.09,.24),STONE)
	m.box(0,2.127,.241,2.034,.265,.36,LINE)
	arch(0,0,.384,1.04,1.785,.219,LINE)
	arch(0,0,.437,1.268,1.785,.186,HIGH)
	arch(0,0,.477,1.139,1.785,.066,GLINT)
	cross(0,7.679,.338,.962,GOLD)
	for s in [-1,1]:
		m.beam(Vector3(5.807*s,5.934,.47),Vector3(.0,9.221,.47),.25,.265,HIGH)
	finish("facade")
	for s in [-1,1]:
		m.box(s*2.803,7.542,-6.7,7.001,.263,14.2,BLACK,-s*.516)
		for i in range(15):
			m.box(s*2.827,7.69,-.217-i*.912,7.035,.074,.083,STONE,-s*.516)
		for i in range(6):
			m.box(s*(i+1)*.937,9.29-(i+1)*.531,-6.7,.109,.145,14.23,LINE)
	m.box(0,9.316,-6.7,.21,.264,14.54,STONE)
	for z in [-1.,-3.,-5.,-7.,-9.,-11.,-13.]:cross(0,9.713,z,.502,HIGH)
	finish("roof")

func doors()->void:
	for s in [-1,1]:
		var leaf:=Node3D.new()
		leaf.position=Vector3(s*1.051,Sill,.104)
		m.box(-s*.508,1.027,0,1.023,2.051,.096,OAK)
		for k in 5:
			m.box(-s*(.112+k*.197),1.024,.05,.018,2.029,.016,LINE)
		for y in [.13,.495,1.62,1.938]:
			m.box(-s*.514,y,.05,1.037,.077,.112,GLINT)
			for i in 4:m.ball(-s*(.105+.233*i),y,.114,.046,.046,.046,HIGH)
		m.arc(-s*.849,.877,.116,.086,.094,.023,GOLD,0.,TAU,12)
		add_child(leaf)
		finish("leaves",leaf)
		door.append(leaf)
	tomb=Node3D.new()
	tomb.position=Vector3(3.95,.927,-10.793)
	add_child(tomb)
	m.box(0,0,.88,1.555,.081,1.713,IRON)
	for i in 6:m.box(0,.066,.188+.286*i,1.49,.068,.244,OAK)
	for s in [-1,1]:m.box(s*.614,.131,.883,.121,.074,1.761,GLINT)
	m.arc(0,.224,1.58,.142,.136,.03,GOLD,0.,TAU,12)
	finish("latch",tomb)
	
func pews()->void:
	m.box(0,.028,-6.468,2.438,.043,12.84,"673049")
	for s in [-1,1]:
		for x in [1.02,1.122]:m.box(s*x,.059,-6.468,.034,.02,12.84,GLINT)
		for i in 22:
			m.box(s*.96,.073,-.537-i*.557,.109,.024,.109,GOLD,PI*.0,PI*.25)
	m.box(0,.083,-11.918,5.41,.165,2.097,STONE)
	m.box(0,.207,-11.995,4.24,.111,1.627,HIGH)
	for s in [-1,1]:
		m.box(s*1.167,.618,-11.938,.433,.732,.72,STONE)
		m.box(s*1.167,.677,-11.541,.199,.58,.142,GLINT)
	m.box(0,.965,-11.938,3.216,.182,1.049,HIGH)
	m.box(0,.737,-11.416,.676,.679,.039,RUBY)
	cross(0,.765,-11.385,.39,GOLD)
	m.box(0,1.097,-11.934,.219,.072,.264,GLINT)
	cross(0,1.633,-11.943,.786,GOLD)
	for j in range(4):
		for s in [-1,1]:
			m.save(Vector3(s*(3.669 if battle else 2.895),0,-2.31-j*1.19))
			m.box(0,.355,0,2.841,.104,.48,OAK)
			m.box(0,.618,.203,2.816,.481,.118,OAK)
			for y in [.419,.865]:
				m.box(0,y,.217,2.828,.07,.149,"95603d")
			for x in [-1.354,1.354]:
				m.box(x,.315,0,.149,.624,.498,LINE)
				m.box(x,.641,0,.188,.082,.517,GLINT)
			for k in 9:m.box(-1.1+k*.274,.597,.267,.02,.344,.036,LINE)
			m.restore()
	if not battle:
		for i in 3:
			m.save(Vector3(-3.95,0,-7.93-i*1.77))
			m.box(0,.289,0,.809,.576,1.419,OAK)
			m.box(0,.611,0,.879,.076,1.479,"82484a")
			for x in [-.408,.408]:
				m.box(x,.651,0,.049,.046,1.468,GLINT)
				for z in [-.372,.372]:m.box(x,.411,z,.097,.067,.244,GOLD)
			var label:String=["dfa64a","638aff","ed495d"][i]
			m.box(0,.679,.562,.212,.063,.21,label,.0,PI*.25)
			m.box(0,.675,0,.057,.046,.662,WAX)
			m.box(0,.675,-.123,.397,.046,.053,WAX)
			for z in [-.712,.712]:m.box(0,.651,z,.826,.046,.042,GOLD)
			for j in i+1:candle(-.126*(i)+j*.252,.662,-.493,.161)
			m.restore()
		m.box(3.95,.039,-9.916,1.826,.046,2.07,"100e19")
		for i in 8:m.box(3.95,.078,-10.679+i*.197,1.49,.022,.135,"241d2d")
	finish("carpet")
	
func yard()->void:
	m.box(0,-.15,0,145.,.30,145.,"262938")
	finish("lawns")
	for i in 7:
		var h:=(7-i)*.12
		m.box(0,h*.5,.199+i*.317,4.398,h,.336,"615d6f")
		m.box(0,h-.041,.355+i*.317,4.39,.07,.043,HIGH)
	for s in [-1,1]:
		m.box(s*2.067,.417,1.112,.317,.919,2.53,STONE,.0,.0,.333)
		m.beam(Vector3(s*2.073,.495,2.43),Vector3(s*2.073,1.247,.129),.449,.19,HIGH)
		for z in [.21,2.41]:
			m.box(s*2.078,.614 if z<1. else .31,z,.57,1.238 if z<1. else .62,.55,STONE)
		m.box(s*9.762,.364,10.89,.48,.723,23.224,STONE)
		for j in 20:
			m.box(s*9.762,.672,j*1.18,.58,1.32,.196,LINE)
		m.box(s*5.52,.301,20.15,8.256,.615,.45,STONE)
		for j in 28:
			var xx:float=s*(1.904+j*.291)
			var h:float=1.68+.26*cos(j*.34)
			m.bar(Vector3(xx,.49,20.15),Vector3(xx,h,20.15),.034,BLACK)
			m.drum(xx,h+.089,20.15,.148,.233,.148,GLINT,.032,5)
		m.box(s*5.62,.904,20.15,8.001,.114,.099,IRON)
		m.box(s*5.62,1.231,20.15,8.001,.114,.099,IRON)
		m.box(s*1.67,1.01,20.15,.506,2.02,.593,STONE)
		m.save(Vector3(s*1.414,.089,20.15),1.,s*.941,s*.116)
		for j in 6:
			var h:float=2.134-j*.113
			m.bar(Vector3(-s*j*.251,.049,0),Vector3(-s*j*.251,h,0),.041,IRON)
			m.drum(-s*j*.251,h+.078,0,.158,.192,.158,GLINT,.0,6)
		for y in [.251,1.191]:
			m.box(-s*.634,y,0,1.38,.089,.109,BLACK)
		m.arc(-s*.618,.769,0,.458,.443,.046,IRON)
		m.restore()
		solid(s*5.581,20.15,8.4,.59)
		solid(s*1.054,20.678,.838,1.338)
	for g in CLUSTERS:
		solid(g.x,g.y,1.58,1.218)
		m.save(Vector3(g.x,0,g.y),m.r(.84,1.11),m.r(-.211,.191))
		headstone(0,0,1.033,true)
		headstone(.567,.354,.489,false)
		headstone(-.513,-.359,.631,false)
		m.shade(0,0,2.51,1.776,.66)
		m.restore()
	headstone(-5.88,10.78,1.344,true)
	solid(-5.88,10.78,1.19,.496)
	for s in [-1,1]:
		for j in range(9):candle(-5.79+s*m.r(.15,.538),.01,11.162+m.r(-.11,.11),m.r(.081,.271))
	for g in TREES:
		tree(g.x,g.y,m.r(.827,1.26))
		solid(g.x,g.y,.469,.565)
	hearse()
	solid(6.08,5.9,2.397,3.12)
	finish("yard")
	for i in range(385):
		var x:float=m.r(-9.512,9.512)
		var z:float=m.r(2.48,20.)
		if absf(absf(x)-3.9*pow(maxf(0.,sin(clampf((z-3.)/15.,0.,1.)*PI)),1.35))<1.18:continue
		for j in range(5):
			var x0:float=x+m.r(-.187,.187)
			var z0:float=z+m.r(-.173,.173)
			m.tri(Vector3(x0-.047,0,z0),Vector3(x0+.047,0,z0+.044),Vector3(x0+m.r(-.088,.113),m.r(.069,.291),z0-.036),m.pick(["34414a","4b5158","434c52","596655"]))
	finish("grass")
	# Distant layers of cypress and grave arches carry the silhouette through
	# a full rotation. No camera-facing scenic card is used.
	for i in 76:
		var a:=i*TAU/76.
		# Keep the skyline outside the apse, including the canopy radius.
		m.save(Vector3(sin(a)*m.r(16.,23.),0.,cos(a)*m.r(25.,29.)+8.))
		var h:float=m.r(3.37,8.51)
		m.drum(0,h*.5,0,.429,h,.436,LINE,.3,6)
		for j in 6:
			var rad:float=m.r(1.93,3.62)*(1.-.133*j)
			m.drum(m.r(-.16,.16),h*(.39+.131*j),0,rad,h*.51,rad*.8,"1a2431",.084,8)
		m.restore()
	for i in range(36):
		m.save(Vector3(0,0,8.),1.,TAU*i/36.)
		m.box(0,1.,26.,5.57,2.,1.14,STONE)
		m.box(2.491,2.376,26.,.776,5.,1.415,LINE)
		arch(0,1.962,26.,2.267,2.161,.473,STONE)
		m.restore()
	# Close the distant horizon with uneven clustered slate roofs.
	for i in 64:
		m.save(Vector3(0,0,8.),1.,TAU*i/64.)
		var a0:float=m.r(4.6,13.2)
		var w0:float=m.r(3.2,5.3)
		m.box(.0,a0*.5,32.,w0,a0,4.,"2f3044")
		m.box(.68,a0+.9,32.,.37,3.025,.43,LINE)
		m.drum(0.,a0+1.07,32.,w0*1.39,2.15,5.61,"202538",.046,4)
		for j in 3:m.box(j*.6-.6,a0-1.47,29.97,.19,.88,.084,GLINT if i%3==0 else LINE)
		m.restore()
	finish("skyline")
	# Fences and brambles make a foreground plane on both sides of the gate.
	for side in [-1.,1.]:
		for i in 17:
			var x0:float=side*m.r(2.49,13.1)
			var z0:float=m.r(23.5,28.4)
			m.save(Vector3(x0,0,z0),m.r(.76,1.52),m.r(-.28,.18))
			headstone(0.,0.,1.26,true)
			m.restore()
		for i in 9:tree(side*m.r(4.,13.65),m.r(23.2,28.7),m.r(.64,1.71))
		for i in 15:tree(side*m.r(10.5,17.6),m.r(0.,24.),m.r(1.12,2.28))
	finish("thorns")

func headstone(x:float,z:float,s:float,carved:bool)->void:
	m.save(Vector3(x,0,z),s,0.,m.r(-.142,.142))
	var rock:String=m.pick(["524d58","65606b","78747c","52535f"])
	m.box(0,.112,0,.927,.212,.422,LINE)
	m.box(0,.464,0,.71,.924,.256,rock)
	m.coin(0,.897,0,.713,.698,.256,rock,12)
	if carved:
		m.arc(0,.901,.131,.281,.271,.019,HIGH,0.,PI,10)
		cross(0,.847,.138,.357,LINE)
		for i in range(3):
			m.box(0,.363+i*.071,.135,m.r(.221,.48),.031,.019,LINE)
		m.ball(.167,.147,.14,.45,.221,.283,"485548",0.,6)
	m.restore()

func tree(x:float,z:float,s:float)->void:
	m.save(Vector3(x,0,z),s,m.r(0,TAU))
	m.shade(0,0,2.41,1.814,.68)
	for j in range(6):
		m.bar(Vector3(0,.319,0),Vector3(.769*sin(j),.028,.737*cos(j)),.151,LINE,5,.19)
	branch(Vector3(0,-.13,0),Vector3(.242,1.776,.115),.264,5)
	m.restore()

func branch(a:Vector3,v:Vector3,width:float,layers:int)->void:
	var b:=a+v
	m.bar(a,b,width,m.pick(["252332","2b2330","292937"]),6,.63 if layers>0 else .03)
	if layers<=0:return
	for j in 2:
		var t0:float=m.r(-.637,.403)+j*3.12+v.x*.85+v.z*1.2
		var flat:float=m.r(.21,1.1)
		var child:=Vector3(sin(t0)*flat,m.r(.287,.89),cos(t0)*flat).normalized()*v.length()*m.r(.61,.866)
		branch(b,child,width*.627,layers-1)

func hearse()->void:
	m.save(Vector3(6.08,0.,5.9),.90,.356,-.099)
	m.shade(0,0,3.56,4.19,.747)
	m.box(0,.556,0,1.76,.192,2.884,BLACK)
	m.box(0,1.233,0,1.426,1.349,2.264,OAK)
	m.box(0,1.97,0,1.806,.158,2.712,IRON)
	m.box(0,2.11,0,1.656,.142,2.439,LINE)
	for s in [-1,1]:
		m.box(s*.755,1.426,0,.106,.684,2.121,BLACK)
		for z in [-1.08,0.,1.08]:
			m.box(s*.768,1.328,z,.183,1.328,.096,GLINT)
			m.drum(s*.768,2.214,z,.166,.391,.166,GOLD,.01)
		for z in [-.973,.882]:
			m.save(Vector3(s*.893,.482,z),1.,PI*.5)
			m.arc(0,0,0,.489,.491,.065,BLACK,0.,TAU,13)
			for j in 5:
				m.box(0,0,0,.067,.967,.071,OAK,j*PI/5.)
			m.coin(0,0,0,.225,.227,.222,GLINT,8)
			m.restore()
	m.box(0,1.218,1.184,.962,1.02,.095,IRON)
	cross(0,1.244,1.29,.58,GLINT)
	m.restore()

func ghost(g:Vector2)->void:
	var shade:=Node3D.new()
	add_child(shade)
	shade.position=Vector3(g.x,0.,g.y-.12)
	var figure:=Sprite3D.new()
	figure.texture=Gallery.texture("page_boy")
	figure.pixel_size=1.02/figure.texture.get_height()
	figure.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	figure.modulate=Color(.78,.84,1.,.96)
	figure.shaded=false
	shade.add_child(figure)
	ghosts.append(shade)

func page_boy()->Node3D:
	ghost(Vector2(-1.,18.82))
	var boy:Node3D=ghosts.pop_back()
	boy.position.y=1.03
	boy.scale=Vector3.ONE*1.28
	boy.get_child(0).modulate=Color(.96,.97,1.,1.)
	return boy

func pulse(index:int, intensity:float)->void:
	if not medium.has("carpet"): return
	var point:Vector2=[Vector2(-3.95,-9.7),Vector2(-3.95,-11.47),Vector2(-3.95,-7.93),Vector2(3.95,-9.916)][clampi(index,0,3)]
	for key in ["carpet","tiles","latch"]:
		if medium.has(key): medium[key].set_shader_parameter("knock",Vector3(point.x,point.y,intensity))

func tick(delta:float,cam:Camera3D,focus:Vector3,within:bool,unlatched:bool,aspect:float)->void:
	t+=delta
	var camera_axis:=cam.global_basis.z
	var depth:float=(cam.global_position-focus).dot(camera_axis)
	var center:=cam.unproject_position(focus)/Vector2(cam.get_viewport().size)
	var inside:=within or battle
	var fade:=1. if inside or (focus.z<1.8 and absf(focus.x)<2.31) else 0.
	cut=move_toward(cut,fade,delta*3.61) if t>delta else fade
	night.background_color=Color("232944").lerp(Color("04030a"),cut)
	portal=move_toward(portal,1. if focus.z<2.77 and focus.z> -2.4 and absf(focus.x)<2.15 else 0.,delta*3.2)
	opened=move_toward(opened,1. if unlatched else 0.,delta*2.14)
	if tomb:tomb.rotation.x=opened*1.468
	for i in door.size():door[i].rotation.y=(1. if i==0 else -1.)*portal*1.515
	for light in yard_spots: light.visible=cut<.6
	for i in ghosts.size():
		var age:=fmod(t+float(i)*4.33+1.31,17.)
		ghosts[i].visible=age<4.42 and cut<.6
		if age<4.42:
			ghosts[i].position.y=-.42+1.93*smoothstep(0.,1.26,age)*(1.-smoothstep(3.17,4.42,age))+.049*sin(4.*age)
			ghosts[i].rotation.y=cam.rotation.y
	for group in medium:
		var mat:ShaderMaterial=medium[group]
		var opacity:=1.
		mat.set_shader_parameter("interior",cut)
		if group=="roof":opacity=1.-cut
		elif group=="yard_lamps": opacity=1.-cut
		elif group in ["leaves","facade"]:opacity=1.-cut*smoothstep(.012,.22,camera_axis.z)
		elif group=="apse":opacity=1.-cut*smoothstep(.012,.22,-camera_axis.z)
		elif group=="west":opacity=1.-cut*smoothstep(.012,.22,-camera_axis.x)
		elif group=="east":opacity=1.-cut*smoothstep(.012,.22,camera_axis.x)
		mat.set_shader_parameter("exposure",opacity)
		mat.set_shader_parameter("front",depth)
		mat.set_shader_parameter("hero",center)
		mat.set_shader_parameter("aspect",aspect)
		mat.set_shader_parameter("t",t)
	if wisp_material:
		wisp_material.set_shader_parameter("t",t)
