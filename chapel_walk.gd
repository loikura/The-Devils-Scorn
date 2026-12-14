extends Control
signal investigated(id:String)
var party:Array = []
var pixel:=false
var inside:=false
var resume_pose:Dictionary={}
var battle_mode:=false
var blocked:=false
var survey_only:=false:
	set(value):
		survey_only=value
		if value:
			if aimed!="":steps.clear()
			aimed=""
			nearby=""
			markers.clear()
			spots.clear()
		queue_redraw()
const START := Vector2(0.,19.85)
const AISLE := Vector2(0.,-3.85)
const SPEED := 4.05
const Trail = preload("res://bell_trail.gd")
var at:=START
var heading:=0.
var preview_angles := false
var zoom:=1.
var direction:=PI

func set_blocked(value:bool) -> void:
	blocked=value
	if value:
		steps.clear()
		aimed=""
		markers.clear()
	queue_redraw()

func save_pose()->Dictionary:
	return {"at":at, "heading":heading, "zoom":zoom, "direction":direction,
		"trail":PackedVector2Array(trail.points), "pan":pan}

var warden_gone:=false:
	set(value):
		if value==warden_gone:return
		warden_gone=value
		if nav:
			setup_navigation()
			if aimed=="warden":
				aimed=""
				steps.clear()
var cellar_open:=false
var impact:=0.
var viewport:SubViewport

func room_texture()->Texture2D:
	return viewport.get_texture() if viewport else null

const SetPiece=preload("res://chapel_set.gd")
const Cast=preload("res://ink_actor.gd")
const Players=preload("res://future/pixel_cast.gd")
const Props=preload("res://future/pixel_props.gd")
const Paper=preload("res://chapel_actor.gdshader")
static var nearest_paper:Shader

# Retain the chapel's camera-space foot pivot, wax highlights and blue rim.
# Native 256-cels already contain the pixel clusters; the older 64-cell
# atlas quantization would destroy the eyes, the hem and the thin lantern.
static func pixel_paper()->Shader:
	if not nearest_paper:
		nearest_paper=Shader.new()
		nearest_paper.code=Paper.code.replace("filter_linear_mipmap","filter_nearest")
	return nearest_paper

class Walker extends Node3D:
	var key:String
	var ink:=ShaderMaterial.new()
	var ground:=MeshInstance3D.new()
	var sheet:=MeshInstance3D.new()
	var gait:=0.
	var view_index:=-1
	var metric:=1.

	func _init(role:String,skin:Shader)->void:
		key=role
		name="Paper_"+key
		set_meta("key",role)
		metric=Players.height(role)
		ink.shader=skin
		ink.set_shader_parameter("cell",Vector4(0.,0.,1.,1.))
		ink.set_shader_parameter("paper_height",2./metric)
		ink.set_shader_parameter("frame_ratio",1.)
		ink.set_shader_parameter("mirror",false)
		var paper:=QuadMesh.new()
		paper.size=Vector2.ONE*2.
		sheet.name="Ink"
		sheet.mesh=paper
		sheet.material_override=ink
		sheet.custom_aabb=AABB(Vector3(-1.6,-.1,-1.6),Vector3(3.2,2.6,3.2))
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		var pool:=PlaneMesh.new()
		pool.size=Vector2(1.55,1.11)
		ground.name="Pool"
		ground.mesh=pool
		ground.position.y=.016
		ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://ink_ground.gdshader")
		shade.render_priority=-2
		ground.material_override=shade
		add_child(ground)

	func stride(lens:Camera3D,distance:float)->void:
		# All three walkers phase by their own distance, including sprints.
		var toward:=global_basis.z.normalized()
		var side:=toward.dot(lens.global_basis.x)
		var facing:=2 if side>.45 else (3 if side<-.45 else (1 if toward.dot(lens.global_basis.z)<0. else 0))
		gait=fposmod(gait+distance*8.92/SPEED,4.) if distance>0. else 0.
		var step:=int(gait)
		view_index=4*facing+step
		ink.set_shader_parameter("drawings",Players.walk(key,facing,gait) if distance>0. else Players.idle(key,facing,Time.get_ticks_msec()*.001))
		set_meta("cel",step)
		set_meta("facing",facing)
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
var projections:Dictionary={}
var friends:=[]
var trail := Trail.new()
var angle:=0.
var pan:=0.
var markers:={}
var spots:={}
var steps:=PackedVector2Array()
var aimed:=""
var nearby:=""
var nav:AStarGrid2D
var solids:Array[Rect2]=[]
var prefs
var frame:=0.
var focus_height := 0.
static var grids := {}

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
	if inside:at=AISLE
	if not resume_pose.is_empty():
		var proposed:Vector2=resume_pose.get("at",at)
		if clear_point(proposed):at=proposed
		if preview_angles:heading=float(resume_pose.get("heading",0.))
		zoom=clampf(resume_pose.get("zoom",1.),.74,1.43)
		direction=float(resume_pose.get("direction",PI))
	angle=heading
	inside=at.y<0.
	pan=clampf(resume_pose.get("pan",1. if inside else 0.),0.,1.)
	focus_height=to_world(at).y
	var path: PackedVector2Array=resume_pose.get("trail",PackedVector2Array())
	if path.is_empty() or not path[-1].is_equal_approx(at):
		path=PackedVector2Array([at])
		if at==START:
			path=PackedVector2Array([Vector2(-2.,21.85), Vector2(0.,21.85), START])
		elif at==AISLE:
			path=PackedVector2Array([Vector2(0.,.15), AISLE])
	trail.reset(path)
	if party.is_empty():party=["scavenger"]
	actor=puppet(party.front())
	actor.position=to_world(at)
	actor.rotation.y=direction
	for i in range(1,mini(3,party.size())):
		var other=puppet(party[i])
		var distance:=Trail.GAP*i
		var foot:=trail.behind(distance)
		var toward:=trail.behind(distance-.05)-foot
		other.position=to_world(foot)
		other.rotation.y=atan2(toward.x,toward.y)
		friends.append(other)
	warden=puppet("guard")
	warden.position=to_world(SITES.warden)
	warden.scale=Vector3.ONE*1.33
	# The guard is taller than the party and needs a larger cutout than his HUD icon.
	var portrait:Texture2D=Props.icon("bell_keeper",128)
	if portrait:
		warden.set_process(false)
		warden.ink.shader=pixel_paper()
		warden.ink.set_shader_parameter("pixel",false)
		warden.ink.set_shader_parameter("drawings",portrait)
		warden.ink.set_shader_parameter("cell",Vector4(0.,0.,1.,1.))
		warden.ink.set_shader_parameter("frame_ratio",float(portrait.get_width())/portrait.get_height())
	render(0.)

func measure()->void:
	# In canvas_items mode the game uses logical coordinates. Apply the
	# window stretch as well as any scaling of the parent controls.
	var ratio:=(get_viewport_transform()*get_global_transform()).get_scale().abs()
	var extent:=(size*ratio).round().max(Vector2(16,9))
	if pixel:extent=(extent*minf(1.,450./extent.y)).round()
	if viewport.size!=Vector2i(extent):viewport.size=Vector2i(extent)

func puppet(id:String):
	var key:=Cast.resolve(id)
	var hero:=Players.TONES.has(key)
	var who=Walker.new(key,pixel_paper()) if hero else Cast.build(id)
	model.add_child(who)
	if not hero:
		who.ink.shader=Paper
		who.ink.set_shader_parameter("pixel",pixel)
		who.ink.set_shader_parameter("drawings",Cast.load_sheet(key))
		who.view_index=-1
		who.select_cel(0)
	var trace:=MeshInstance3D.new()
	trace.name="CastShadow"
	trace.mesh=who.sheet.mesh
	trace.custom_aabb=AABB(Vector3(-2.,-.1,-2.),Vector3(4.,.3,4.))
	trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://battle_shadow.gdshader")
	if hero:shadow.set_shader_parameter("metric",who.metric)
	shadow.render_priority=-6
	trace.material_override=shadow
	who.add_child(trace)
	projections[who]=trace
	who.ground.scale=Vector3(.78,1.,.52)
	who.scale=Vector3.ONE*.818
	# Drive the shared cel animation from travelled distance only while moving.
	who.set_process(false)
	return who

func setup_navigation()->void:
	solids.clear()
	for rect in model.obstacles:solids.append(rect.grow(.202))
	# Navigation and manual motion share the same expanded footprints.
	for x in [-9.3,5.05]:
		solids.append(Rect2(x,-13.,4.25,13.47))
	for x in [-5.97,3.99]:
		solids.append(Rect2(x,.39,1.98,.92))
	for i in range(2,7):
		var lamp:Vector4=SetPiece.LAMPS[i]
		solids.append(Rect2(lamp.x-.35,lamp.z-.35,.70,.70))
	solids.append(Rect2(3.,-10.82,1.9,1.94))
	if not warden_gone:solids.append(Rect2(1.36,-9.24,.82,.74))
	if grids.has(warden_gone):
		nav=grids[warden_gone]
		return
	nav=AStarGrid2D.new()
	nav.region=Rect2i(-46,-63,93,177)
	nav.cell_size=Vector2.ONE*STEP
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for r in solids:
		var lo:=Vector2i((r.position/STEP).floor())
		var hi:=Vector2i((r.end/STEP).ceil())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var id:=Vector2i(x,y)
				if nav.region.has_point(id) and r.has_point(Vector2(id)*STEP):
					nav.set_point_solid(id,true)
	grids[warden_gone]=nav

func clear_point(p:Vector2)->bool:
	if not BOUNDS.has_point(p):return false
	for r in solids:
		if r.has_point(p):return false
	return true

func overlap(r:Rect2,a:Vector2,b:Vector2)->bool:
	var box:=AABB(Vector3(r.position.x,-1.,r.position.y),Vector3(r.size.x,2.,r.size.y))
	return box.intersects_segment(Vector3(a.x,0,a.y),Vector3(b.x,0,b.y))!=null

func traversable(a:Vector2,b:Vector2)->bool:
	if not BOUNDS.has_point(b):return false
	var segment:=Rect2(a,Vector2.ZERO).expand(b)
	for r in solids:
		if r.intersects(segment,true) and (r.has_point(b) or overlap(r,a,b)):return false
	return true

func nearest(p:Vector2,origin:bool,id:="")->Vector2i:
	var cell:=Vector2i((p/STEP).round())
	var bestd:=INF
	var best:=Vector2i(10000,10000)
	for r in (range(0,23) if id=="" else range(3,9)):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if maxi(absi(x),absi(y))!=r:continue
				var q:=cell+Vector2i(x,y)
				if not nav.region.has_point(q) or nav.is_point_solid(q):continue
				var pt:=Vector2(q)*STEP
				if origin and not traversable(p,pt):continue
				var distance:=pt.distance_to(p)+.03*pt.distance_to(at)
				if id!="":
					# Non-solid grid cells have already passed clear_point().
					if not visible_site(id,pt,1.68):continue
					# Stop beside the subject, so neither face covers the other.
					distance=absf(pt.distance_to(p)-1.3)+.28*absf(pt.y-p.y)+.2*pt.distance_to(at)
				if distance<bestd:
					bestd=distance
					best=q
		if bestd<INF and id=="":return best
	return best

func go_to(goal:Vector2,id:="")->bool:
	if blocked or battle_mode or (survey_only and id!=""):return false
	steps.clear()
	aimed=""
	if id!="":
		if not SITES.has(id) or (id=="warden" and warden_gone):return false
		goal=SITES[id]
	var end:=nearest(goal.clamp(BOUNDS.position,BOUNDS.end),false,id)
	var origin:=nearest(at,true)
	if not nav.region.has_point(end) or not nav.region.has_point(origin):return false
	if id=="" and goal.distance_squared_to(at)<.0025:return true
	if id=="" and traversable(at,goal):
		steps.append(goal)
		return true
	var raw:=nav.get_point_path(origin,end)
	if raw.is_empty():return false
	var anchor:=at
	for i in range(1,raw.size()):
		if not traversable(anchor,raw[i]):
			anchor=raw[i-1]
			steps.append(anchor)
	steps.append(raw[-1])
	if id=="" and traversable(raw[-1],goal) and not raw[-1].is_equal_approx(goal):steps.append(goal)
	aimed=id
	return true

func visible_site(id:String,p:Vector2,max_dist:float)->bool:
	if survey_only or not SITES.has(id) or (id=="warden" and warden_gone):return false
	var target:Vector2=SITES[id]
	if (p.y<0.)!=(target.y<0.) or p.distance_to(target)>max_dist:return false
	if id=="exit" and p.y<20.85:return false
	for r in model.obstacles:
		if r.has_point(target):continue
		if overlap(r,p,target):return false
	return true

func can_reach(id:String,p:Vector2)->bool:
	return visible_site(id,p,1.68) and clear_point(p)

func point_of_interest()->String:
	if survey_only:return ""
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
	if blocked or battle_mode or survey_only or not can_reach(id,at):return
	steps.clear()
	aimed=""
	var face:Vector2=SITES[id]-at
	if face.length_squared()>.01:direction=atan2(face.x,face.y)
	investigated.emit(id)

func _input(e:InputEvent)->void:
	if battle_mode or blocked or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and not e.echo:
		if not survey_only and e.is_action_pressed("journey_interact"):
			get_viewport().set_input_as_handled()
			inspect(point_of_interest())
		elif preview_angles and (e.keycode==KEY_Q or e.keycode==KEY_R):
			heading=wrapf(heading+(-PI*.25 if e.keycode==KEY_Q else PI*.25),-PI,PI)
			get_viewport().set_input_as_handled()

func _gui_input(e:InputEvent)->void:
	if battle_mode or blocked or not e is InputEventMouseButton or not e.pressed:return
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:zoom=minf(1.43,zoom*1.113)
		MOUSE_BUTTON_WHEEL_DOWN:zoom=maxf(.74,zoom/1.113)
		MOUSE_BUTTON_LEFT:
			accept_event()
			var id:=marker_at(e.position)
			if not id.is_empty():
				if can_reach(id,at):inspect(id)
				else:go_to(SITES[id],id)
				return
			var target:=ground_at(e.position)
			if target.is_finite():go_to(target)
		_:return
	accept_event()

func ground_at(local:Vector2)->Vector2:
	var pt:Vector2=local/size*Vector2(viewport.size)
	var start:=camera.project_ray_origin(pt)
	var ray:=camera.project_ray_normal(pt)
	if ray.y>=-.01:return Vector2.INF
	# Intersect the seven treads and the raised nave in front-to-back order.
	for h:float in [1.1025,1.006,.89,.84,.72,.60,.48,.36,.24,.12,0.]:
		var home:=start+ray*((h-start.y)/ray.y)
		var tile:=Vector2(home.x,home.z)
		if to_world(tile).y>=h+.0239:return tile
	return Vector2.INF

func marker_at(pos:Vector2)->String:
	var id:=""
	var best:=INF
	for key in markers:
		var area:Rect2=markers[key]
		if not area.has_point(pos) or not visible_site(key,at,9.74):continue
		var d:=area.get_center().distance_squared_to(pos)
		if d<best:
			id=key
			best=d
	return id

static func to_world(p:Vector2)->Vector3:
	var h:=0.
	if p.y<.021:
		h=SetPiece.Sill
		if absf(p.x)<1.219 and p.y<-.048:h+=.05
		if absf(p.x)<2.705 and p.y< -10.87:h=SetPiece.Sill+.166
		if absf(p.x)<2.12 and p.y< -11.18:h=SetPiece.Sill+.2625
	elif absf(p.x)<2.214 and p.y<2.273:h=.12*clampf(7.-floorf((p.y-.04)/.317),0.,7.)
	return Vector3(p.x,h+.024,p.y)

func walk(delta:float)->void:
	if battle_mode or blocked:return
	var axis:=Input.get_axis("journey_walk_left","journey_walk_right")
	var depth:=int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))
	var intent:=Vector2(axis,depth).normalized().rotated(angle)
	var speed:=SPEED*(1.64 if Input.is_key_pressed(KEY_SHIFT) else 1.)
	move_party(intent,speed*delta)

func move_party(intent:Vector2,budget:float)->void:
	if trail.points.is_empty() or not at.is_equal_approx(trail.points[-1]):
		trail.reset(PackedVector2Array([at]))
	if intent!=Vector2.ZERO:
		steps.clear()
		aimed=""
	while budget>.000001 and (intent!=Vector2.ZERO or not steps.is_empty()):
		var stride:=minf(.08,budget)
		var p:=at+stride*intent
		if intent==Vector2.ZERO:
			p=at.move_toward(steps[0],stride)
			stride=at.distance_to(p)
			if p.is_equal_approx(steps[0]):steps.remove_at(0)
		budget-=stride
		if not traversable(at,p):
			if intent==Vector2.ZERO:
				steps.clear()
				aimed=""
				break
			if p.x!=at.x and traversable(at,Vector2(p.x,at.y)):p.y=at.y
			elif p.y!=at.y and traversable(at,Vector2(at.x,p.y)):p.x=at.x
			else:break
		if p.distance_squared_to(at)>.0000001:direction=atan2(p.x-at.x,p.y-at.y)
		at=p
		trail.record(at)
	inside=at.y<0.
	if steps.is_empty() and aimed!="":
		var id:=aimed
		aimed=""
		inspect(id)
		
func _process(delta:float)->void:
	if not is_instance_valid(model):return
	if not battle_mode and not is_visible_in_tree():return
	var dt:=minf(.1,delta)
	if not battle_mode:
		if not blocked:walk(dt)
		if not is_inside_tree():return
		angle=lerp_angle(angle,heading,1.-exp(-16.*dt))
		inside=at.y<0.
		pan=move_toward(pan,1. if inside else 0.,dt*1.55)
	render(dt)

func lamp_level(p:Vector3)->float:
	var lit:=.0
	for i in SetPiece.LAMPS:
		lit=maxf(lit,1.-smoothstep(.44,3.01,p.distance_to(Vector3(i.x,i.y-.8,i.z))))
	return lit

func relight(who)->void:
	var trace:MeshInstance3D=projections[who]
	trace.rotation.y=angle-who.rotation.y
	trace.visible=who.position.z<-.07 or who.position.z>2.3
	var mat:ShaderMaterial=trace.material_override
	var ink:ShaderMaterial=who.ink
	var cell:Vector4=ink.get_shader_parameter("cell")
	var tex:Texture2D=ink.get_shader_parameter("drawings")
	mat.set_shader_parameter("rect",cell)
	mat.set_shader_parameter("aspect",tex.get_size().aspect()*cell.z/maxf(.0001,cell.w))
	mat.set_shader_parameter("flip",ink.get_shader_parameter("mirror")==true)
	mat.set_shader_parameter("drawing",tex)
	mat.set_shader_parameter("bank",.2*sin(who.position.x*.74))
	ink.set_shader_parameter("clock",frame)
	ink.set_shader_parameter("indoor",pan)

func place_companion(who,p:Vector2,delta:float)->void:
	var foot:=to_world(p)
	var step:Vector3=foot-who.position
	var distance:=Vector2(step.x,step.z).length()
	var walking:=distance>.00001 and distance<1. and not blocked
	who.position=foot
	if who==actor:who.rotation.y=direction
	elif walking:who.rotation.y=atan2(step.x,step.z)
	who.set_meta("walking",walking)
	who.ink.set_shader_parameter("glow",lamp_level(foot))
	if who is Walker:who.stride(camera,distance if walking else 0.)
	else:who._process(distance/SPEED if walking else delta)
	relight(who)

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
	focus_height=lerpf(focus_height,focus.y,1.-exp(-15.*delta))
	var opening:=smoothstep(13.,19.85,at.y)
	var pitch:=lerpf(lerpf(.386,.226,opening),.475,pan)
	var axis:=Vector3(-sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))
	var anchor:=Vector3(at.x,focus_height+lerpf(1.65+.78*opening,1.33,pan),at.y)
	if not preview_angles:
		# Let the party walk across the nave rather than drag its walls with them.
		anchor.x=lerpf(at.x,at.x*.55,pan)
		anchor.z=lerpf(at.y,maxf(at.y,-8.8),pan)
	var dist:=lerpf(12.23,8.19,pan)/zoom
	camera.fov=lerpf(49.,48.5,pan)
	camera.position=anchor+dist*axis
	camera.look_at(anchor)
	place_companion(actor,at,delta)
	warden.visible=not warden_gone
	warden.ink.set_shader_parameter("mirror",at.x<SITES.warden.x)
	warden.ink.set_shader_parameter("bank",.015*sin(frame*1.85))
	warden.ink.set_shader_parameter("glow",lamp_level(warden.position))
	relight(warden)
	for i in friends.size():
		var gap:=Trail.GAP*(i+1)
		friends[i].visible=trail.lengths[-1]-trail.lengths[0]>=gap-.0001
		if friends[i].visible:place_companion(friends[i],trail.behind(gap),delta)
	nearby=point_of_interest()
	model.tick(delta,camera,focus+Vector3.UP*.781,inside,cellar_open,aspect)
	arrange_markers()
	queue_redraw()
	
func arrange_markers()->void:
	markers.clear()
	spots.clear()
	if battle_mode or survey_only or blocked or size.x<=16. or size.y<=16.:return
	for id in SITES:
		var p:Vector2=SITES[id]
		if not visible_site(id,at,9.74):continue
		var v:=to_world(p)
		v.y+=float({"warden":2.93,"grave":1.97,"exit":2.68,"altar":1.83}.get(id,1.17))
		if camera.is_position_behind(v):continue
		var spot:=camera.unproject_position(v)/Vector2(viewport.size)*size
		if not Rect2(Vector2.ZERO,size).grow(-8.).has_point(spot):continue
		spots[id]=spot
		markers[id]=Rect2(spot-Vector2(23,21),Vector2(46,42))

func caption_box(id:String,width:float)->Rect2:
	var q:Vector2=spots[id]
	var head:=camera.unproject_position(actor.position+camera.global_basis.y*1.64)/Vector2(viewport.size)*size
	var portrait:=Rect2(head-Vector2(36,6),Vector2(72,64))
	# A name above one coffin can cover the next one up the aisle.
	var box:=Rect2(Vector2.ZERO,Vector2(width,32.))
	for corner in [q-Vector2(width*.5,44),q-Vector2(width+14,16),q+Vector2(14,-16),
		Vector2(q.x-width*.5,minf(head.y-42.,q.y-44.))]:
		box.position=corner.clamp(Vector2.ZERO,(size-box.size).max(Vector2.ZERO))
		if box.intersects(portrait):continue
		var clear:=true
		for marker in spots:
			if box.grow(9.).has_point(spots[marker]):
				clear=false
				break
		if clear:break
	return box

func _draw()->void:
	if not viewport:return
	draw_texture_rect(room_texture(),Rect2(Vector2.ZERO,size),false)
	if battle_mode or survey_only or blocked:return
	var selected_id:=marker_at(get_local_mouse_position())
	const COLORS:={"coffin_0":"ffce7f","coffin_1":"9acbff","coffin_2":"fa777d"}
	if selected_id.is_empty():selected_id=aimed if aimed!="" else nearby
	for id in spots:
		var spot:Vector2=spots[id]
		var color:=Color(COLORS.get(id,"efd4a9"))
		var selected:bool=id==selected_id
		var radius:=5. if not selected else 6.9
		var q:=spot+Vector2(0,1.77*sin(2.91*frame+SITES[id].x))
		var corners:=PackedVector2Array([q+Vector2.UP*radius,q+Vector2.RIGHT*radius*.67,q+Vector2.DOWN*radius,q+Vector2.LEFT*radius*.67])
		draw_colored_polygon(corners,color)
		corners.append(corners[0])
		draw_polyline(corners,Color("211824"),1.41,true)
		if not selected:continue
		var title:String=prefs.t(NAMES[id],EN[id])
		if id==nearby:title="["+prefs.key_text("interact")+"]  "+title
		var font:=get_theme_default_font()
		var width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+22.
		var box:=caption_box(id,width)
		draw_rect(box,Color("180f1dde"))
		draw_line(box.position,box.position+Vector2.RIGHT*width,color,1.)
		draw_string(font,box.position+Vector2(0,22),title,HORIZONTAL_ALIGNMENT_CENTER,width,17,color)
