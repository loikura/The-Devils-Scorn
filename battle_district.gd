extends RefCounted
## Place the original district meshes past the edge of the foreground floor.
## Use an independent mason seed so previews cannot consume the journey RNG.
const Districts=preload("res://future/districts.gd")
const SetPiece=preload("res://paper_world.gd")
const Mason=preload("res://paper_kiln.gd")
const Weather=preload("res://night_weather.gd")
# Atmosphere key, reflected light, framing ratio.
const FRAMES:={
	"墓园前庭":["预葬墓园","9cb2d4",1.],
	"闹鬼公寓":["预葬墓园","d69e84",1.],
	"借火驿道":["借火驿道","c89b8b",.575],
	"无针钟楼":["预葬墓园","9cb2d4",.398],
	"昨日法庭":["昨日法庭","c998a2",.58],
	"不散场马戏团":["身后戏院","d690a2",.593],
	"失页书库":["昨日法庭","ad92bc",.573],
	"赊命酒馆":["借火驿道","df9a71",.616],
	"断旗军营":["照常镇","bb8884",.599],
	"黑蜡陈列馆":["镜中","8b87a7",.568],
	"沉井铸币厂":["第零行","80b8b7",.502]
}
const GARB:={
	"无针钟楼":"watchman","昨日法庭":"judge","不散场马戏团":"swindler",
	"失页书库":"listener","赊命酒馆":"dealer_actor","断旗军营":"guard",
	"黑蜡陈列馆":"coward","沉井铸币厂":"pawn_actor","预葬墓园":"boss"
}
static var last:=""
static var meshes:=[]

static func build(id:String,kind:String)->Node3D:
	if id in ["墓园前庭","闹鬼公寓"]:
		return preload("res://battle_grave.gd").new(id=="闹鬼公寓",kind)
	var info:Array=FRAMES[id]
	var host:=Node3D.new()
	host.name="DistrictTheatre"
	var pal:Array=SetPiece.COLORS[info[0]]
	SetPiece.climate(host,pal)
	Weather.add(host,info[0],kind)
	SetPiece.canvas(host,Vector2(92.,64.),Vector3(0.,0.,-16.),0,pal[0],pal[1],pal[3],true)
	var floor_node:=MeshInstance3D.new()
	var shape:=PlaneMesh.new()
	shape.size=Vector2(36.,24.)
	floor_node.mesh=shape
	var mat:=ShaderMaterial.new()
	mat.shader=SetPiece.PathWash
	mat.set_shader_parameter("stone",Color(pal[4]).darkened(.32))
	mat.set_shader_parameter("meadow",Color(pal[5]))
	mat.set_shader_parameter("planks",true)
	mat.set_shader_parameter("district",Weather.PLAN[info[0]][1])
	mat.set_shader_parameter("extent",32.)
	floor_node.material_override=mat
	floor_node.position.z=-4.
	floor_node.position.y=-.094
	host.add_child(floor_node)
	var cache_key:=id+"/"+kind
	if last==cache_key:
		SetPiece.mount(host,meshes)
		return host
	var first:=host.get_child_count()
	var m:=Mason.new(id.hash())
	var s:=1. if kind=="battle" else .71
	m.twilight=Color(info[1])
	# Compress only the background's depth. The camera looks across the floor
	# here instead of down from the exploration camera's high vantage.
	m.save(Vector3(0.,-.092,-4.28*s),float(info[2])*s)
	m.pose.basis=m.pose.basis.scaled(Vector3(1.,.917,.415))
	Districts.build(id,m,[])
	m.restore()
	m.flush(host,"Landmark")
	if id=="借火驿道":
		SetPiece.Town.smoke(m,3.812*s,2.798*s,-6.182*s,.58)
		m.flush(host,"Smoke",4)
	m.box(0.,.042,-1.284*s,18.*s,.086,.175,"282032")
	m.box(0.,.089,-1.284*s,18.*s,.012,.041,"b68b5b")
	for sign_ in [-1,1]:
		SetPiece.Town.lamp(m,sign_*5.92*s,0.,-1.33*s,1.76*s)
	m.flush(host,"Footlights")
	last=cache_key
	meshes=SetPiece.remember(host,first)
	return host
