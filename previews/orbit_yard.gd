extends Node3D
## F6 camera study. The gate, cart and character are scale references.
const RADIUS := 11.0
const HEIGHT := 7.0
var heading := 0.0
var focus := Vector3(0,0.8,0)
var camera := Camera3D.new()
var marker: MeshInstance3D
var dragging := false

func block(extent: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = extent
	var ink := StandardMaterial3D.new()
	ink.albedo_color = color
	mesh.material = ink
	node.mesh = mesh
	add_child(node)
	node.position = at
	return node

func _ready() -> void:
	block(Vector3(14,0.15,10),Vector3(0,-0.08,0),Color("#494746"))
	block(Vector3(12,0.03,2.4),Vector3.ZERO,Color("#887d68"))
	for x in [-2.0,2.0]: block(Vector3(0.42,2.8,0.42),Vector3(x,1.4,-1.8),Color("#433631"))
	block(Vector3(4.7,0.4,0.72),Vector3(0,2.8,-1.8),Color("#554039"))
	block(Vector3(1.7,0.9,0.95),Vector3(3.0,0.45,0.9),Color("#967448"))
	marker = block(Vector3(0.45,1.15,0.45),Vector3(0,0.59,0),Color("#d4cfb9"))
	block(Vector3(0.27,0.3,0.06),Vector3(2.6,0.93,1.14),Color("#ac483c"))
	var key := DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees = Vector3(-57,-35,0)
	key.shadow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#27282c")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#b0a597")
	add_child(world)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8
	add_child(camera)
	camera.current = true
	orbit(0)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	var legend := Label.new()
	legend.position = Vector2(20,16)
	legend.text = "无声岗哨 · 镜头灰盒\n左右键或按住鼠标中键拖动环视，WASD 移动"
	overlay.add_child(legend)

func orbit(delta_angle: float) -> void:
	heading = wrapf(heading + delta_angle,-PI,PI)
	camera.position = focus + Vector3(sin(heading)*RADIUS,HEIGHT,cos(heading)*RADIUS)
	camera.look_at(focus,Vector3.UP)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		dragging = event.pressed
	elif event is InputEventMouseMotion and dragging:
		orbit(-event.relative.x * 0.008)

func _process(delta: float) -> void:
	var rotation_input := Input.get_axis("ui_left","ui_right")
	var move := Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
	if rotation_input == 0 and move == Vector2.ZERO: return
	orbit(rotation_input * 1.8 * delta)
	var right := camera.global_basis.x
	var back := Vector3(sin(heading),0,cos(heading))
	var pos := marker.position + (right*move.x+back*move.y)*delta*3.0
	marker.position = Vector3(clampf(pos.x,-5.5,5.5),0.59,clampf(pos.z,-4,4))
	focus = Vector3(marker.position.x,0.8,marker.position.z)
	orbit(0)
