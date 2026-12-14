extends Node3D
## Rigid joint chains with IK feet, loose mantle and lantern counter-swing.
const SKIN = preload("res://future/traveler.gdshader")
const FILE := "res://assets/future/traveler.glb"
var phase:=0.0
var life:=0.0
var movement:=0.0
var joints:Dictionary={}
var cloak:ShaderMaterial
var lantern:ShaderMaterial
var ready_to_walk:=false
func _ready()->void:
	if not FileAccess.file_exists(FILE):return
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(FILE),"res://assets/future/",state)!=OK:
		push_error("Traveler mesh could not be opened.")
		return
	var model:=doc.generate_scene(state)
	add_child(model)
	var paint:=ShaderMaterial.new()
	paint.shader=SKIN
	cloak=paint.duplicate()
	cloak.set_shader_parameter("cloth",true)
	lantern=paint.duplicate()
	lantern.set_shader_parameter("ember",true)
	for n in model.find_children("*","Node3D",true,false):
		if n is MeshInstance3D:
			var tag:String=n.get_parent().name
			n.material_override=cloak if tag=="Mantle" else (lantern if tag=="Wick" else paint)
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.extra_cull_margin=.41
		else:
			joints[str(n.name)]=n
	ready_to_walk=joints.has("Stride")
	if not ready_to_walk:
		push_error("Traveler pivots missing.")
		return
	stride(0.,0.)

func stride(speed:float,delta:float)->void:
	if not ready_to_walk:return
	life+=delta
	movement=lerpf(movement,clampf(absf(speed)*.75,0.,1.),1.-exp(-delta*13.))
	var run:=smoothstep(2.,6.5,absf(speed))
	var freq:=clampf(.84+absf(speed)*.213,.85,2.22)
	phase=fposmod(phase+TAU*freq*movement*delta,TAU)
	var m:=movement
	var breath:=sin(life*2.43)
	var bob:=.912-m*(.029+.031*cos(2.*phase)+run*.037)
	joints.Stride.position.y=bob
	if not joints.has("Face"):return
	var body:Node3D=joints.Stride
	body.rotation=Vector3(-.052-m*(.072+.174*run)+.008*breath,.074*sin(phase)*m,.026*cos(phase)*m)
	joints.Face.rotation=Vector3(.027+.068*m+.017*sin(life*1.72),-.044*sin(phase)*m+.05*sin(life*.97),-.018*cos(phase)*m)
	for side in [0,1]:
		var key:="L" if side==0 else "R"
		var a:float=phase+PI*side
		var lift:=maxf(.0,sin(a))
		var dz:=(.247+.145*run)*cos(a)*m
		var dy:=bob-.106-(.102+.124*run)*lift*m
		var reach:=clampf(sqrt(dz*dz+dy*dy),.35,.815)
		var knee:=-acos(clampf((reach*reach-.415*.415-.395*.395)/(2.*.415*.395),-1.,1.))
		var upper:=atan2(-dz,dy)-knee*.49-body.rotation.x
		joints["Hip"+key].rotation.x=upper
		joints["Knee"+key].rotation.x=knee
		joints["Ankle"+key].rotation.x=-upper-knee-body.rotation.x+lift*(.18+.21*run)*m
		joints["Arm"+key].rotation=Vector3(-.13+cos(a)*(.43+.35*run)*m,-.08,.084 if side==1 else -.084)
		joints["Elbow"+key].rotation.x=.24+(.13+.61*run)*m+.08*sin(a)*m
	joints.Mantle.rotation=Vector3(-.012-.065*m-.038*run+.039*sin(life*2.7),.07*sin(phase)*m,.022*breath)
	joints.Wick.rotation.x=-.195*sin(phase+.32)*m+.052*sin(life*3.)
	cloak.set_shader_parameter("wind",life)
	cloak.set_shader_parameter("gait",phase)
	cloak.set_shader_parameter("haste",m)
	lantern.set_shader_parameter("wind",life)
