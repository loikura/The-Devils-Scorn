extends Node3D
## Environment only; the caller owns the orthographic camera, actors and interaction logic.
const Clay = preload("res://paper_kiln.gd")
const Town = preload("res://paper_town.gd")
const Vigils = preload("res://night_vigils.gd")
const Weather = preload("res://night_weather.gd")
const Horizon = preload("res://paper_horizon.gdshader")
const PathWash = preload("res://paper_path.gdshader")
const Theatre = preload("res://paper_theatre.gd")
const Roadbed = preload("res://paper_roadbed.gd")
# Keep resources for one road, one fork and their shared furniture. Never cache
# nodes, cameras or viewports, so revisiting cannot resurrect a removed prop.
static var recent := {}
static var furniture := {}

static func remember(host:Node3D,from_index:int) -> Array:
	var meshes := []
	for i in range(from_index,host.get_child_count()):
		var part := host.get_child(i) as MeshInstance3D
		if part:
			meshes.append([part.name,part.mesh,part.material_override,part.extra_cull_margin,part.cast_shadow])
	return meshes

static func mount(host:Node3D,meshes:Array) -> void:
	for entry in meshes:
		var part := MeshInstance3D.new()
		part.name = entry[0]
		part.mesh = entry[1]
		part.material_override = entry[2]
		part.extra_cull_margin = entry[3]
		part.cast_shadow = entry[4]
		host.add_child(part)

# Sky top / horizon / water / star or glint / road / grass
const COLORS := {
	"借火驿道":["14131e","944634","3c2c34","ffb165","866554","393337"],
	"昨日法庭":["191321","733b47","422a39","edbd88","80616b","402e3d"],
	"预葬墓园":["0c1428","436679","192d42","9fe7da","516073","1c3139"],
	"明日总装厂":["f4f4ee","ffffff","cecbc7","fefdfa","b6b4b3","d8d7d4"],
	"天王星·倒悬王庭":["0a0d26","384587","262650","ffdb9e","56537e","202243"],
	"身后戏院":["180d1c","6a1f32","461626","ffbe72","734043","341c30"],
	"第零行":["0a1120","184349","0a2733","72ffc3","245056","102533"],
	"照常镇":["23212c","ad6947","61454b","f7ad62","8f6652","44373a"],
	"枕下海":["161838","624b77","2e3c71","f3d7b5","63567b","292b4c"],
	"镜中":["0b0a10","2e2630","1f1820","bd7c6e","4e4347","211e25"]
}
static func canvas(host:Node3D,plane_size:Vector2,at:Vector3,layer:int,high:String,low:String,accent:String,stars:=false) -> void:
	var plane := MeshInstance3D.new()
	var shape := PlaneMesh.new()
	shape.size = plane_size
	if layer in [0,2]: shape.orientation = PlaneMesh.FACE_Z
	plane.mesh = shape
	plane.position = at
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = Horizon
	mat.set_shader_parameter("layer",layer)
	mat.set_shader_parameter("high",Color(high))
	mat.set_shader_parameter("low",Color(low))
	mat.set_shader_parameter("accent",Color(accent))
	mat.set_shader_parameter("stars",stars)
	plane.material_override = mat
	host.add_child(plane)

static func climate(host: Node3D,pal:Array) -> void:
	var env := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(pal[1])
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(pal[1])
	sky.ambient_light_energy = .9
	env.environment = sky
	host.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-35,-20)
	key.light_color = Color(pal[3])
	key.light_energy = .87
	key.shadow_enabled = false
	host.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-23,142,0)
	fill.light_color = Color("cce0ff")
	fill.light_energy = .48
	host.add_child(fill)

static func build(chapter:String,mode:String="road") -> Node3D:
	var host := Node3D.new()
	host.name = "StoryWorld"
	if not COLORS.has(chapter): chapter = "借火驿道"
	var pal: Array = COLORS[chapter]
	var walking := mode in ["road","fork"]
	var length := 32. if mode=="fork" else 87.
	climate(host,pal)
	Weather.add(host,chapter,mode)
	var dim := chapter in ["第零行","天王星·倒悬王庭","身后戏院","预葬墓园","枕下海"]
	if chapter=="第零行":
		canvas(host,Vector2(240.,160.),Vector3(43.,-.84,0),3,"50aa9e","102738","8affcb")
	else:
		canvas(host,Vector2(240.,160.),Vector3(length*.5 if walking else 0.,-.86 if walking else -.82,0),1,pal[2],pal[0],pal[3])
	if not walking:
		canvas(host,Vector2(96.,72.),Vector3(0.,0.,-10.2),0,pal[0],pal[1],pal[3],dim)
		if chapter=="第零行": canvas(host,Vector2(60.,44.),Vector3(0,0,-9),2,"33bea0","072334","bdffc4")
	var pavement := MeshInstance3D.new()
	var ground := PlaneMesh.new()
	ground.size = Vector2(length+26.,40.) if walking else Vector2(28.,6.41)
	pavement.mesh = ground
	pavement.position = Vector3(length*.5,.0,0.) if walking else Vector3(0,.002,2.07)
	pavement.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var surface := ShaderMaterial.new()
	surface.shader = PathWash
	surface.set_shader_parameter("stone",Color(pal[4]))
	surface.set_shader_parameter("meadow",Color(pal[5]))
	surface.set_shader_parameter("etched",chapter=="明日总装厂")
	surface.set_shader_parameter("planks",not walking)
	surface.set_shader_parameter("district",Weather.PLAN[chapter][1])
	surface.set_shader_parameter("extent",length)
	if walking:
		surface.set_shader_parameter("paths",Roadbed.field(chapter,length))
		surface.set_shader_parameter("digital",chapter=="第零行")
		surface.set_shader_parameter("border",chapter in ["昨日法庭","身后戏院"])
	pavement.material_override = surface
	host.add_child(pavement)
	if recent.has(mode) and recent[mode].chapter==chapter:
		mount(host,recent[mode].meshes)
		return host
	var start := host.get_child_count()
	var m := Clay.new(chapter.hash())
	m.etching = chapter=="明日总装厂"
	m.lookout = walking
	m.twilight = Weather.ink(chapter)
	if walking:
		Roadbed.make(m,host,pal,length,chapter)
		Vigils.verge(m,host,chapter,mode,length)
	else:
		var close := mode!="battle"
		m.save(Vector3(0,0,0),.72 if close else 1.)
		Theatre.stage(m,host,chapter,mode,pal)
		m.restore()
		m.flush(host,"Stage")
	if mode in ["road","fork","encounter","train","battle"]:
		recent[mode] = {"chapter":chapter,"meshes":remember(host,start)}
	return host

static func landmark(id:String,chapter:String) -> Node3D:
	var host := Node3D.new()
	host.name = id
	var key := id+"/"+chapter
	if furniture.has(key):
		mount(host,furniture[key])
		return host
	var m := Clay.new(id.hash())
	m.lookout = true
	m.twilight = Weather.ink(chapter)
	m.etching = chapter=="明日总装厂"
	Roadbed.landmark(m,host,id,chapter)
	m.flush(host,"House")
	furniture[key] = remember(host,0)
	return host
