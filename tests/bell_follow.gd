extends SceneTree
const Walk=preload("res://chapel_walk.gd")
var checks:=0
var failures:=0
var visits:Array[String]=[]

func _initialize()->void:
	call_deferred("start")

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<12:push_error(label)

func key(code:Key,down:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func click(w,point:Vector2,button:=MOUSE_BUTTON_LEFT)->void:
	var event:=InputEventMouseButton.new()
	event.position=point
	event.button_index=button
	event.pressed=true
	w._gui_input(event)

func settle(w)->void:
	for tick in 500:
		w._process(.04)
		if w.steps.is_empty():break
	check(w.steps.is_empty(),"route timeout")

func test_spacing(w)->void:
	# The south edge of the cemetery is an uninterrupted east-west path.
	for fps in [30,45,60,75,90,120,144,165,240]:
		w.at=Vector2(-6.,22.15)
		var dt:float=1./fps
		var peak:=0.
		var gap_error:=0.
		var pauses:=0
		for t in 3*fps:
			var old:Vector2=w.at
			var tail:Vector3=w.friends[1].position
			w.move_party(Vector2.RIGHT,dt*w.SPEED)
			w.render(dt)
			if t<fps+1:continue
			var step:=old.distance_to(w.at)
			var travel:=tail.distance_to(w.friends[1].position)
			if travel<.0001:pauses+=1
			peak=maxf(peak,travel/step)
			for i in 2:
				var gap:float=w.actor.position.distance_to(w.friends[i].position)
				gap_error=maxf(gap_error,absf(gap-w.Trail.GAP*(i+1)))
		check(gap_error<.0003,"incorrect spacing at "+str(fps))
		check(peak<1.001 and pauses==0,"discontinuous tail at "+str(fps))
		for i in 2:
			check(absf(w.friends[i].rotation.y-PI*.5)<.01,"follower heading")
		w.move_party(Vector2.UP,.1)
		w.render(.025)
		check(absf(absf(w.actor.rotation.y)-PI)<.01 and absf(w.friends[1].rotation.y-PI*.5)<.01,"independent directions at turn")
		w.render(dt)
		check(not w.actor.get_meta("walking") and not w.friends[1].get_meta("walking"),"footstep at rest")
		print("FPS ",fps,": max gap error ",snappedf(gap_error,.00001),", stalls ",pauses,", peak step ratio ",snappedf(peak,.00001))

func test_inputs(w)->void:
	check(w.at==w.START and w.nearby=="","entrance cannot auto-target the exit")
	key(KEY_E,true)
	key(KEY_E,false)
	check(visits.is_empty(),"accidental exit on first interaction")
	check(w.friends[1].visible,"initial party")
	var base:Vector2=w.at
	key(KEY_W,true)
	w._process(.1)
	var first:Vector2=w.at
	key(KEY_SHIFT,true)
	w._process(.1)
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	check(first.y<base.y and is_equal_approx(base.x,first.x),"W goes forward")
	check(w.at.distance_to(first)>first.distance_to(base)*1.6,"sprint")
	key(KEY_D,true)
	w._process(.1)
	key(KEY_D,false)
	check(w.at.x>base.x,"D strafes right")
	key(KEY_Q,true)
	key(KEY_Q,false)
	check(w.heading==0.,"fixed heading")
	w.preview_angles=true
	key(KEY_R,true)
	key(KEY_R,false)
	check(is_equal_approx(w.heading,PI*.25),"inspection heading")
	w.heading=0.
	w.preview_angles=false
	click(w,Vector2.ZERO,MOUSE_BUTTON_WHEEL_UP)
	check(w.zoom>1.,"zoom in")
	click(w,Vector2.ZERO,MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(w.zoom,1.),"zoom out")
	var dest:=Vector2(-1.,17.88)
	var p:=Vector3(dest.x,0,dest.y)
	var point:Vector2=w.camera.unproject_position(p)*w.size/Vector2(w.viewport.size)
	check(w.ground_at(point).distance_to(dest)<.01,"projected floor point")
	click(w,point)
	settle(w)
	check(w.at.distance_to(dest)<.01,"click walks to floor target")
	var saved:Vector2=w.at
	w.set_blocked(true)
	click(w,point+Vector2.RIGHT*150.)
	key(KEY_A,true)
	w._process(.1)
	key(KEY_A,false)
	w.set_blocked(false)
	w._process(.1)
	check(w.at==saved and w.steps.is_empty(),"blocked input must not queue movement")
	check(not w.visible_site("coffin_0",Vector2(0.,.05),9.74),"outside player cannot see indoor marker")
	check(not w.visible_site("warden",Vector2(3.,-1.),9.74),"pew between player and warden")
	check(not w.can_reach("coffin_0",Vector2(-3.95,-7.93)),"no inspection inside obstruction")
	check(not w.traversable(Vector2(3.,2.),Vector2(3.,-1.)),"cannot cross facade")
	check(not w.traversable(Vector2(-4.,-6.4),Vector2(-4.,-9.)),"cannot cross a coffin")
	check(not w.clear_point(w.SITES.warden),"warden blocks walking")
	check(not w.clear_point(Vector2(-2.45,5.1)),"street lamp has a footprint")
	check(w.markers.get("exit",Rect2())==Rect2(),"no gate prompt ahead of the player")
	w.at=Vector2(-2.8,11.1)
	w._process(.04)
	check(w.spots.has("grave"),"grave marker visible from path")
	if w.spots.has("grave"):
		var before:=visits.size()
		click(w,w.spots.grave)
		check(w.aimed=="grave" and visits.size()==before,"marker click navigates before investigating")
		settle(w)
		check(visits.size()==before+1 and visits[-1]=="grave","click emits event exactly once in reach")
		click(w,w.spots.grave)
		check(visits.size()==before+2,"second marker click at rest")
	check(w.go_to(w.START),"return to the entrance")
	settle(w)
	for id in ["grave","warden","coffin_0","coffin_1","coffin_2","cellar","altar","exit"]:
		var before:=visits.size()
		check(w.go_to(w.SITES[id],id),"route to "+id)
		var clips:=0
		for tick in 420:
			w._process(.04)
			for who in [w.actor,w.friends[0],w.friends[1]]:
				if not w.clear_point(Vector2(who.position.x,who.position.z)):clips+=1
			if w.steps.is_empty():break
		check(clips==0,"party clips on way to "+id)
		check(visits.size()==before+1 and visits[-1]==id,"arrival event "+id)
		check(w.can_reach(id,w.at),"arrival within range "+id)
		check(w.spots.has(id),"active marker on screen "+id)
		if w.spots.has(id):
			var label:Rect2=w.caption_box(id,136.)
			for spot in w.spots.values():
				check(not label.has_point(spot),"label overlaps another destination near "+id)
		if id=="warden":
			check(w.pan>.99,"zoom in on entering")
			key(KEY_E,true)
			key(KEY_E,false)
			check(visits.size()==before+2 and visits[-1]==id,"local E activation")
		if id=="exit":check(w.pan==0.,"zoom out on leaving")
		if id=="grave":
			var lit:float=w.actor.ink.get_shader_parameter("glow")
			var rear:float=w.friends[1].ink.get_shader_parameter("glow")
			check(absf(lit-rear)>.15,"independent party lighting")

func test_routes(w)->void:
	var random:=RandomNumberGenerator.new()
	random.seed=71303
	for i in 350:
		var start_point:=Vector2(random.randf_range(-9.,9.),random.randf_range(-12.6,22.6))
		if not w.clear_point(start_point):continue
		w.at=start_point
		var id:String=w.SITES.keys()[i%w.SITES.size()]
		check(w.go_to(w.SITES[id],id),"no path from "+str(start_point)+" to "+id)
		var previous:=start_point
		for point in w.steps:
			check(w.traversable(previous,point),"invalid step "+str(previous)+" to "+str(point))
			previous=point
		check(w.can_reach(id,previous),"unreachable "+id+" from "+str(start_point))
	w.steps.clear()
	w.aimed=""

func start()->void:
	var w:=Walk.new()
	w.party=["sheriff","patient","thief"]
	w.size=Vector2(1280,540)
	root.add_child(w)
	w.set_process(false)
	w.investigated.connect(func(id:String):visits.append(id))
	test_inputs(w)
	var other:=Walk.new()
	other.pixel=true
	other.party=w.party.duplicate()
	other.resume_pose=w.save_pose()
	other.size=w.size
	root.add_child(other)
	other.set_process(false)
	check(other.at.is_equal_approx(w.at) and other.friends[1].position.distance_to(w.friends[1].position)<.0001,"palette preserves trail")
	other.warden_gone=true
	check(other.clear_point(other.SITES.warden) and not other.go_to(other.SITES.warden,"warden"),"removed warden no longer blocks movement or accepts interaction")
	test_spacing(other)
	test_routes(w)
	w.free()
	other.free()
	print("bell_follow: ",checks," checks, ",failures," failures")
	quit(failures)
