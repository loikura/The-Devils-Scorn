extends Node3D
## Illustrated cels are projected from a physical foot anchor in the 3D world.
## View changes select a different drawing instead of spinning a flat cutout edge-on.
const Gallery = preload("res://gallery.gd")
const InkSkin = preload("res://ink_puppet.gdshader")
const Shadow = preload("res://ink_ground.gdshader")
const ROOT := "res://assets/soft/"
const ALIAS := {"toll":"guard","bell_warden":"boss","dealer":"dealer_actor","pawn":"pawn_actor","defendant":"patient","cart":"smuggler","gate":"guard","gatekeeper":"boss"}
const ROWS := ["foreman","king","coward","hello","sisyphus","listener","imp","boss","dealer_actor","pawn_actor","guard","archer"]
const LITTLE := ["crane","moonlet","shade","bit","pebble","pillow"]
const TURN := ["thief","scavenger","sheriff","pacifist","patient","judge","plague","swindler","smuggler","imp"]
const BOOTS := {
	"swindler":[498,498,498,498,495,498],
	"thief":[498,495,498,495,495,490],"smuggler":[498,491,494,491,495,496],
	"pacifist":[492,489,486,486,495,483],"plague":[498,495,495,498,498,489],
	"scavenger":[501,498,501,498,501,501],"judge":[492,486,486,492,498,483],
	"patient":[498,492,492,498,498,498],"sheriff":[501,498,498,495,501,495]
}
static var atlases := {}
static var pages := {}
static var shade: PlaneMesh
static var cutout: QuadMesh
var key := ""
var page := ""
var ink: ShaderMaterial
var sheet: MeshInstance3D
var ground: MeshInstance3D
var time := 0.
var gait := 0.
var lunge := 0.
var shock := 0.
var view_index := -1
var face_left := false
var small := false
var traveller := false

static func resolve(id: String) -> String:
	var name_ := id.trim_prefix("mirror_")
	return Gallery.FINAL.get(name_,ALIAS.get(name_,name_))

static func atlas(key_: String) -> String:
	var row := ROWS.find(key_)
	if row >= 0: return "cast_"+str(ROWS[row-row%2])
	if key_ in LITTLE: return "companions"
	if key_=="swindler": return "walk_trick"
	if FileAccess.file_exists(ROOT+"walk_"+key_+".png"): return "walk_"+key_
	return "cast_imp"

static func load_sheet(key_: String) -> Texture2D:
	return read_page(atlas(key_))

static func read_page(path: String) -> Texture2D:
	if not atlases.has(path):
		var img := Image.new()
		var result := img.load_png_from_buffer(FileAccess.get_file_as_bytes(ROOT+path+".png"))
		if result!=OK:
			push_error("Missing actor cels: "+path)
			return null
		img.generate_mipmaps()
		atlases[path] = ImageTexture.create_from_image(img)
	return atlases[path]

static func region(id: String, pose := 0) -> Rect2:
	var row := ROWS.find(id)
	var cell := LITTLE.find(id)
	var limit := 504.
	if cell<0:
		cell = pose if row<0 else (row%2)*3+pose
		if BOOTS.has(id): limit = BOOTS[id][pose]+1.
	var x := float((cell%3)*512)
	var y := 512. if cell>=3 else 0.
	var left := 2.
	var right := 510.
	var top := 3.
	if row>=0:
		var seam := float({"king":924,"hello":939,"pawn_actor":942,"archer":964,"boss":946,"imp":973,"listener":951}.get(id,1024))
		if pose==1: right=minf(510.,seam-514.)
		if pose==2: left=seam-1022.
		if id=="foreman": limit=512.
		if id=="king": top=1.
	return Rect2(x+left,y+top,right-left,limit-top)

static func portrait(id: String) -> Texture2D:
	var who := resolve(id)
	if not pages.has(who):
		var view := AtlasTexture.new()
		view.atlas = load_sheet(who)
		view.region = region(who)
		view.filter_clip = true
		pages[who] = view
	return pages[who]

static func build(id: String, mono: bool = false) -> Node3D:
	var self_ := new()
	self_.name = "Paper_"+resolve(id)
	self_.set_meta("key",id)
	self_.prepare(resolve(id),mono)
	return self_

func prepare(id: String, mono: bool) -> void:
	key = id
	page = atlas(id)
	small = key in LITTLE
	traveller = page.begins_with("walk_")
	time = float(posmod(key.hash(),4600))*.001
	if not cutout:
		cutout = QuadMesh.new()
		cutout.size = Vector2.ONE*2.
		shade = PlaneMesh.new()
		shade.size = Vector2(1.55,1.11)
	sheet = MeshInstance3D.new()
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.mesh = cutout
	sheet.name = "Ink"
	sheet.custom_aabb = AABB(Vector3(-1.6,-.1,-1.6),Vector3(3.2,2.6,3.2))
	ink = ShaderMaterial.new()
	ink.shader = InkSkin
	ink.set_shader_parameter("drawings",load_sheet(key))
	ink.set_shader_parameter("mono",mono)
	sheet.material_override = ink
	add_child(sheet)
	ground = MeshInstance3D.new()
	ground.name = "Pool"
	ground.mesh = shade
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position.y = .016
	var shadow_ink := ShaderMaterial.new()
	shadow_ink.shader = Shadow
	shadow_ink.render_priority = -2
	shadow_ink.set_shader_parameter("mono",mono)
	ground.material_override = shadow_ink
	add_child(ground)
	select_cel(0)

func select_cel(index: int) -> void:
	if view_index==index: return
	view_index = index
	var cell := region(key,index) if index<6 else Rect2((index-6)*512.+2.,(TURN.find(key)%2)*512.+2.,508.,502.)
	if (index>=6) != bool(get_meta("turning",false)):
		var side_page := "turn_"+str(TURN[TURN.find(key)-TURN.find(key)%2]) if index>=6 else page
		ink.set_shader_parameter("drawings",read_page(side_page))
		set_meta("turning",index>=6)
	ink.set_shader_parameter("cell",Vector4(cell.position.x/1536.,cell.position.y/1024.,cell.size.x/1536.,cell.size.y/1024.))
	set_meta("cel",index)

func _ready() -> void:
	_process(0.)

func _process(delta: float) -> void:
	if not visible: return
	var lens := get_viewport().get_camera_3d()
	if lens==null: return
	var toward := global_basis.z.normalized()
	var side := toward.dot(lens.global_basis.x)
	var back := toward.dot(lens.global_basis.z)<-.46
	var walking: bool = get_meta("walking",false)
	if get_meta("acting",false):
		lunge = .4
		set_meta("acting",false)
	if get_meta("hurt",false):
		shock = .4
		set_meta("hurt",false)
	time += delta
	lunge = maxf(lunge-delta,0.)
	shock = maxf(shock-delta,0.)
	var rising := sin(time*2.4)
	var lift := .003*(1.+rising)
	var angle := .009*rising+float(get_meta("tilt",0.))
	var turn := side < -.06
	var pose := 0
	if small:
		lift += .048+.032*sin(time*2.65)
		angle += .075*sin(time*2.65)
	elif lunge>.058:
		pose = 5 if traveller else 2
	elif walking and traveller:
		gait = fmod(gait+delta*2.23,1.)
		var step := int(gait*4.)
		lift += .043*absf(sin(gait*TAU))
		angle += .031*sin(gait*TAU)
		if back and absf(side)<.70:
			pose = 8 if step%2==1 else 4
			turn = step==2
		elif absf(side)<.43:
			pose = [6,0,7,0][step]
			turn = false
		else:
			pose = [1,2,3,2][step]
	elif back:
		pose = 8 if key in TURN else 1
	if turn!=face_left:
		face_left=turn
		ink.set_shader_parameter("mirror",turn)
	if shock>0.:
		lift += .057*sin(shock*PI*2.5)
		angle += signf(side)*.09*shock*2.5
	select_cel(pose)
	ink.set_shader_parameter("hit",maxf(0.,(shock-.24)*5.75))
	ink.set_shader_parameter("bounce",lift)
	ink.set_shader_parameter("bank",angle)
