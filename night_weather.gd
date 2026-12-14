extends RefCounted
## Each entry pairs a dye for physical scenery with a separate moving atmosphere.
## The overlays are confined to the world viewport, never covering controls.
const AIR := preload("res://night_air.gdshader")
const PLAN := {
	"借火驿道":["b6988a",1,"ff9945"],
	"昨日法庭":["b8a2aa",2,"fce1ac"],
	"预葬墓园":["7fabc3",3,"9fe2ec"],
	"明日总装厂":["ffffff",4,"302f34"],
	"天王星·倒悬王庭":["979fce",5,"bedcff"],
	"身后戏院":["c99095",6,"ff9f61"],
	"第零行":["76bfbe",7,"62ecca"],
	"照常镇":["bda38c",8,"fcb377"],
	"枕下海":["afa8db",9,"f9d6f6"],
	"镜中":["686673",10,"e8d8cd"]
}

static func ink(chapter: String) -> Color:
	return Color(PLAN.get(chapter,PLAN["借火驿道"])[0])

static func add(host: Node3D,chapter: String,mode: String) -> void:
	var recipe: Array = PLAN[chapter]
	var layer := MeshInstance3D.new()
	layer.name = "Air"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.,2.)
	layer.mesh = quad
	layer.custom_aabb = AABB(Vector3(-160,-100,-140),Vector3(320,200,280))
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = AIR
	mat.render_priority = 70
	mat.set_shader_parameter("weather",recipe[1])
	mat.set_shader_parameter("ink",Color(recipe[2]))
	mat.set_shader_parameter("roaming",mode in ["fork","road"])
	layer.material_override = mat
	host.add_child(layer)
	if chapter=="预葬墓园" and mode=="road":
		var guest := preload("res://night_mourner.gd").new()
		guest.name = "LittleMourner"
		host.add_child(guest)
