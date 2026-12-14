extends Control
signal investigated(id:String)
var party:Array = []
var pixel:=false
var inside:=false
var resume_pose:Dictionary={}
var battle_mode:=false
var blocked:=false
var at:=Vector2(0,21.45)
var heading:=0.
var zoom:=1.
var direction:=PI

func set_blocked(value:bool) -> void:
	blocked=value

func save_pose()->Dictionary:
	return {"at":at, "heading":heading, "zoom":zoom, "direction":direction}

var warden_gone:=false
var cellar_open:=false
var impact:=0.
var viewport:SubViewport

func room_texture()->Texture2D:
	return viewport.get_texture() if viewport else null

const SetPiece=preload("res://chapel_set.gd")
const Cast=preload("res://ink_actor.gd")
const Paper=preload("res://chapel_actor.gdshader")
const SITES:={"grave":Vector2(-5.88,10.78),"coffin_0":Vector2(-3.95,-7.93),"coffin_1":Vector2(-3.95,-9.7),"coffin_2":Vector2(-3.95,-11.47),
	"warden":Vector2(1.77,-8.87),"cellar":Vector2(3.95,-9.916),"altar":Vector2(0,-11.31),"exit":Vector2(0,21.8)}
const NAMES:={"grave":"长苔的墓碑","coffin_0":"鹿纹棺","coffin_1":"鸦纹棺","coffin_2":"兔纹棺",
	"warden":"守夜人","cellar":"地下室","altar":"祭坛","exit":"铁门"}
const EN:={"grave":"Mossy grave","coffin_0":"Stag coffin","coffin_1":"Crow coffin","coffin_2":"Hare coffin",
	"warden":"Night guard","cellar":"Cellar","altar":"Altar","exit":"Gate"}
const STEP:=.2
const BOUNDS:=Rect2(-9.21,-12.61,18.42,35.334)
var model
var camera:Camera3D
var actor
var warden
var friends:=[]
var history:=[ ]
var angle:=0.
var pan:=0.
var dragging:=false
var markers:={}
var progress:=0.
var steps:=PackedVector2Array()
var aimed:=""
var nearby:=""
var nav:AStarGrid2D
var solids:Array[Rect2]=[]
var prefs
var cell_time:=0.
var frame:=0.
static var walker:AStarGrid2D

func _ready()->void:
	prefs=get_node("/root/Preferences")
	mouse_filter=MOUSE_FILTER_IGNORE if battle_mode else MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST if pixel else TEXTURE_FILTER_LINEAR
	clip_contents=true
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.gui_disable_input=true
	viewport.handle_input_locally=false
	viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d=Viewport.MSAA_DISABLED if pixel else Viewport.MSAA_2X
	add_child(viewport)
	model=SetPiece.build(pixel,battle_mode)
	viewport.add_child(model)
	camera=Camera3D.new()
	camera.current=true
	camera.near=.05
	camera.far=96.
	viewport.add_child(camera)
	measure()
	if battle_mode:
		inside=true
		render(0.)
		return
	setup_navigation()
	if inside:at=Vector2(0.,-3.85)
	if not resume_pose.is_empty():
		var proposed:Vector2=resume_pose.get("at",at)
		if clear_point(proposed):at=proposed
		heading=float(resume_pose.get("heading",0.))
		zoom=clampf(resume_pose.get("zoom",1.),.74,1.43)
		direction=float(resume_pose.get("direction",PI))
	angle=heading
	inside=at.y<0.
	pan=1. if inside else 0.
	if party.is_empty():party=["scavenger"]
	actor=puppet(party.front())
	for i in range(1,mini(3,party.size())):
		friends.append(puppet(party[i]))
	warden=puppet("guard")
	warden.position=to_world(SITES.warden)
	warden.scale=Vector3.ONE*1.19
	var portrait:Texture2D=preload("res://gallery.gd").actor("watchman")
	if portrait:
		warden.set_process(false)
		warden.ink.set_shader_parameter("drawings",portrait)
		warden.ink.set_shader_parameter("cell",Vector4(0.,0.,1.,1.))
		warden.ink.set_shader_parameter("frame_ratio",float(portrait.get_width())/portrait.get_height())
	render(0.)

func measure()->void:
	var ratio:=get_screen_transform().get_scale().abs()
	var extent:=(size*ratio).round().max(Vector2(16,9))
	if pixel:extent=(extent*minf(1.,450./extent.y)).round()
	if viewport.size!=Vector2i(extent):viewport.size=Vector2i(extent)

func puppet(id:String):
	var who=Cast.build(id)
	model.add_child(who)
	# A fresh shader on the same custom foot mesh keeps walk timing and
	# directional cels. Keep the ink library immutable for the main map.
	who.ink.shader=Paper
	who.ink.set_shader_parameter("pixel",pixel)
	who.ink.set_shader_parameter("drawings",Cast.load_sheet(Cast.resolve(id)))
	who.view_index=-1
	who.select_cel(0)
	who.scale=Vector3.ONE*.818
	return who

func setup_navigation()->void:
	for rect in model.obstacles:solids.append(rect.grow(.202))
	if not walker:
		walker=AStarGrid2D.new()
		walker.region=Rect2i(-47,-64,95,179)
		walker.cell_size=Vector2.ONE*STEP
		walker.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		walker.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		walker.update()
		for x in range(-47,48):
			for y in range(-64,115):
				var s:=Vector2i(x,y)
				var p:=Vector2(s)*STEP
				if not BOUNDS.has_point(p) or (p.y<0. and absf(p.x)>5.05):
					walker.set_point_solid(s,true)
		for r in solids:
			var lo:=Vector2i((r.position/STEP).floor())
			var hi:=Vector2i((r.end/STEP).ceil())
			for x in range(lo.x,hi.x+1):
				for y in range(lo.y,hi.y+1):
					var id:=Vector2i(x,y)
					if walker.region.has_point(id) and r.has_point(Vector2(id)*STEP):
						walker.set_point_solid(id,true)
	nav=walker

func clear_point(p:Vector2)->bool:
	if not BOUNDS.has_point(p) or (p.y<.47 and absf(p.x)>5.05):return false
	for r in solids:
		if r.has_point(p):return false
	return true

func overlap(r:Rect2,a:Vector2,b:Vector2)->bool:
	var box:=AABB(Vector3(r.position.x,-1.,r.position.y),Vector3(r.size.x,2.,r.size.y))
	return box.intersects_segment(Vector3(a.x,0,a.y),Vector3(b.x,0,b.y))!=null

func traversable(a:Vector2,b:Vector2)->bool:
	if not clear_point(b):return false
	for r in solids:
		if overlap(r,a,b):return false
	return true

func nearest(p:Vector2,origin:bool)->Vector2i:
	var cell:=Vector2i((p/STEP).round())
	var bestd:=INF
	var best:=Vector2i(10000,10000)
	for r in range(0,23):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:continue
				var q:=cell+Vector2i(x,y)
				if not nav.region.has_point(q) or nav.is_point_solid(q):continue
				var pt:=Vector2(q)*STEP
				if origin and not traversable(p,pt):continue
				var distance:=pt.distance_to(p)+.03*pt.distance_to(at)
				if distance<bestd:
					bestd=distance
					best=q
		if bestd<INF:return best
	return best

func go_to(goal:Vector2,id:="")->bool:
	steps.clear()
	aimed=""
	var end:=nearest(goal.clamp(BOUNDS.position,BOUNDS.end),false)
	var origin:=nearest(at,true)
	if not nav.region.has_point(end) or not nav.region.has_point(origin):return false
	var raw:=nav.get_point_path(origin,end)
	if raw.is_empty():return false
	var anchor:=at
	for i in range(1,raw.size()):
		if not traversable(anchor,raw[i]):
			anchor=raw[i-1]
			steps.append(anchor)
	steps.append(raw[-1])
	aimed=id
	return true

func can_reach(id:String,p:Vector2)->bool:
	if not SITES.has(id) or (id=="warden" and warden_gone):return false
	var target:Vector2=SITES[id]
	if (p.y<0.)!=(target.y<0.) or p.distance_to(target)>1.68:return false
	for r in model.obstacles:
		if r.has_point(target):continue
		if overlap(r,p,target):return false
	return true

func point_of_interest()->String:
	var result:=""
	var closest:=INF
	for id in SITES:
		if can_reach(id,at):
			var d:=at.distance_squared_to(SITES[id])
			if d<closest:
				closest=d
				result=id
	return result

func inspect(id:String)->void:
	if blocked or battle_mode or not can_reach(id,at):return
	steps.clear()
	aimed=""
	investigated.emit(id)

func _input(e:InputEvent)->void:
	if battle_mode or blocked or not is_visible_in_tree():return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_MIDDLE and not e.pressed:dragging=false
	if e is InputEventMouseMotion and dragging:
		heading=wrapf(heading-e.relative.x*.008,-PI,PI)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.is_action_pressed("journey_interact"):
			get_viewport().set_input_as_handled()
			inspect(point_of_interest())
		elif e.keycode==KEY_Q or e.keycode==KEY_R:
			heading=wrapf(heading+(-PI*.25 if e.keycode==KEY_Q else PI*.25),-PI,PI)
			get_viewport().set_input_as_handled()

func _gui_input(e:InputEvent)->void:
	if battle_mode or blocked or not e is InputEventMouseButton or not e.pressed:return
	match e.button_index:
		MOUSE_BUTTON_MIDDLE:dragging=true
		MOUSE_BUTTON_WHEEL_UP:zoom=minf(1.43,zoom*1.113)
		MOUSE_BUTTON_WHEEL_DOWN:zoom=maxf(.74,zoom/1.113)
		MOUSE_BUTTON_LEFT:
			accept_event()
			for id in markers:
				if markers[id].has_point(e.position):
					if can_reach(id,at):inspect(id)
					else:go_to(SITES[id],id)
					return
			var pt:Vector2=e.position/size*Vector2(viewport.size)
			var start:=camera.project_ray_origin(pt)
			var ray:=camera.project_ray_normal(pt)
			if ray.y>=-.01:return
			var home:=start+ray*(-start.y/ray.y)
			if home.z<2.46 and absf(home.x)<5.49:
				home+=ray*(SetPiece.Sill/ray.y)
			go_to(Vector2(home.x,home.z))
		_:return
	accept_event()

static func to_world(p:Vector2)->Vector3:
	var h:=0.
	if p.y<.021:h=SetPiece.Sill
	elif absf(p.x)<2.214 and p.y<2.273:h=.12*clampf(7.-floorf((p.y-.04)/.317),0.,7.)
	return Vector3(p.x,h+.024,p.y)

func walk(delta:float)->void:
	var axis:=Input.get_axis("journey_walk_left","journey_walk_right")
	var depth:=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var intent:=Vector2(axis,depth).normalized().rotated(angle)
	if intent!=Vector2.ZERO:
		steps.clear()
		aimed=""
	var budget:=delta*4.05
	while budget>.000001 and (intent!=Vector2.ZERO or not steps.is_empty()):
		var stride:=minf(.08,budget)
		var p:=at+stride*intent
		if intent==Vector2.ZERO:
			p=at.move_toward(steps[0],stride)
			if p.is_equal_approx(steps[0]):steps.remove_at(0)
		budget-=stride
		if not clear_point(p):
			if intent==Vector2.ZERO:
				steps.clear()
				aimed=""
				break
			if clear_point(Vector2(p.x,at.y)):p.y=at.y
			elif clear_point(Vector2(at.x,p.y)):p.x=at.x
			else:break
		if p.distance_squared_to(at)>.0000001:direction=atan2(p.x-at.x,p.y-at.y)
		at=p
		if history.is_empty() or at.distance_to(history.front()[0])>.052:
			history.push_front([at,direction])
			if history.size()>56:history.pop_back()
	if steps.is_empty() and aimed!="":
		var id:=aimed
		aimed=""
		inspect(id)
		
func _process(delta:float)->void:
	if not is_instance_valid(model):return
	if not battle_mode and not is_visible_in_tree():return
	var dt:=minf(.1,delta)
	if not battle_mode:
		var previous:=at
		if not blocked:walk(dt)
		if not is_inside_tree():return
		actor.set_meta("walking",at!=previous)
		angle=lerp_angle(angle,heading,1.-exp(-16.*dt))
		inside=at.y<0.
		pan=move_toward(pan,1. if inside else 0.,dt*1.55)
	render(dt)

func render(delta:float)->void:
	measure()
	var aspect:=float(viewport.size.x)/viewport.size.y
	frame+=delta
	if battle_mode:
		camera.fov=rad_to_deg(2.*atan(6.10/(8.35*maxf(aspect,1.12))))*(1.-.05*impact)
		camera.position=Vector3(.025*sin(frame*.442),2.558,-1.38)
		camera.rotation=Vector3(-.093,.0,.0)
		model.tick(delta,camera,Vector3(0,1.7,-8.),true,false,aspect)
		return
	var focus:=to_world(at)
	actor.position=focus
	actor.rotation.y=direction
	warden.visible=not warden_gone
	warden.ink.set_shader_parameter("mirror",at.x<SITES.warden.x)
	warden.ink.set_shader_parameter("bank",.015*sin(frame*1.85))
	var lit:=.0
	for i in SetPiece.LAMPS:
		lit=maxf(lit,1.-smoothstep(.44,3.01,focus.distance_to(Vector3(i.x,i.y-.8,i.z))))
	actor.ink.set_shader_parameter("glow",lit)
	for i in friends.size():
		var idx:=(i+1)*14
		var companion=friends[i]
		companion.visible=history.size()>idx
		if not companion.visible:continue
		companion.position=to_world(history[idx][0])
		companion.rotation.y=history[idx][1]
		companion.set_meta("walking",actor.get_meta("walking",false))
		companion.ink.set_shader_parameter("glow",lit)
	var pitch:=lerpf(.383,.551,pan)
	var axis:=Vector3(-sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))
	var anchor:=focus+Vector3.UP*lerpf(1.65,1.39,pan)
	var dist:=lerpf(11.1,8.25,pan)/zoom
	camera.fov=lerpf(49.,53.,pan)
	camera.position=anchor+dist*axis
	camera.look_at(anchor)
	nearby=point_of_interest()
	model.tick(delta,camera,focus+Vector3.UP*.781,inside,cellar_open,aspect)
	queue_redraw()
	
func _draw()->void:
	if not viewport:return
	draw_texture_rect(room_texture(),Rect2(Vector2.ZERO,size),false)
	markers.clear()
	if battle_mode or blocked:return
	for id in SITES:
		var p:Vector2=SITES[id]
		if (p.y<0.)!=inside or (id=="warden" and warden_gone):continue
		var d:=at.distance_to(p)
		if d>9.74:continue
		var v:=to_world(p)
		v.y+=float({"warden":2.55,"grave":1.97,"exit":1.16,"altar":1.83}.get(id,1.17))
		if camera.is_position_behind(v):continue
		var spot:=camera.unproject_position(v)/Vector2(viewport.size)*size
		if not Rect2(Vector2.ZERO,size).grow(-8.).has_point(spot):continue
		var color:=Color({"coffin_0":"ffce7f","coffin_1":"9acbff","coffin_2":"fa777d"}.get(id,"efd4a9"))
		markers[id]=Rect2(spot-Vector2(26,22),Vector2(52,88))
		var selected:bool=(id==nearby or id==aimed or markers[id].has_point(get_local_mouse_position()))
		var radius:=5. if not selected else 6.9
		var q:=spot+Vector2(0,1.77*sin(2.91*frame+p.x))
		var corners:=PackedVector2Array([q+Vector2.UP*radius,q+Vector2.RIGHT*radius*.67,q+Vector2.DOWN*radius,q+Vector2.LEFT*radius*.67])
		draw_colored_polygon(corners,color)
		corners.append(corners[0])
		draw_polyline(corners,Color("211824"),1.41,true)
		if not selected:continue
		var title:String=prefs.t(NAMES[id],EN[id])
		if id==nearby:title="["+prefs.key_text("interact")+"]  "+title
		var font:=get_theme_default_font()
		var width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+22.
		var box:=Rect2(clampf(q.x-width*.5,0.,size.x-width),maxf(0,q.y-44),width,32.)
		markers[id]=markers[id].merge(box)
		draw_rect(box,Color("180f1dde"))
		draw_line(box.position,box.position+Vector2.RIGHT*width,color,1.)
		draw_string(font,box.position+Vector2(0,22),title,HORIZONTAL_ALIGNMENT_CENTER,width,17,color)
