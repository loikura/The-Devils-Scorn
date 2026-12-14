extends Control
## A small physical set per chapter. The run owns every reward, door and
## encounter. This surface only emits requests after arriving on foot.
signal entered(id:String)
const Places=preload("res://future/places.gd")
const Clay=preload("res://paper_kiln.gd")
const Cast=preload("res://future/pixel_cast.gd")
const Props=preload("res://future/pixel_props.gd")
const Trail=preload("res://bell_trail.gd")
const Paths=preload("res://future/paths.gd")
const Gallery=preload("res://gallery.gd")
const ANCHOR={
	"gate":Vector2(-3.25,2.5),"toll":Vector2(4.5,-1.75),"bell_warden":Vector2(-2.5,-5.75),
	"boss":Vector2(0,-8.5),"enter_chapel":Vector2(0,-7.5),"watchman":Vector2(3,-4),
	"cart":Vector2(6.5,5.5),"watch":Vector2(-8,1),"cabinet":Vector2(-5.75,6.25),
	"cache":Vector2(3.25,6.5),"post":Vector2(8.75,1.25),"imp":Vector2(0,4),
	"ash":Vector2(-8,4.25),"court":Vector2(-7.5,-2.5),"grave":Vector2(-4,-3),
	"altar":Vector2(.25,-2.75),"dealer":Vector2(2.75,3.5),"pawn":Vector2(-8,-6.5),
	"inn":Vector2(6.5,-6.25),"fork_shrine":Vector2(-5.75,.5),"fork_rest":Vector2(6,1),
	"fork_out":Vector2(0,-7.5)
}
const ENVOY={"gate":"guard","cart":"smuggler","toll":"archer","bell_warden":"boss","imp":"imp","pawn":"pawn_actor","dealer":"dealer_actor","watchman":"watchman"}
const TOKEN={"cache":"box","watch":"watch","post":"paper","cabinet":"coupon","court":"badge","ash":"thread","grave":"groom","enter_chapel":"bell","inn":"jar","fork_shrine":"wax","fork_rest":"jar","fork_out":"hand","altar":"wax","boss":"top"}
var place:=Places.SOLAR
var roster:Array=["scavenger"]
var survey:=false
var stops:Dictionary={}
var spawn:=Vector2(0,8)
var at:=Vector2.ZERO
var targets:Dictionary={}
var stage:=Node3D.new()
var port:=SubViewport.new()
var cam:=Camera3D.new()
var paint:=ShaderMaterial.new()
var paths:Paths
var trail:=Trail.new()
var cast:Array[Sprite3D]=[]
var followers:Array[Vector2]=[]
var direction:Array[int]=[]
var gaits:Array[float]=[]
var props:Dictionary={}
var waypoint:=""
var path:=PackedVector2Array()
var near_id:=""
var zoom:=1.
var key_label:="E"
var yaw:=0.
var orbit:=0.
var panorama:=false
var overview:=0.
var clock:=0.
var tracking:Vector2
var motes:Array[Sprite3D]=[]
static var maps:Dictionary={}

func _ready()->void:
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents=true
	port.own_world_3d=true
	port.gui_disable_input=true
	port.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(port)
	port.add_child(stage)
	stage.add_child(cam)
	cam.current=true
	cam.near=.08
	cam.far=145.
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color(Places.TINT.get(place,["4e4350","211a28"])[1])
	if has_node("/root/Preferences"):key_label=get_node("/root/Preferences").key_text("interact")
	var kiln:=Clay.new(131)
	kiln.lookout=true
	var blocks:=[]
	Places.build(place,kiln,blocks,stage)
	preload("res://future/outskirts.gd").build(place,kiln)
	if place!=Places.SOLAR:
		for r:Rect2 in blocks:
			var c:=r.get_center()
			kiln.shade(c.x+.13,c.y+.1,r.size.x*1.38+.61,r.size.y*1.3+.68,.46,.0)
			if r.get_area()<4.:kiln.shade(c.x+.4,c.y+.32,r.size.x*1.45+1.42,r.size.y*1.45+.5,.26,-.56)
	var batch:=kiln.flush(stage,"Layout")
	if not kiln.patches.is_empty():
		kiln.flush_shade(stage,"Shadows")
		stage.get_node("Shadows").position.y=.022
	paint.shader=preload("res://future/field.gdshader")
	paint.set_shader_parameter("reveal",true)
	paint.set_shader_parameter("day",place==Places.SOLAR)
	paint.set_shader_parameter("floor_surface",place!=Places.SOLAR)
	batch.material_override=paint
	if not maps.has(place):maps[place]=Paths.new(blocks)
	paths=maps[place]
	at=spawn if paths.free_at(spawn) and paths.seen.has(Vector2i((spawn*4.).round())) else paths.nearest(spawn)
	tracking=at
	if roster.is_empty():roster=["scavenger"]
	var lead_in:=PackedVector2Array([at])
	if roster.size()>1:
		for angle in [0.,2.82,.94,2.,1.54,3.14,4.71]:
			var initial:=at+Vector2(-2.,.24).rotated(angle)*(roster.size()-1)
			if paths.clear(at,initial):
				lead_in.insert(0,initial)
				break
		if lead_in.size()==1:
			var detour:=paths.route(at,at+Vector2(-5.,-5.))
			for step in detour:lead_in.insert(0,step)
	trail.reset(lead_in)
	for j in roster.size():
		var s:=figure(Cast.frame(roster[j],0,0),1.76/Cast.height(roster[j]))
		cast.append(s)
		followers.append(trail.behind(j*Trail.GAP))
		direction.append(0)
		gaits.append(0.)
		put(s,followers[j])
		if place==Places.MIRROR:
			var double:=figure(Cast.frame(roster[j],0,0),1.83/Cast.height(roster[j]))
			double.modulate=Color("a3b0cd")
			put(double,paths.nearest(Vector2((j-.5*(roster.size()-1))*2.,-3.)))
	for id in stops:
		if survey:break
		var pos:=paths.nearest(ANCHOR.get(id,Vector2.ZERO),targets.values())
		targets[id]=pos
		var pic:Texture2D
		var tall:=.87
		if ENVOY.has(id):
			pic=Props.portrait(preload("res://battle_district.gd").GARB.get(place,"boss") if id=="bell_warden" else ENVOY[id])
			tall=2.8 if id=="bell_warden" else 1.9
		elif id=="boss" and Places.C.FINALS.has(place):
			pic=Props.portrait(Gallery.FINAL[Places.C.FINALS[place]])
			tall=3.1
		else:pic=Props.icon(TOKEN.get(id,"bell"))
		if not pic:pic=Props.item("钥匙")
		var model:=figure(pic,tall)
		props[id]=model
		put(model,pos)
		if tall<1.:model.position.y=.26; model.get_child(0).position.y=-.20
	if place=="预葬墓园":
		for x in [-6.,8.,-10.]:
			var w:=figure(ghost(),.71,false)
			w.position=Vector3(x,0,4.-motes.size()*4.1)
			motes.append(w)
	resized.connect(resize_world)
	resize_world()
	update_camera(0.)
	queue_redraw()

func ghost()->Texture2D:
	var im:=Image.create(16,18,false,Image.FORMAT_RGBA8)
	for x in 14:
		for y in 16:
			if (y>7 or Vector2(x-6.5,y-7).length()<=6.95) and y<14+(1 if x%5<=2 else 0):
				im.set_pixel(x+1,y+1,Color("c4eee1") if y<11 else Color("7eb7ce"))
	for x in [5,10]:im.fill_rect(Rect2i(x,7,2,3),Color("373449"))
	return ImageTexture.create_from_image(im)

func figure(pic:Texture2D,height:float,ground:=true)->Sprite3D:
	var model:=Sprite3D.new()
	model.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	model.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	model.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	model.texture=pic
	model.pixel_size=height/pic.get_height()
	model.offset=Vector2(0.,pic.get_height()*.5)
	model.shaded=false
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(model)
	if ground:
		var shade:=MeshInstance3D.new()
		var pad:=PlaneMesh.new()
		pad.size=Vector2(.76,.46)*clampf(height,.78,2.6)
		shade.mesh=pad
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://ink_ground.gdshader")
		shade.material_override=mat
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(shade)
	return model

func put(actor:Sprite3D,p:Vector2)->void:
	actor.position=Vector3(p.x,.06,p.y)

func resize_world()->void:
	if not is_inside_tree():return
	var pixels:Vector2=(size*(get_viewport_transform()*get_global_transform()).get_scale().abs()).round()
	port.size=Vector2i(pixels.max(Vector2(32,32)))
	paint.set_shader_parameter("aspect",float(port.size.x)/float(port.size.y))
	queue_redraw()

func update_camera(delta:float)->void:
	orbit=lerp_angle(orbit,yaw,1.-exp(-delta*12.))
	overview=lerpf(overview,1. if panorama else 0.,1.-exp(-delta*8.))
	tracking=tracking.lerp(at,1.-exp(-delta*12.))
	var solar:=place==Places.SOLAR
	var angle:=deg_to_rad(lerpf(10.5 if solar else 26.,54.,overview))
	var distance:=lerpf((15.1 if solar else 13.15)/zoom,35.5,overview)
	var tilt:=Vector3(0.,sin(angle),cos(angle)).rotated(Vector3.UP,orbit)
	var ahead:=Vector3.FORWARD.rotated(Vector3.UP,orbit)
	var focus:=Vector3(tracking.x,2.60 if solar else 1.74,tracking.y)+ahead*(1.76 if solar else 1.84)
	focus=focus.lerp(Vector3(0,1.,0),overview)
	cam.fov=lerpf(47. if solar else 43.,47.,overview)
	cam.global_position=focus+tilt*distance
	cam.look_at(focus)
	var pawn:=Vector3(at.x,0.,at.y)
	var center:=pawn+Vector3.UP*.91
	paint.set_shader_parameter("pawn",pawn)
	paint.set_shader_parameter("pin",cam.unproject_position(center)/Vector2(port.size))
	paint.set_shader_parameter("eye",(cam.global_position-center).dot(cam.global_basis.z))
	paint.set_shader_parameter("sun_time",clock)
	for j in motes.size():
		var s:=motes[j]
		var wave:=sin(clock*1.6+float(j)*4.)
		s.visible=wave>.1
		s.position.y=.58+wave*.85
		s.position.x=([-6.,8.,-10.][j] as float)+.36*cos(clock*1.36+j)

func pin_of(pos:Vector2,h:float)->Vector2:
	var v:=Vector3(pos.x,h,pos.y)
	if cam.is_position_behind(v):return Vector2(-500.,-500.)
	return cam.unproject_position(v)*size/Vector2(port.size)

func marker(id:String)->Vector2:
	var s:Sprite3D=props[id]
	return pin_of(targets[id],s.pixel_size*s.texture.get_height()+s.position.y+.25)

func _draw()->void:
	if not is_node_ready():return
	draw_texture_rect(port.get_texture(),Rect2(Vector2.ZERO,size),false)
	if not path.is_empty():
		var p:=pin_of(path[-1],.1)
		draw_arc(p,8.,0.,TAU,20,Color("fff4b6"),2.)
	if survey:return
	for id in targets:
		var p:=marker(id).round()
		if p.y<0 or p.y>size.y or p.x<0 or p.x>size.x:continue
		var gold:=Color("ffd586") if id in ["gate","toll","bell_warden","boss","fork_out"] else Color("bfe4da")
		var box:=Rect2(p-Vector2(28,16),Vector2(56,80))
		if near_id==id or waypoint==id or box.has_point(get_local_mouse_position()):
			var font:=get_theme_default_font()
			var caption:String=(key_label+"  " if near_id==id else "")+str(stops[id])
			var length:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
			var x:=clampf(p.x-length*.5,12.,size.x-length-12.)
			draw_rect(Rect2(x-9.,p.y-22.,length+18.,27.),Color("151428ed"))
			draw_string(font,Vector2(x,p.y-2.),caption,HORIZONTAL_ALIGNMENT_LEFT,-1.,16,gold)
		elif id=="watch":
			draw_circle(p,14.,Color("1e1522ed"))
			draw_arc(p,14.,0.,TAU,24,Color("b68a52"),1.5)
			draw_texture_rect(props[id].texture,Rect2(p-Vector2(10,10),Vector2(20,20)),false)
		else:
			for r:float in [7.,4.]:
				draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.7,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.7]),Color("201525") if r>5. else gold)

func _gui_input(event:InputEvent)->void:
	if not can_process() or not is_visible_in_tree():return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom=clampf(zoom+.10*(1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1.),.68,1.52)
		panorama=false
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		click_at(event.position)
		accept_event()
	elif event is InputEventMouseMotion and not survey:queue_redraw()

func click_at(point:Vector2)->void:
	for id in targets:
		var top:=marker(id)
		var feet:=pin_of(targets[id],.05)
		if Rect2(top.x-22,top.y-20,44,maxf(47,feet.y-top.y+25.)).has_point(point):
			walk_to(id)
			return
	var px:=point*Vector2(port.size)/size
	var ground=Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(px),cam.project_ray_normal(px))
	if ground==null:return
	var destination:=Vector2(ground.x,ground.z)
	if absf(destination.x)>13. or absf(destination.y)>11.:return
	waypoint=""
	path=paths.route(at,destination)

func walk_to(id:String)->void:
	if survey or not targets.has(id):return
	waypoint=id
	path=paths.route(at,targets[id])
	if close_to(id):arrive(id)

func close_to(id:String)->bool:
	return targets.has(id) and at.distance_squared_to(targets[id])<=1.53 and paths.clear(at,targets[id])

func arrive(id:String)->void:
	path.clear()
	waypoint=""
	if not survey and close_to(id):entered.emit(id)

func _unhandled_key_input(event:InputEvent)->void:
	if not (event is InputEventKey and event.pressed and not event.echo) or not is_visible_in_tree():return
	if not survey and InputMap.has_action("journey_interact") and event.is_action_pressed("journey_interact"):
		if not near_id.is_empty():
			get_viewport().set_input_as_handled()
			arrive(near_id)
		return
	match event.keycode:
		KEY_Q,KEY_R:
			if not survey:return
			yaw+=PI*.25*(1. if event.keycode==KEY_R else -1.)
		KEY_V:
			if not survey:return
			panorama=not panorama
		_:return
	get_viewport().set_input_as_handled()

func _process(delta:float)->void:
	if not is_visible_in_tree():return
	var axes:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if not survey and InputMap.has_action("journey_walk_left"):
		axes.x=Input.get_axis("journey_walk_left","journey_walk_right")
	move(axes,minf(.09,delta),Input.is_key_pressed(KEY_SHIFT))

func move(axes:Vector2,dt:float,sprint:bool)->void:
	clock+=dt
	var remaining:=dt*(6.8 if sprint else 3.9)
	var start:=at
	if not axes.is_zero_approx():
		path.clear()
		waypoint=""
		var d:=axes.normalized().rotated(-orbit)
		while remaining>.00001:
			var length:=minf(remaining,.052)
			var v:=d*length
			var dest:=at+v
			if paths.clear(at,dest):at=dest
			elif paths.clear(at,at+Vector2(v.x,0)):at.x+=v.x
			elif paths.clear(at,at+Vector2(0,v.y)):at.y+=v.y
			else:break
			remaining-=length
			trail.record(at)
	else:
		while not path.is_empty() and remaining>.00001:
			var dest:=at.move_toward(path[0],remaining)
			if not paths.clear(at,dest):
				path.clear()
				waypoint=""
				break
			remaining-=at.distance_to(dest)
			at=dest
			trail.record(at)
			if at==path[0]:path.remove_at(0)
			if close_to(waypoint):break
	for j in roster.size():
		var pos:=trail.behind(j*Trail.GAP)
		var offset:Vector2=(pos-followers[j]).rotated(orbit)
		var frame:=0
		if offset.length_squared()>.000001:
			gaits[j]+=offset.length()*2.18
			frame=int(gaits[j])%4
			if absf(offset.x)>absf(offset.y):direction[j]=2 if offset.x>0. else 3
			else:direction[j]=0 if offset.y>0. else 1
			followers[j]=pos
			put(cast[j],pos)
		var image:=Cast.frame(roster[j],direction[j],frame)
		if cast[j].texture!=image:cast[j].texture=image
	var was:=near_id
	near_id=""
	for id in targets:
		if close_to(id) and (near_id.is_empty() or at.distance_squared_to(targets[id])<at.distance_squared_to(targets[near_id])):near_id=id
	update_camera(dt)
	if not survey or start!=at or not path.is_empty() or was!=near_id or panorama:queue_redraw()
	if close_to(waypoint):arrive(waypoint)
