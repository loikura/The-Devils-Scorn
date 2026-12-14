extends Node3D
## Combat has its own ensemble. Slots share the live stage, camera and floor with
## the road actors; the full-length ink portraits never replace the walk cycles.
const Cast := preload("res://ink_actor.gd")
const Gallery := preload("res://gallery.gd")
const Surface := preload("res://battle_figure.gdshader")
const Eclipse := preload("res://battle_corona.gdshader")
const Pool := preload("res://ink_ground.gdshader")
const RETINUE := ["crane","moonlet","shade","bit","pebble","pillow"]
# Keep the feet on the baseline. The source atlas has unprinted gutters.
const CELLS := [
	Rect2(53,25,415,447),Rect2(538,32,438,411),Rect2(1036,46,474,444),
	Rect2(27,536,389,463),Rect2(518,529,478,471),Rect2(1031,547,495,435)]
const COLORS := {"foreman":"f6f5f3","king":"ffd799","coward":"ff795c","hello":"87edd0",
	"sisyphus":"f39564","listener":"fabfd7","boss":"f09d78","dealer_actor":"7bb998",
	"pawn_actor":"ddb0ff","judge":"df9a6a","smuggler":"f3b897"}
static var card: QuadMesh
static var shade: PlaneMesh
var key := ""
var ink: ShaderMaterial

static func aspect(id: String) -> float:
	var ref := Cast.resolve(id)
	var cell := RETINUE.find(ref)
	if cell>=0: return CELLS[cell].size.aspect()
	return Gallery.actor(ref).get_size().aspect()

static func place(stage, slot: String, id: String, foot: Vector2, height: float,
		facing: float, bank: float, chief: bool, hovered: bool, hurt: float, strike: float) -> Node3D:
	var pawn:Node3D=stage.cast.get(slot)
	if pawn and (pawn.get_meta("key")!=id or not pawn.has_meta("full_length") or pawn.has_node("Eclipse")!=chief):
		pawn.visible=false
		pawn.queue_free()
		pawn=null
	if not pawn:
		pawn=new()
		pawn.name="Duellist_"+slot
		pawn.set_meta("key",id)
		pawn.set_meta("full_length",true)
		pawn.prepare(Cast.resolve(id),facing,stage.mono,slot.begins_with("mirror_"),slot=="archer",chief)
		stage.model.add_child(pawn)
		stage.cast[slot]=pawn
	stage.puppet(slot,id,foot,maxf(.1,height),0.)
	var m:ShaderMaterial=pawn.ink
	m.set_shader_parameter("bank",bank)
	m.set_shader_parameter("hovered",hovered)
	m.set_shader_parameter("hurt",hurt)
	m.set_shader_parameter("strike",strike)
	return pawn

func prepare(ref:String, facing:float, mono:bool, mirrored:bool, second:bool,chief:bool) -> void:
	key=ref
	if not card:
		card=QuadMesh.new()
		card.size=Vector2(2.,2.)
		shade=PlaneMesh.new()
		shade.size=Vector2(1.42,.78)
	var cell:=RETINUE.find(ref)
	var companion:=cell>=0
	var page:=Gallery.texture("entourage") if companion else Gallery.actor(ref)
	var crop:Rect2=CELLS[cell] if companion else Rect2(Vector2.ZERO,page.get_size())
	var texel:=Vector2.ONE/page.get_size()
	var rect:=Rect2(crop.position*texel,crop.size*texel)
	ink=ShaderMaterial.new()
	ink.shader=Surface
	ink.set_shader_parameter("drawing",page)
	ink.set_shader_parameter("rect",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	ink.set_shader_parameter("aspect",crop.size.aspect())
	ink.set_shader_parameter("texel",texel)
	ink.set_shader_parameter("flip",facing<0. and not companion)
	ink.set_shader_parameter("mono",mono)
	ink.set_shader_parameter("chief",chief)
	ink.set_shader_parameter("lampbearer",second and companion)
	ink.set_shader_parameter("echo",mirrored)
	ink.set_shader_parameter("hovering",ref in ["bit","shade","moonlet","pillow","hello"])
	ink.set_shader_parameter("clock_offset",float(posmod(ref.hash(),531))*.019+(2. if second else 0.))
	var rim:=Color(COLORS.get(ref,"efb476" if second else ("beb7d3" if facing<0. else "ffdcac")))
	ink.set_shader_parameter("rim",rim)
	if chief:
		var corona:=MeshInstance3D.new()
		corona.mesh=card
		corona.name="Eclipse"
		corona.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corona.custom_aabb=AABB(Vector3(-1.7,-.19,-1.),Vector3(3.4,2.9,2.))
		var mat:=ShaderMaterial.new()
		mat.shader=Eclipse
		mat.render_priority=-3
		mat.set_shader_parameter("mono",mono)
		mat.set_shader_parameter("rim",rim)
		corona.material_override=mat
		add_child(corona)
	var surface:=MeshInstance3D.new()
	surface.mesh=card
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.custom_aabb=AABB(Vector3(-1.7,-.19,-1.),Vector3(3.4,2.9,2.))
	surface.material_override=ink
	add_child(surface)
	var pool:=MeshInstance3D.new()
	pool.mesh=shade
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position.y=.016
	pool.scale.x=clampf(crop.size.aspect()*1.53,.56,1.15)
	var shadow:=ShaderMaterial.new()
	shadow.shader=Pool
	shadow.render_priority=-2
	shadow.set_shader_parameter("mono",mono)
	pool.material_override=shadow
	add_child(pool)
