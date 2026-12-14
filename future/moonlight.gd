extends RefCounted
## One shadow caster and one batched veil of warm air around the lamp housings.
## The layout and its shadow source share the same mesh including hand-cut ironwork.
const Gleam=preload("res://future/votive_glow.gdshader")
static var fire:Mesh
static var glass:ShaderMaterial

static func install(w)->void:
	if w.stage.has_node("Moon"):return
	var batch:MeshInstance3D=w.stage.get_node("Layout")
	# Render shadow depth without the view-dependent player cutaway or the
	# full wet-stone pass. Sharing the immutable mesh adds no new triangles.
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var writer:=MeshInstance3D.new()
	writer.name="CemeteryOccluders"
	writer.mesh=batch.mesh
	writer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var solid:=ShaderMaterial.new()
	solid.shader=preload("res://future/moon_depth.gdshader")
	writer.material_override=solid
	w.stage.add_child(writer)
	var moon:=DirectionalLight3D.new()
	moon.name="Moon"
	moon.light_color=Color.WHITE
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_split_1=.43
	moon.directional_shadow_blend_splits=true
	moon.directional_shadow_max_distance=40.
	moon.shadow_bias=.102
	moon.shadow_normal_bias=1.68
	moon.shadow_blur=1.1
	moon.shadow_enabled=true
	w.stage.add_child(moon)
	moon.look_at(Vector3(.83,-1.,.56))
	w.paint.set_shader_parameter("moonlit",true)
	if not fire:assemble()
	var hot:=MeshInstance3D.new()
	hot.name="CandleHaze"
	hot.mesh=fire
	hot.material_override=glass
	hot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hot.extra_cull_margin=3.7
	w.stage.add_child(hot)

static func assemble()->void:
	# Each record is a lens of scattered light. The first three dimensions
	# locate its wick, the fourth is its radius. Quads orbit with the camera.
	var flames:=[Vector4(-4.38,2.13,13.8,2.14),Vector4(5.42,2.13,13.8,2.14),
		Vector4(-2.28,2.13,5.5,2.1),Vector4(4.52,2.13,.4,2.1),
		Vector4(-2.98,2.13,-7.,2.13),Vector4(17.52,2.13,2.7,2.2),
		Vector4(-18.48,2.13,1,2.13),Vector4(-7.48,2.13,-10,1.91),
		Vector4(-15.76,2.,9.08,1.73),Vector4(-15.94,2.34,-9.37,1.85),
		Vector4(10.06,2.34,8.63,1.85),Vector4(0.,1.74,-14.84,2.86),
		Vector4(0.,7.,-15.1,5.11),Vector4(15.,3.12,-11.03,1.97)]
	for side:float in [-1.,1.]:
		flames.append(Vector4(side*2.33,2.49,17.47,1.99))
		flames.append(Vector4(22.05,2.49,1.-side*2.33,2.1))
		flames.append(Vector4(15.+1.18*side,1.,-10.87,1.84))
		flames.append(Vector4(side*2.08,1.87,-14.98,2.04))
		flames.append(Vector4(side*4.68,5.6,-15.7,2.23))
		flames.append(Vector4(11.+side*1.83,1.66,8.27,1.83))
	fire=haloes(flames)
	glass=ShaderMaterial.new()
	glass.shader=Gleam
	glass.render_priority=2

static func haloes(flames:Array)->ArrayMesh:
	var corners:=PackedVector2Array([Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)])
	var points:=PackedVector3Array()
	var radii:=PackedVector2Array()
	var idx:=PackedInt32Array()
	for p:Vector4 in flames:
		var base:=points.size()
		for q in corners:
			points.append(Vector3(p.x,p.y,p.z))
			radii.append(q*p.w)
		for v:int in [0,1,2,2,3,0]:idx.append(base+v)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_TEX_UV]=radii
	data[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
