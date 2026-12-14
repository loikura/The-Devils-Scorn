extends Node3D
## One shared floor for original pixel actors and the chapter's larger cast.
const Cast := preload("res://ink_actor.gd")
const Gallery := preload("res://gallery.gd")
const Folk:=preload("res://future/mourners.gd")
const Players := preload("res://future/pixel_cast.gd")
const Surface := preload("res://battle_figure.gdshader")
const Eclipse := preload("res://battle_corona.gdshader")
const LongShadow := preload("res://battle_shadow.gdshader")
const Pool := preload("res://ink_ground.gdshader")
const RETINUE := ["crane","moonlet","shade","bit","pebble","pillow"]
# Keep the feet on the baseline. The source atlas has unprinted gutters.
const CELLS := [
	Rect2(53,25,415,447),Rect2(538,32,438,411),Rect2(1036,46,474,444),
	Rect2(27,536,389,463),Rect2(518,529,478,471),Rect2(1031,547,495,435)]
const COLORS := {"yard_digger":"ffc061","foreman":"f6f5f3","king":"ffd799","coward":"ff795c","hello":"87edd0",
	"sisyphus":"f39564","listener":"fabfd7","boss":"f09d78","dealer_actor":"7bb998",
	"pawn_actor":"ddb0ff","judge":"df9a6a","smuggler":"f3b897"}
static var card: QuadMesh
static var shade: PlaneMesh
var key := ""
var ink: ShaderMaterial
var penumbra: ShaderMaterial
var facing_index:=-1
var step_index:=-1
var walk_cycle:=0.
var hero:=false
var arrival:Tween
var halo:ShaderMaterial

static func aspect(id: String) -> float:
	var ref := Cast.resolve(id)
	if ref.begins_with("yard_"):return .98
	if Players.TONES.has(ref): return .65
	var cell := RETINUE.find(ref)
	if cell>=0: return CELLS[cell].size.aspect()
	return Gallery.actor(ref).get_size().aspect()

static func place(stage, slot: String, id: String, foot: Vector2, height: float,
		facing: float, bank: float, chief: bool, hovered: bool, hurt: float, strike: float, frame:Dictionary={}) -> Node3D:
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
		if stage.in_nave():
			pawn.ink.set_shader_parameter("chapel",true)
			pawn.ink.set_shader_parameter("hearth",stage.model.hall.medium.tiles.get_shader_parameter("hearth"))
		stage.model.add_child(pawn)
		pawn.set_process(pawn.hero or id.begins_with("yard_"))
		stage.cast[slot]=pawn
		if chief and stage.is_inside_tree() and DisplayServer.get_name()!="headless":
			pawn.reveal()
	stage.puppet(slot,id,foot,maxf(.1,height),0.)
	if chief and pawn.arrival and pawn.arrival.is_running() and (hurt>0. or strike>0.):
		pawn.arrival.kill()
		pawn.backlight(1.)
	if pawn.hero:
		var cels:Dictionary=frame.get("cel",{})
		var step:=3 if hurt>.29 else int(cels.get(slot,1 if strike>.30 else 0))
		if frame.has("steps") and float(frame.steps.get(slot,0.))<0.:
			bank+=facing*.038
		var direction:=2 if facing>0. else 3
		var gesture:=int(frame.get("gesture",{}).get(slot,0))
		if hurt>.29 and frame.has("gesture"):gesture=3
		if gesture>0:
			pawn.facing_index=direction
			pawn.step_index=gesture+3
			pawn.set_meta("cel",step)
			pawn.swap_page(Players.combat(pawn.key,direction,gesture))
		else:pawn.pose(direction,step)
	if id.begins_with("yard_"):
		var cel:=Folk.idle(id.trim_prefix("yard_"),Time.get_ticks_msec()*.001)
		pawn.ink.set_shader_parameter("drawing",cel)
		if pawn.penumbra:pawn.penumbra.set_shader_parameter("drawing",cel)
	var m:ShaderMaterial=pawn.ink
	m.set_shader_parameter("bank",bank)
	if pawn.penumbra: pawn.penumbra.set_shader_parameter("bank",bank)
	m.set_shader_parameter("hovered",hovered)
	m.set_shader_parameter("hurt",hurt)
	m.set_shader_parameter("strike",strike)
	return pawn

## The light crosses the silhouette once per live pawn. Reopening the
## command shelf reuses the same pawn and never replays its entrance.
func reveal()->void:
	backlight(0.)
	arrival=create_tween()
	arrival.tween_method(backlight,0.,1.,.52)

func backlight(value:float)->void:
	ink.set_shader_parameter("arrival",value)
	halo.set_shader_parameter("arrival",value)

static func field_actor(id:String,mono:bool):
	var pawn:=new()
	pawn.name="Walker_"+id
	pawn.set_meta("key",id)
	pawn.prepare(Cast.resolve(id),-1.,mono,false,false,false)
	pawn.set_process(pawn.hero)
	return pawn

func pose(direction:int,step:int)->void:
	if direction==facing_index and step_index==step:return
	facing_index=direction
	step_index=step
	var page:=Players.frame(key,direction,step)
	ink.set_shader_parameter("drawing",page)
	if penumbra:penumbra.set_shader_parameter("drawing",page)
	set_meta("cel",step)

func swap_page(page:Texture2D)->void:
	if ink.get_shader_parameter("drawing")==page:return
	ink.set_shader_parameter("drawing",page)
	if penumbra:penumbra.set_shader_parameter("drawing",page)

func _process(delta:float)->void:
	if not visible:return
	if has_meta("full_length"):
		if step_index>0:return
		walk_cycle+=delta
		if hero and facing_index>=2:
			swap_page(Players.idle(key,facing_index,walk_cycle+float(posmod(key.hash(),15))*.047))
		elif key.begins_with("yard_"):
			swap_page(Folk.idle(key.trim_prefix("yard_"),Time.get_ticks_msec()*.001))
		return
	if not hero:return
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var toward:=global_basis.z.normalized()
	var x:=toward.dot(camera.global_basis.x)
	var z:=toward.dot(camera.global_basis.z)
	var direction:=2 if x>.45 else (3 if x<-.45 else (1 if z<0. else 0))
	if get_meta("walking",false):walk_cycle=fmod(walk_cycle+delta*8.92,4.)
	else:walk_cycle=0.
	pose(direction,int(walk_cycle))

func prepare(ref:String, facing:float, mono:bool, mirrored:bool, second:bool,chief:bool) -> void:
	key=ref
	if not card:
		card=QuadMesh.new()
		card.size=Vector2(2.,2.)
		shade=PlaneMesh.new()
		shade.size=Vector2(1.42,.78)
	var cell:=RETINUE.find(ref)
	var companion:=cell>=0
	hero=Players.TONES.has(ref)
	var mourner:=ref.begins_with("yard_")
	var page:Texture2D=Folk.idle(ref.trim_prefix("yard_"),0.) if mourner else (Players.frame(ref,2,0) if hero else (Gallery.texture("entourage") if companion else Gallery.actor(ref)))
	var crop:Rect2=CELLS[cell] if companion else Rect2(Vector2.ZERO,page.get_size())
	var texel:=Vector2.ONE/page.get_size()
	var rect:=Rect2(crop.position*texel,crop.size*texel)
	ink=ShaderMaterial.new()
	ink.shader=Surface
	ink.set_shader_parameter("drawing",page)
	ink.set_shader_parameter("rect",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	ink.set_shader_parameter("aspect",crop.size.aspect())
	ink.set_shader_parameter("texel",texel)
	# Cemetery sprites are drawn already looking left. Keep the eye, hand
	# and projected shadow on the same side of the light.
	var reverse:=facing>0. if mourner else (facing<0. and not companion and not hero)
	ink.set_shader_parameter("flip",reverse)
	ink.set_shader_parameter("gravedigger",ref=="yard_digger")
	ink.set_shader_parameter("native_pixels",hero or mourner)
	var metric:=Players.height(ref) if hero else (Folk.height(ref.trim_prefix("yard_")) if mourner else 1.)
	ink.set_shader_parameter("metric",metric)
	ink.set_shader_parameter("rows",128. if chief or ref=="watchman" else (56. if companion else 96.))
	ink.set_shader_parameter("mono",mono)
	ink.set_shader_parameter("chief",chief)
	ink.set_shader_parameter("lampbearer",second and companion)
	ink.set_shader_parameter("echo",mirrored)
	ink.set_shader_parameter("hovering",ref in ["bit","shade","moonlet","pillow","hello"])
	ink.set_shader_parameter("clock_offset",float(posmod(ref.hash(),531))*.019+(2. if second else 0.))
	var rim:=Color(COLORS.get(ref,"efb476" if second else ("beb7d3" if facing<0. else "ffdcac")))
	ink.set_shader_parameter("rim",rim)
	if not companion and ref!="hello":
		var trace:=MeshInstance3D.new()
		trace.name="LongShadow"
		trace.mesh=card
		trace.custom_aabb=AABB(Vector3(-1.6,-.05,-1.45),Vector3(3.5,.1,1.5))
		trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		penumbra=ShaderMaterial.new()
		penumbra.shader=LongShadow
		penumbra.render_priority=-5
		penumbra.set_shader_parameter("drawing",page)
		penumbra.set_shader_parameter("aspect",crop.size.aspect())
		penumbra.set_shader_parameter("rect",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
		penumbra.set_shader_parameter("flip",reverse)
		penumbra.set_shader_parameter("metric",metric)
		penumbra.set_shader_parameter("mono",mono)
		trace.material_override=penumbra
		add_child(trace)
	if chief:
		var corona:=MeshInstance3D.new()
		corona.mesh=card
		corona.name="Eclipse"
		corona.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		corona.custom_aabb=AABB(Vector3(-1.7,-.19,-1.),Vector3(3.4,2.9,2.))
		var mat:=ShaderMaterial.new()
		halo=mat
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
	pool.scale.x=.6 if hero else clampf(crop.size.aspect()*1.17,.52,1.04)
	pool.scale.z=.48
	var shadow:=ShaderMaterial.new()
	shadow.shader=Pool
	shadow.render_priority=-2
	shadow.set_shader_parameter("mono",mono)
	pool.material_override=shadow
	add_child(pool)
