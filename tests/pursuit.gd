extends SceneTree
const Area=preload("res://future/atlas_world.gd")
const B=preload("res://core/burial.gd")
var fails:=0
var count:=0
var caught:=0
func check(ok:bool,msg:String)->void:
	count+=1
	if not ok:
		fails+=1
		push_error(msg)
func level(spawn:Vector2)->Control:
	var w=Area.new()
	w.yard=B.new(10)
	w.place=B.REGION
	w.spawn=spawn
	w.stops=w.yard.visible_sites()
	w.size=Vector2(1280,720)
	w.pursued.connect(func():caught+=1)
	root.add_child(w)
	return w
func sprint(w,goal:Vector2)->void:
	w.path=w.paths.route(w.at,goal)
	for tick in 850:
		if w.path.is_empty() or w.silence.captured:return
		w.move(Vector2.ZERO,.05,true)
func run_tests()->void:
	var w=level(Vector2(0,-13))
	var q=w.silence
	for t in 157:w.move(Vector2.ZERO,.05,true)
	check(q.noise==0,"stationary shift")
	for t in 60:w.move(Vector2.DOWN,.05,true)
	check(q.noise>=2.7 and q.hunter==null,"early warning")
	for t in 44:w.move(Vector2.ZERO,.05,false)
	check(q.noise==0,"rest")
	sprint(w,Vector2(0,-13))
	sprint(w,Vector2(0,11))
	check(is_instance_valid(q.hunter),"chase actually emitted")
	for t in 82:w.move(Vector2.ZERO,.05,false)
	check(q.captured and caught==1,"single catch")
	w.free()
	w=level(Vector2(0,-13))
	q=w.silence
	sprint(w,Vector2(0,16))
	sprint(w,Vector2(-20,1))
	check(is_instance_valid(q.hunter),"chaser spawned before sprinting away")
	sprint(w,Vector2(-20,-14))
	check(not q.captured and not q.hunter and q.noise<4.,"outrun along western trail")
	w.free()
	w=level(Vector2(0,-13))
	q=w.silence
	sprint(w,Vector2(0,16))
	sprint(w,w.targets.coffin)
	check(is_instance_valid(q.hunter) and w.close_to("coffin"),"near coffin while chased")
	check(not q.allow("box_0"),"no chest escape")
	w.arrive("coffin")
	check(not q.hunter and not q.captured,"hide in coffin")
	w.yard.dreaming=false
	sprint(w,Vector2(-19,-14))
	sprint(w,Vector2(19,-12))
	check(not q.hunter and q.noise==0.,"no return after kill")
	w.free()
	print("Pursuit ",count," checks ",fails," failures")
	quit(1 if fails else 0)
func _initialize()->void:run_tests.call_deferred()
