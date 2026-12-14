extends RefCounted
## Aerial observatory. Dimensions are in metres; only clock hands and
## gyroscope hoops move. Staging never needs a scene or an import cache.

const Clay = preload("res://paper_kiln.gd")
const PORCELAIN := "fffdf5"
const MILK := "eeeef5"
const PEWTER := "c9cedf"
const STEEL := "969db9"
const LEAD := "646579"
const INK := "393645"
const VELVET := "201e31"
const GILT := "c49b62"
const LEMON := "f5d291"
const CARAMEL := "95663c"
const GLASS := "a9c9e4"
const ICE := "e1f9ff"
const BLUE := "6c8db4"
const HEART := "9b3044"

const Z := Vector3.BACK
const Y := Vector3.UP
const X := Vector3.RIGHT
static var library:Dictionary={}
static var porcelain:ShaderMaterial

class Orrery extends Node3D:
	var dials:Array[Node3D]=[]
	var rates:Array[float]=[]
	var time:=0.0
	func engage(n:Node3D,speed:float)->void:
		dials.append(n)
		rates.append(speed)
	func _process(delta:float)->void:
		time+=delta
		for j in dials.size():
			dials[j].rotation.z=fposmod(time*rates[j],TAU)

static func _paint()->ShaderMaterial:
	if porcelain: return porcelain
	var shade:=Shader.new()
	shade.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 light;
varying float depth;
void vertex(){
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float facing=dot(n,normalize(vec3(-.52,.68,.49)));
	float fill=0.33*smoothstep(-.53,-.24,facing)+0.31*smoothstep(-.03,.04,facing)+0.36*smoothstep(.58,.69,facing);
	light=mix(vec3(.72,.747,.84),vec3(1.065,1.047,1.01),fill);
	depth=-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).z;
}
void fragment(){
	vec3 pigment=COLOR.rgb;
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	float edge=1.-smoothstep(.04,.21,abs(dot(normalize(VERTEX),face)));
	float jewel=step(.16,pigment.b-pigment.r);
	vec3 tint=pigment*light;
	tint*=1.-edge*.19;
	tint+=jewel*.085*vec3(.69,.80,.94);
	tint=mix(tint,vec3(.91,.896,.93),.34*smoothstep(28.,92.,depth));
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(max(vec3(0.),tint),vec3(2.2));
}
"""
	porcelain=ShaderMaterial.new()
	porcelain.shader=shade
	return porcelain

static func _mesh(m,key:String)->ArrayMesh:
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=m.vertices
	arr[Mesh.ARRAY_NORMAL]=m.normals
	arr[Mesh.ARRAY_COLOR]=m.tints
	arr[Mesh.ARRAY_INDEX]=m.indices
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	model.surface_set_material(0,_paint())
	library[key]=model
	return model

static func _put(root:Node3D,key:String,p:=Vector3.ZERO)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=key.replace(".","_")
	n.mesh=library[key]
	n.position=p
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	return n

static func _xy(a:float)->Vector3:
	return Vector3(cos(a),sin(a),0.)

## Extruded arc, optionally open at both ends. No billboards.
static func _rim(m,center:Vector3,r:float,width:float,thickness:float,c:String,start:=0.,sweep:=TAU,steps:=48)->void:
	var z:=Z*(.5*thickness)
	var a:=_xy(start)
	var outer:=center+r*a
	var inner:=center+(r-width)*a
	if sweep<TAU-.001:m.quad(inner-z,outer-z,outer+z,inner+z,c)
	for j in range(1,steps+1):
		a=_xy(start+sweep*j/steps)
		var q:=center+r*a
		var p:=center+(r-width)*a
		m.quad(inner+z,outer+z,q+z,p+z,c)
		m.quad(inner-z,p-z,q-z,outer-z,c)
		m.quad(outer-z,q-z,q+z,outer+z,c)
		m.quad(inner-z,inner+z,p+z,p-z,c)
		inner=p
		outer=q
	if sweep<TAU-.001:m.quad(inner+z,outer+z,outer-z,inner-z,c)

static func _diamond(m,p:Vector3,w:float,h:float,c:String)->void:
	var x:=X*w*.5
	var y:=Y*h*.5
	var f:=p+Z*w*.22
	var a:=[p-x,p+y,p+x,p-y]
	for i in 4:
		m.tri(f,a[(i+1)%4],a[i],c)
		m.tri(p-Z*w*.22,a[i],a[(i+1)%4],c)

static func _spire(m,p:Vector3,h:float,w:float)->void:
	m.drum(p.x,p.y+h*.20,p.z,w*.49,h*.40,w*.49,PORCELAIN,.76,6)
	m.drum(p.x,p.y+h*.38,p.z,w*.73,h*.056,w*.73,LEAD,.79,6)
	m.drum(p.x,p.y+h*.42,p.z,w*.94,h*.05,w*.94,LEMON,.93,6)
	m.drum(p.x,p.y+h*.714,p.z,w,h*.572,w,GILT,.013,6)

static func _pendant(m,p:Vector3,s:float)->void:
	m.save(p,s)
	m.drum(0,-.105,0,.69,.21,.69,LEAD,1.19,8)
	m.drum(0,-.19,0,.76,.085,.76,LEMON,1.08,8)
	m.drum(0,-.445,0,.26,.468,.26,PORCELAIN,2.65,8)
	m.drum(0,-.707,0,.27,.115,.27,GILT,.91,8)
	m.drum(0,-.98,0,.03,.47,.03,LEAD,6.,6)
	m.ball(0,-.823,0,.154,.19,.154,LEMON,0.,6)
	m.restore()

static func _crystal(m,p:Vector3,h:float,w:float,lean:Vector3)->void:
	var bottom:=p-Y*.06*h
	var tip:=p+Y*h+lean
	var colors:=[ICE,GLASS,BLUE,"677193",PEWTER,PORCELAIN]
	for k in 6:
		var a:=TAU*k/6.
		var b:=TAU*(k+1)/6.
		var l:=p+Vector3(cos(a)*w,h*(.34+.12*sin(a)),sin(a)*w)+lean*.35
		var r:=p+Vector3(cos(b)*w,h*(.34+.12*sin(b)),sin(b)*w)+lean*.35
		m.tri(bottom,l,r,colors[(k+2)%6])
		m.tri(l,tip,r,colors[k])
		if k%2==0:m.bar(l,tip,.021,LEAD,4)

## A cusped arch with a visible curved soffit, cut through the wall.
static func _bay(m,span:float,rise:float,depth:float,dh:float,detail:bool)->void:
	var z:=Z*depth*.5
	var cap:=rise+dh
	for side in [-1.,1.]:
		var a:=Vector3(side*span*.5,0.,0.)
		for j in range(1,13):
			var u:=j*PI/24.
			var b:=Vector3(side*span*.5*(1.-sin(u)*sin(u)),rise*sin(u)*(1.-.12*cos(u)),0.)
			var qa:=Vector3(a.x,cap,0.)
			var qb:=Vector3(b.x,cap,0.)
			m.quad(a+z,b+z,qb+z,qa+z,MILK)
			m.quad(a-z,qa-z,qb-z,b-z,MILK)
			m.quad(a+z,a-z,b-z,b+z,PEWTER)
			for f in [1.,-1.]:
				var dz:Vector3=z*f
				m.bar(a+dz,b+dz,.031,LEAD,5)
				if detail:
					m.bar(a+dz+Y*.11,b+dz+Y*.11,.035,GILT,5)
					if j%3==0:m.beam(b+dz+Y*.145,b+dz+Y*.28,.031,.035,STEEL)
			a=b

static func _clock(m)->void:
	m.coin(0,0,0,2.464,2.464,.16,INK,48)
	m.coin(0,0,.093,2.338,2.338,.078,LEMON,48)
	m.coin(0,0,.15,2.203,2.203,.058,VELVET,48)
	m.coin(0,0,.185,2.08,2.08,.042,PORCELAIN,48)
	for row in [[1.022,.025,CARAMEL],[.748,.022,LEAD],[.689,.019,GILT],[.27,.027,STEEL]]:
		_rim(m,Z*.22,row[0],row[1],.017,row[2])
	for i in 60:
		m.save(Z*.224,1.,0.,i*TAU/60.)
		if i%5==0:
			m.box(0,.872,0,.065,.21,.025,INK)
			m.box(0,.785,.016,.097,.023,.014,INK)
			m.box(0,.961,.016,.097,.023,.014,INK)
			if i%15==0:_diamond(m,Y*.554,.137,.439,GILT)
			else:m.box(0,.544,0,.02,.218,.014,STEEL)
		else:m.box(0,.962,0,.024,.067,.017,STEEL)
		m.restore()
	m.coin(0,0,.264,.222,.222,.088,INK,12)
	m.coin(0,0,.34,.138,.138,.048,LEMON,12)
	m.coin(0,0,.37,.079,.079,.027,HEART,12)

static func _hands()->void:
	if library.has("Minutes"):return
	for hand in ["Minutes","Hours"]:
		var m:=Clay.new()
		var tall:bool=hand=="Minutes"
		var reach:=.928 if tall else .678
		m.save(Vector3.ZERO,1.,0.,1.03 if tall else -.94)
		m.box(0,reach*.331,.0,.05 if tall else .086,reach*.96,.024,VELVET)
		_diamond(m,Y*(reach*.727),.11 if tall else .16,reach*.54,INK)
		m.coin(0,-.117,0,.133,.133,.05,GILT,10)
		m.restore()
		_mesh(m,hand)

static func _turret()->void:
	var m:=Clay.new()
	# Pierced lantern base, not a solid rectangular shaft.
	for row in [[.08,3.65,.16,LEAD],[.22,3.71,.164,PORCELAIN],[.33,3.58,.072,GILT],[.487,3.38,.278,MILK],[.66,3.49,.103,STEEL],[.74,3.51,.076,PORCELAIN],[4.66,3.28,.23,PEWTER],[4.83,3.395,.126,GILT],[4.949,3.532,.12,INK],[5.093,3.572,.163,PORCELAIN],[6.45,3.28,.09,LEAD],[6.564,3.41,.143,PORCELAIN],[6.662,3.442,.058,GILT],[9.466,3.5,.18,LEAD],[9.571,3.596,.102,GILT],[9.71,3.62,.172,PORCELAIN],[9.839,3.4,.093,STEEL]]:
		m.box(0,row[0],0,row[1],row[2],row[1],row[3])
	m.drum(0,-.36,0,1.16,.79,1.16,PEWTER,2.97,8)
	m.drum(0,-.71,0,1.29,.16,1.29,INK,1.12,8)
	_pendant(m,Vector3(0,-.82,0),1.265)
	m.box(0,5.813,0,2.761,1.31,2.761,MILK)
	m.box(0,8.08,0,2.791,2.836,2.791,MILK)
	m.drum(0,10.16,0,3.32,.57,3.32,PEWTER,.62,8)
	m.drum(0,10.515,0,2.28,.19,2.28,INK,.95,8)
	for i in 4:
		m.save(Vector3.ZERO,1.,i*PI*.5)
		var corner:=Vector3(1.38,0,1.38)
		_pendant(m,corner,.891)
		m.box(1.38,5.19,1.38,.424,9.13,.424,MILK)
		m.box(1.38,2.2,1.62,.17,3.185,.121,PORCELAIN)
		m.box(1.38,2.39,1.69,.038,2.923,.033,GILT)
		m.box(1.406,7.34,1.613,.107,4.172,.06,STEEL)
		m.box(1.406,7.34,1.66,.041,4.172,.046,LEMON)
		for y in [1.074,3.003,4.42,5.483,6.13,9.13,10.037]:
			m.box(1.38,y,1.38,.498,.086,.498,GILT if y<5. else STEEL)
		m.save(Vector3(0,3.046,1.387))
		_bay(m,2.343,1.298,.38,.238,true)
		m.restore()
		for side in [-1.,1.]:
			m.box(side*1.099,1.895,1.54,.102,2.31,.135,LEAD)
			m.box(side*1.099,1.895,1.62,.056,2.31,.079,LEMON)
			m.beam(Vector3(side*.009,3.046,1.58),Vector3(side*.552,3.72,1.58),.09,.09,STEEL)
			m.beam(Vector3(side*1.075,3.046,1.58),Vector3(side*.552,3.72,1.58),.087,.088,STEEL)
			_diamond(m,Vector3(side*.923,4.113,1.61),.24,.423,GILT)
		m.bar(Vector3(0,.72,1.38),Vector3(0,3.426,1.38),.069,PEWTER,8)
		_rim(m,Vector3(0,3.739,1.58),.279,.051,.099,LEAD,0.,TAU,16)
		for j in range(-3,4):
			m.save(Vector3(.355*j,5.57,1.412))
			m.box(0,0,0,.228,.662,.088,LEAD)
			m.coin(0,.329,0,.228,.228,.088,LEAD,8)
			m.box(.0,.0,.047,.121,.596,.017,GLASS)
			m.box(.0,.147,.062,.029,.322,.023,LEMON)
			m.restore()
		m.save(Vector3(0,8.05,1.393))
		_clock(m)
		m.restore()
		_spire(m,corner+Y*9.792,2.39,.388)
		for k in range(-2,3):
			m.box(k*.483,10.108,1.487,.181,.652,.197,MILK)
			_spire(m,Vector3(k*.483,10.417,1.487),.419+(2-abs(k))*.29,.19)
		_crystal(m,Vector3(.5,10.217,.56),2.193,.426,Vector3(.443,0.,.126))
		_crystal(m,Vector3(-.124,10.091,1.128),1.443,.243,Vector3(-.223,0.,.354))
		m.restore()
	_crystal(m,Y*10.475,3.526,.745,Vector3(.201,0,-.154))
	_mesh(m,"Chronometer")

static func tower(height:float=14.)->Node3D:
	if not library.has("Chronometer"):_turret()
	_hands()
	var root:=Orrery.new()
	root.name="Daybreak"
	root.scale=Vector3.ONE*(maxf(height,.1)/14.)
	_put(root,"Chronometer")
	for i in 4:
		var mount:=Node3D.new()
		root.add_child(mount)
		mount.rotation.y=PI*.5*i
		var a:=_put(mount,"Minutes",Vector3(0,8.05,1.705))
		var b:=_put(mount,"Hours",Vector3(0,8.05,1.663))
		root.engage(a,-.19)
		root.engage(b,-.19/12.)
	return root
static func arcade(length:float=18.)->Node3D:
	var root:=Node3D.new()
	root.name="ProcessionalWay"
	var count:=clampi(roundi(length/3.6),1,24)
	var key:="Bridge"+str(count)
	if not library.has(key):
		var m:=Clay.new()
		var w:=count*3.6
		m.box(0,-.145,0,w,.29,2.29,MILK)
		for j in count+1:
			var x:=j*3.6-w*.5
			m.box(x,-2.06,0,.398,3.38,1.73,PORCELAIN)
			m.box(x,-3.557,0,.517,.184,1.87,GILT)
			_pendant(m,Vector3(x,-3.648,0),.592)
			if j==count:break
			m.save(Vector3(x+1.8,-3.025,0.))
			_bay(m,3.227,2.267,1.73,.491,true)
			m.restore()
			for sign_ in [-1.,1.]:
				var z:float=sign_*1.032
				for k in 5:
					var u:=x+.718*k
					m.box(u,.423,z,.066,.917,.066,GILT)
					m.box(u+.36,.827,z,.744,.073,.102,LEAD)
					_diamond(m,Vector3(u+.36,.45,z),.205,.423,GILT)
				m.box(x+1.8,-.205,z,3.6,.12,.265,GILT)
				m.box(x+1.8,-.367,z,3.6,.174,.266,STEEL)
				m.box(x,0.,z,.234,1.601,.246,PORCELAIN)
				_spire(m,Vector3(x,.79,z),.563,.175)
		_mesh(m,key)
	_put(root,key)
	root.scale.x=maxf(.1,length)/(count*3.6)
	return root

static func engine()->Node3D:
	var root:=Orrery.new()
	root.name="Heliograph"
	var orb:=Vector3(3.05,6.,0.)
	if not library.has("Armature"):
		var m:=Clay.new()
		var c:=Vector3(1.48,6.12,0)
		var hub:=Vector3(-3.795,6.259,0.)
		# Suspended lifting carriage with nested counterweights.
		m.box(3.05,11.837,0.,2.666,.411,1.231,STEEL)
		m.box(3.05,11.639,0.,2.491,.117,1.266,LEAD)
		m.box(3.05,11.591,0.,2.214,.072,1.307,GILT)
		m.box(3.05,11.366,0.,.352,.443,.827,PORCELAIN)
		m.bar(Vector3(3.05,11.23,0),orb+Y*2.411,.028,LEAD)
		_rim(m,orb+Y*2.277,.32,.099,.175,GILT,0.,TAU,16)
		for sign_ in [-1.,1.]:
			for i in 3:
				m.box(3.05+sign_*(.888+.114*i),11.9,.682,.048,.214,.041,INK)
			m.coin(3.05+sign_*.841,11.43,0.,.569,.569,.75,LEAD,16)
			m.coin(3.05+sign_*.841,11.43,.38,.333,.333,.137,LEMON,16)
			m.coin(3.05+sign_*.841,11.43,.46,.142,.142,.125,INK,12)
			m.bar(orb+X*sign_*.937+Y*1.667,Vector3(3.05+sign_*.937,11.45,0.),.019,GILT)
		for j in 4:
			m.save(c,1.,0.,1.574+.17*j)
			m.box(7.31,0.,0.,.667,.594,1.69,LEAD)
			m.box(7.44,0.,0.,.613,.476,1.766,PORCELAIN)
			m.box(7.853,0.,0.,.499,.241,1.43,STEEL)
			m.box(8.052,0.,0.,.087,.398,1.578,GILT)
			m.restore()
		_rim(m,c,7.355,1.943,1.843,MILK,1.126,2.292)
		_rim(m,c+Z*.923,7.132,.077,.054,GILT,1.126,2.292)
		_rim(m,c,5.516,.267,1.902,LEAD,1.126,2.292)
		for face in [1.,-1.]:
			_rim(m,c+Z*face*.94,6.896,.066,.097,GILT,1.177,2.119)
			_rim(m,c+Z*face*.938,6.771,.026,.092,LEAD,1.177,2.119)
			_rim(m,c+Z*face*.934,5.861,.287,.057,STEEL,1.249,2.106)
			_rim(m,c+Z*face*.995,5.712,.114,.068,INK,1.246,2.019)
			for i in 17:
				m.save(c+Z*face*.972,1.,0.,1.255+.122*i)
				m.box(6.37,0.,0.,1.86,.029,.03,LEAD)
				m.coin(6.525,.094,.023*face,.072,.072,.073,STEEL,6)
				m.coin(6.525,-.094,.023*face,.072,.072,.073,STEEL,6)
				if i%2==0:
					m.box(6.24,.0,.033*face,.398,.186,.071,GILT)
					m.box(6.24,.0,.091*face,.24,.051,.055,INK)
				m.restore()
			for i in [0,1,2,3,4]:
				m.save(c+Z*face*.979,1.,0.,1.517+.158*i)
				m.box(6.34,.0,.05*face,.411,.32,.229,INK)
				m.box(6.338,.0,.179*face,.354,.214,.082,GLASS)
				m.restore()
		for sign_ in [-1.,1.]:
			var foot:=Vector3(-2.8+sign_*2.19,.25,0.)
			m.drum(foot.x,.117,0.,1.472,.225,2.129,INK,1.,8)
			m.drum(foot.x,.287,0.,1.394,.156,1.951,GILT,.911,8)
			for face in [1.,-1.]:
				var v:Vector3=Z*face*.986
				m.beam(foot+v,Vector3(-3.05,5.519,0)+v,.298,.139,STEEL)
				m.beam(foot+v*1.1,Vector3(-3.05,5.519,0)+v*1.1,.147,.178,GILT)
				m.coin(foot.x,.646,v.z,.843,.843,.35,LEAD,16)
				m.coin(foot.x,.646,v.z*1.21,.514,.514,.154,PEWTER,16)
			m.beam(Vector3(-2.8+sign_*2.19,.25,0),Vector3(-3.05,5.519,0),1.127,1.884,PORCELAIN)
			m.bar(orb+X*sign_*.841+Y*1.697,Vector3(orb.x+sign_*.841,12.,0.),.048,INK)
		m.coin(-3.795,6.259,0.,3.968,3.968,2.362,PEWTER,36)
		_rim(m,Vector3(-3.795,6.259,1.194),1.888,.382,.202,GILT)
		m.coin(-3.795,6.259,1.245,2.93,2.93,.221,INK,36)
		m.ball(orb.x,orb.y,0,2.701,2.701,2.701,"ffe5a7",0.,32)
		_rim(m,orb,1.912,.063,.09,INK)
		_rim(m,orb,2.004,.019,.058,GILT)
		_rim(m,orb,2.443,.034,.129,STEEL,.142,1.363)
		_rim(m,orb,2.443,.034,.129,STEEL,PI+.142,1.363)
		m.save(orb,1.,.877,.61)
		_rim(m,Vector3.ZERO,1.729,.108,.11,CARAMEL)
		m.restore()
		for k in 6:
			m.save(orb,1.,0.,TAU*k/6.)
			_crystal(m,Y*2.266,.658,.141,Vector3(.156,0.,.05))
			m.restore()
		_mesh(m,"Armature")
		m=Clay.new()
		for i in 3:_rim(m,Vector3.ZERO,2.142,.181,.145,GILT,i*TAU/3.,1.852,20)
		for i in 36:
			m.save(Vector3.ZERO,1.,0.,TAU*i/36.)
			m.box(0,2.147,.091,.034,.164,.048,INK)
			if i%6==0:_diamond(m,Y*2.133,.149,.566,LEMON)
			m.restore()
		_mesh(m,"Halo")
		m=Clay.new()
		_rim(m,Vector3.ZERO,1.311,.263,.161,GILT)
		_rim(m,Vector3.ZERO,1.184,.28,.202,MILK)
		_rim(m,Vector3.ZERO,.85,.132,.219,PEWTER)
		m.coin(0,0,.041,.794,.794,.28,LEMON,24)
		m.coin(0,0,.166,.581,.581,.159,LEAD,24)
		_diamond(m,Z*.274,.233,.492,HEART)
		for i in 24:
			m.save(Vector3.ZERO,1.,0.,i*PI/12.)
			m.box(0,1.337,0,.148,.172,.145,LEMON)
			if i%3==0:
				m.box(.0,.603,0,.116,.642,.091,MILK)
				m.coin(0,1.069,.102,.085,.085,.045,INK,6)
			m.restore()
		_mesh(m,"Watchwheel")
	_put(root,"Armature")
	root.engage(_put(root,"Halo",orb),.13)
	root.engage(_put(root,"Watchwheel",Vector3(-3.795,6.259,1.481)),-.09)
	return root

