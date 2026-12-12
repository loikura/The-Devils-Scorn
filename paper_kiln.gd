extends RefCounted
## Indexed painted batches. No node per brick or pebble.
const WASH = preload("res://paper_wash.gdshader")
const PEN = preload("res://paper_hatching.gdshader")
const SHADE = preload("res://paper_shadow.gdshader")
var patches := PackedVector3Array()
var sheet := PackedVector2Array()
var ink := PackedColorArray()
static var templates := {}
static var paints := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var indices := PackedInt32Array()
var motion_keys := PackedVector2Array()
var pose := Transform3D.IDENTITY
var stack: Array[Transform3D] = []
var rng := RandomNumberGenerator.new()
var lookout := false
var etching := false
var twilight := Color.WHITE

func _init(seed_value: int=713) -> void:
	rng.seed = seed_value

func save(offset: Vector3, scale := 1., yaw := 0., roll := 0.) -> void:
	stack.append(pose)
	pose = pose * Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)*scale,offset)

func restore() -> void:
	pose = stack.pop_back()

func r(low: float,high: float) -> float:
	return rng.randf_range(low,high)

func pick(values: Array) -> String:
	return values[rng.randi_range(0,values.size()-1)]

static func template(key: String, segments: int, top: float) -> Array:
	var hash_key := key+str(segments)+"/"+str(top)
	if not templates.has(hash_key):
		var primitive: PrimitiveMesh
		match key:
			"box": primitive = BoxMesh.new()
			"ball":
				var sphere := SphereMesh.new()
				sphere.radius = .5
				sphere.height = 1.
				sphere.radial_segments = segments
				sphere.rings = maxi(3,segments/2-1)
				primitive = sphere
			_:
				var drum_mesh := CylinderMesh.new()
				drum_mesh.radial_segments = segments
				drum_mesh.rings = 0
				drum_mesh.height = 1.
				drum_mesh.bottom_radius = .5
				drum_mesh.top_radius = .5*top
				primitive = drum_mesh
		var data := primitive.get_mesh_arrays()
		templates[hash_key] = [data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_NORMAL],data[Mesh.ARRAY_INDEX]]
	return templates[hash_key]

func stamp(kind: String,p: Vector3,d: Vector3,paint: String,basis: Basis,segments:=8,top:=1.) -> void:
	if minf(d.x,minf(d.y,d.z))<.00001: return
	var model := pose * Transform3D(basis * Basis.from_scale(d),p)
	var n := model.basis.inverse().transposed()
	var base := vertices.size()
	var data := template(kind,segments,top)
	var pos: PackedVector3Array = data[0]
	var ns: PackedVector3Array = data[1]
	var idx: PackedInt32Array = data[2]
	var color := Color(paint)
	vertices.append_array(model*pos)
	for i in ns.size():
		normals.append((n*ns[i]).normalized())
		tints.append(color)
	for i in idx: indices.append(base+i)

func box(x:float,y:float,z:float,w:float,h:float,d:float,c:String,roll:=0.,yaw:=0.,pitch:=0.) -> void:
	stamp("box",Vector3(x,y,z),Vector3(w,h,d),c,Basis.from_euler(Vector3(pitch,yaw,roll)))

func ball(x:float,y:float,z:float,w:float,h:float,d:float,c:String,roll:=0.,sides:=10) -> void:
	stamp("ball",Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,roll),sides)

func drum(x:float,y:float,z:float,w:float,h:float,d:float,c:String,top:=1.,sides:=12,roll:=0.) -> void:
	stamp("drum",Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,roll),sides,top)

func coin(x:float,y:float,z:float,w:float,h:float,d:float,c:String,sides:=20) -> void:
	stamp("drum",Vector3(x,y,z),Vector3(w,d,h),c,Basis(Vector3.RIGHT,PI*.5),sides)

func bar(a:Vector3,b:Vector3,radius:float,c:String,sides:=6,top:=1.) -> void:
	var along := (b-a)
	if along.length_squared()<.000001: return
	stamp("drum",(a+b)*.5,Vector3(radius*2.,along.length(),radius*2.),c,Basis(Quaternion(Vector3.UP,along.normalized())),sides,top)

func beam(a: Vector3,b: Vector3,width:float,depth:float,c:String) -> void:
	var along := b-a
	if along.length_squared()<.000001: return
	stamp("box",(a+b)*.5,Vector3(width,along.length(),depth),c,Basis(Quaternion(Vector3.UP,along.normalized())))

func tri(a: Vector3,b: Vector3,c: Vector3,paint: String) -> void:
	var normal := (pose.basis*((b-a).cross(c-a))).normalized()
	var shade := Color(paint)
	for point in [a,b,c]:
		indices.append(vertices.size())
		vertices.append(pose*point)
		normals.append(normal)
		tints.append(shade)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: String) -> void:
	tri(a,b,c,paint)
	tri(a,c,d,paint)

func arc(x:float,y:float,z:float,w:float,h:float,radius:float,c:String,start:=0.,stop:=TAU,steps:=22,tilt:=0.) -> void:
	var last := Vector3.ZERO
	for i in steps+1:
		var a := lerpf(start,stop,float(i)/steps)
		var p := Vector3(x,y,z)+Vector3(w*cos(a),h*sin(a),0).rotated(Vector3.BACK,tilt)
		if i>0: bar(last,p,radius,c,5)
		last = p

func curve(a:Vector3,b:Vector3,dip:float,radius:float,c:String,steps:=10) -> void:
	var last := a
	for i in range(1,steps+1):
		var t := float(i)/steps
		var p := a.lerp(b,t)+Vector3.DOWN*(4*t*(1.-t)*dip)
		bar(last,p,radius,c,5)
		last = p

# Local mechanical motion is baked into the packed mesh, not driven by a node per cog.
# Multiple moving parts can share one draw call and travel together on scene changes.
func animate(first:int,kind:int,weight:=1.) -> void:
	motion_keys.resize(vertices.size())
	var key := Vector2(kind,weight*pose.basis.x.length())
	for i in range(first,vertices.size()): motion_keys[i] = key

func lever(first:int) -> void:
	motion_keys.resize(vertices.size())
	var inverse := pose.affine_inverse()
	for i in range(first,vertices.size()):
		motion_keys[i] = Vector2(2,(inverse*vertices[i]).x/1.835*pose.basis.x.length())

func flush(host: Node3D,what: String,animation:=0) -> MeshInstance3D:
	if not patches.is_empty(): flush_shade(host,what+"Shade")
	if vertices.is_empty(): return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = tints
	data[Mesh.ARRAY_INDEX] = indices
	if not motion_keys.is_empty():
		motion_keys.resize(vertices.size())
		data[Mesh.ARRAY_TEX_UV] = motion_keys
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var visual := MeshInstance3D.new()
	visual.name = what
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := str([animation,lookout,etching,twilight])
	if not paints.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = WASH
		mat.set_shader_parameter("movement",animation)
		mat.set_shader_parameter("lookout",lookout)
		mat.set_shader_parameter("etching",etching)
		mat.set_shader_parameter("twilight",twilight)
		if not lookout and animation in [0,1]:
			var pen := ShaderMaterial.new()
			pen.shader = PEN
			pen.set_shader_parameter("width",.009 if etching else .007)
			pen.set_shader_parameter("etched",etching)
			pen.set_shader_parameter("motion",animation)
			mat.next_pass = pen
		paints[key] = mat
	visual.material_override = paints[key]
	if animation or not motion_keys.is_empty(): visual.extra_cull_margin = 4. if animation in [4,5] else .95
	host.add_child(visual)
	vertices.clear()
	normals.clear()
	tints.clear()
	indices.clear()
	motion_keys.clear()
	return visual

func shade(x:float,z:float,w:float,d:float,opacity:=.24,yaw:=.37,light:=false) -> void:
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var pos := Vector3(corner.x*w*.5,0,corner.y*d*.5).rotated(Vector3.UP,yaw)
		var v := pose*(Vector3(x,0,z)+pos)
		v.y = .028 if not light else .039
		patches.append(v)
		sheet.append(corner)
		ink.append(Color(1 if light else 0,0.,0.,opacity))

func flush_shade(host:Node3D,title:String) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = patches
	data[Mesh.ARRAY_TEX_UV] = sheet
	data[Mesh.ARRAY_COLOR] = ink
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var visual := MeshInstance3D.new()
	visual.name = title
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not paints.has("wash"):
		var wash := ShaderMaterial.new()
		wash.shader = SHADE
		paints.wash = wash
	visual.material_override = paints.wash
	host.add_child(visual)
	patches.clear()
	sheet.clear()
	ink.clear()
