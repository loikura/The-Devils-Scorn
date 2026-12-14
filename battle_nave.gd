extends Node3D
## The same glass, masonry, candlelight and altar as the exploration room.
## The two side aisles are left clear by the chapel's combat builder.
const Interior = preload("res://chapel_set.gd")
const FLOOR := Interior.Sill + .079
var hall
var board:Control
var wave:=Vector2.ZERO
var strength:=0.

func _init(pixel:bool) -> void:
	name = "WatchmansNave"
	hall = Interior.build(pixel,true)
	add_child(hall)

func _process(delta:float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not is_instance_valid(board) or not board.is_visible_in_tree():
		return
	hall.tick(delta,camera,Vector3(0.,FLOOR,-8.6),true,false,get_viewport().size.aspect())
	if strength>0.:
		strength=maxf(0.,strength-2.8*delta)
		for group in ["tiles","carpet"]:
			hall.medium[group].set_shader_parameter("knock",Vector3(wave.x,wave.y,strength))

func toll(at:Vector3,full:bool) -> void:
	wave=Vector2(at.x,at.z)
	strength=1. if full else .46

static func compose(camera:Camera3D,span:float) -> void:
	# The board preserves screen-space slot positions and a clear central
	# aisle. A high-cost projection change only affects the painted room.
	var at_table := span < 10.
	var push := clampf(1.-span/13.5,0.,.065) if not at_table else 0.
	camera.position = Vector3(0.,4.54-push*3.3,.35-push*7.)
	camera.rotation = Vector3(-.183+push*.16,0.,0.)
	camera.fov = (31. if at_table else 35.5)*(1.-push)

static func anchor(camera:Camera3D,pawn:Node3D,foot:Vector2,frame:Vector2,height:float) -> void:
	# Intersect the screen ray with the actual floor. A billboard one
	# metre farther away must be correspondingly taller to match the UI.
	var half_view := tan(deg_to_rad(camera.fov*.5))
	var offset := (foot-frame*.5)*(2.*half_view/frame.y)
	var ray := camera.basis*Vector3(offset.x,-offset.y,-1.)
	var depth := (camera.position.y-FLOOR)/maxf(.1,-ray.y)
	pawn.position = camera.position+depth*ray
	pawn.scale = Vector3.ONE*(height*depth*half_view/frame.y)
