extends Node3D
## Recompose the exploration meshes for the low, fixed combat camera.
## The floor under the actors stays at y=0. Keep the closest stones and
## branches at the frame edges so even a full party has room for recoil.
const Cemetery=preload("res://future/necropolis.gd")
const Flat=preload("res://future/apartment.gd")
const Mason=preload("res://paper_kiln.gd")
const Weather=preload("res://night_weather.gd")
const World=preload("res://paper_world.gd")
const OUTSIDE=preload("res://future/necropolis_light.gdshader")
const INSIDE=preload("res://future/ember_room.gdshader")
static var parts:={}
var wash:=ShaderMaterial.new()

func _init(inside:bool,kind:String)->void:
	name="WeddingFlat" if inside else "BurialCourt"
	var table:=kind=="encounter"
	var s:=.637 if table else 1.
	World.climate(self,["1b1425","211727","34243e","ffb674"] if inside else World.COLORS["预葬墓园"])
	Weather.add(self,"昨日法庭" if inside else "预葬墓园",kind)
	var key:=str(name)+"/"+kind
	if parts.has(key):
		World.mount(self,parts[key])
	else:
		var first:=get_child_count()
		var m:=Mason.new(131 if inside else 838)
		m.lookout=true
		m.save(Vector3.ZERO,s)
		if inside:flat(m)
		else:court(m)
		m.restore()
		m.flush(self,"Landmark")
		parts[key]=World.remember(self,first)
	wash.shader=INSIDE if inside else OUTSIDE
	if inside:wash.set_shader_parameter("table_scale",s)
	wash.set_shader_parameter("floor_surface",true)
	wash.set_shader_parameter("eye",29.4)
	wash.set_shader_parameter("pawn",Vector3(-2.85,0,2.)*s)
	wash.set_shader_parameter("aspect",2.37)
	wash.set_shader_parameter("reveal",false)
	get_node("Landmark").material_override=wash
	if not table:
		var veil:=MeshInstance3D.new()
		var canvas:=QuadMesh.new()
		canvas.size=Vector2(2.,2.)
		veil.mesh=canvas
		veil.name="FocusPlane"
		veil.custom_aabb=AABB(Vector3(-64,-64,-64),Vector3.ONE*128.)
		veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lens:=ShaderMaterial.new()
		lens.shader=preload("res://future/court_lens.gdshader")
		lens.render_priority=-110
		lens.set_shader_parameter("inside",inside)
		veil.material_override=lens
		add_child(veil)
		if not inside:
			var lights:=MeshInstance3D.new()
			lights.name="ChancelGlow"
			lights.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lights.mesh=preload("res://future/moonlight.gd").haloes([
				Vector4(-.53,2.13,-3.75,1.68),Vector4(-.53,.67,-3.71,1.62),
				Vector4(-4.91,1.62,-1.18,1.45),Vector4(5.71,1.62,-1.18,1.45),
				Vector4(-4.29,1.84,-1.45,1.68),Vector4(-3.54,.64,-1.37,.96),
				Vector4(-5.04,.64,-1.37,.96)])
			var amber:=ShaderMaterial.new()
			amber.shader=preload("res://future/votive_glow.gdshader")
			amber.render_priority=-34
			lights.material_override=amber
			lights.extra_cull_margin=2.
			add_child(lights)

func _process(_dt:float)->void:
	wash.set_shader_parameter("sun_time",Time.get_ticks_msec()*.001)

static func court(m:Mason)->void:
	m.box(0,-.12,-3.,32.,.24,26.,"38404a")
	# The rose window sits between the two combat lines just under the counter.
	m.save(Vector3(-.53,0,.83),.304)
	Cemetery.chapel(m,[])
	m.restore()
	for i in 4:
		m.box(-.53,.025+i*.048,-3.05-i*.256,2.3-i*.204,.057,.26,"787086")
	m.shade(-.53,-3.43,3.11,1.91,.38,0.,true)
	for s:float in [-1.,1.]:
		# Layers of yews, spikes and tilting family markers beyond the terrace.
		for j in 9:
			Cemetery.yew(m,s*(1.45+j*.83),m.r(-9.3,-6.2),m.r(.61,1.3))
		m.box(5.03*s,.427,-5.,6.25,.84,.34,"5a5874")
		m.box(5.03*s,.883,-5.,6.25,.092,.381,"868097")
		m.box(5.03*s,1.175,-5.,6.25,.051,.05,Cemetery.INK)
		for j in 22:
			var x:=s*(1.99+j*.294)
			m.box(x,1.14,-5.,.049,.6,.05,Cemetery.INK)
			m.drum(x,1.47,-5.,.126,.154,.125,Cemetery.INK,.021,4)
		Cemetery.yew(m,s*5.96,-2.09,1.08 if s<0 else .95)
		for j in 7:
			m.save(Vector3(s*(1.91+j*.796),0,m.r(-3.91,-2.67)),m.r(.52,.76))
			Cemetery.grave(m,[],0.,0.)
			m.shade(0.,0.,1.63,1.15,.52,.02)
			m.restore()
		m.save(Vector3(s*5.31,0,-1.18),.76)
		Cemetery.lamp(m,[],0.,0.)
		m.restore()
		m.save(Vector3(s*6.46,0,4.34),.81)
		Cemetery.grave(m,[],0.,0.)
		m.restore()
		for j in 58:
			var x:=s*m.r(.94,7.22)
			var z:=m.r(-2.25,-.87)
			for i in 4:
				m.box(x+m.r(-.115,.115),.094,z,.046,m.r(.124,.286),.048,m.pick(["354f48","475654","635253"]),m.r(-.63,.63))
			if j%8==0:
				m.ball(x,.256,z,.176,.113,.146,"a32236",0.,5)
				m.box(x+.048,.313,z,.058,.113,.076,"de554d",-.631)
	# The glowing solar mark on the monument is visible over the left flank.
	m.save(Vector3(-4.29,0,-1.661)-Vector3(15,0,-11.56)*.61,.61)
	Cemetery.memorial(m,[])
	m.restore()
	m.shade(-4.29,-1.48,3.21,2.03,.46)
	for j in 126:
		var x:=m.r(-6.81,6.81)
		var z:=m.r(-1.7,6.1)
		m.box(x,.011,z,m.r(.038,.1),.019,.051,m.pick(["884346","6c3149","a36442","753343","9d5941"]),0.,m.r(-PI,PI))

static func flat(m:Mason)->void:
	# The cutaway wall becomes the edge of a raised bedroom. Continue its
	# stair and wedding carpet down to the dancers' floor.
	m.save(Vector3(0.,0.,-4.122))
	m.pose.basis=m.pose.basis.scaled(Vector3(1.05,.538,.504))
	Flat.build(m,[])
	m.restore()
	m.box(0.,-.2,2.,26.,.34,18.,Flat.WOOD)
	for i in 21:
		var z:=-.81+i*.417
		for j in range(-4,5):
			m.box(j*2.71+(i%2)*1.35,-.062,z,2.695,.124,.409,m.pick(["654549","754846","724b4c","594049"]))
	m.box(0,.005,3.,1.63,.01,8.,Flat.WINE)
	for s:float in [-1.,1.]:
		m.box(s*.728,.012,3.,.053,.01,8.,Flat.TRIM)
		for j in 4:
			var x:=s*(5.81+j*.167)
			var h:=m.r(.25,.91)
			m.drum(x,h*.5,.64,.12,h,.12,Flat.WAX,1.,7)
			m.drum(x,h+.123,.64,.115,.256,.115,"ffbb4a",.048,5,-.12)
		m.shade(s*5.92,.64,3.6,3.6,.5,0.,true)
	for j in 55:
		m.box(m.r(-6.53,6.53),.021,m.r(-.76,5.87),.053,.015,.118,m.pick(["d76c5c",Flat.RED,Flat.WINE]),0.,m.r(-PI,PI))
