extends RefCounted
## Draw into the scene only. Text, nameplates and commands stay at native resolution.
const Actors=preload("res://future/footlight.gdshader")
const Lens=preload("res://future/lantern_lens.gdshader")
var mat:=ShaderMaterial.new()
var films:Dictionary={}
var shadows:Dictionary={}

func mount(w)->void:
	var display:=TextureRect.new()
	display.name="Glass"
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.show_behind_parent=true
	mat.shader=Lens
	display.material=mat
	display.texture=w.port.get_texture()
	w.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat.set_shader_parameter("inside",w.yard.inside)
	for j in w.cast.size():dress(w.cast[j],w.yard.inside,j==0)
	for id in w.props:
		if id in w.yard.people or id in ["cart","pawn","dealer"]:dress(w.props[id],w.yard.inside)

func dress(actor:Sprite3D,inside:bool,lead:=false)->void:
	var ink:=ShaderMaterial.new()
	ink.shader=Actors
	ink.set_shader_parameter("inside",inside)
	ink.set_shader_parameter("lead",lead)
	ink.set_shader_parameter("drawing",actor.texture)
	actor.material_override=ink
	if not inside:actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	films[actor]=actor.texture
	var paper:=MeshInstance3D.new()
	paper.mesh=QuadMesh.new()
	paper.custom_aabb=AABB(Vector3(-3.6,-.2,-3.6),Vector3(7.2,1.,7.2))
	paper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://future/paper_shade.gdshader")
	shade.set_shader_parameter("length_m",actor.pixel_size*actor.texture.get_height())
	shade.set_shader_parameter("indoors",inside)
	shade.set_shader_parameter("silhouette",actor.texture)
	paper.material_override=shade
	paper.name="Umbra"
	actor.add_child(paper)
	shadows[actor]=shade

func frame(w)->void:
	var p:Vector2=w.cam.unproject_position(Vector3(w.at.x,.91,w.at.y))
	mat.set_shader_parameter("hero",p/Vector2(w.port.size))
	mat.set_shader_parameter("overview",w.overview)
	mat.set_shader_parameter("landmark",w.chapel_frame)
	
	for actor:Sprite3D in films:
		shadows[actor].set_shader_parameter("flip",actor.flip_h)
		if films[actor]!=actor.texture:
			shadows[actor].set_shader_parameter("silhouette",actor.texture)
			films[actor]=actor.texture
			actor.material_override.set_shader_parameter("drawing",actor.texture)
