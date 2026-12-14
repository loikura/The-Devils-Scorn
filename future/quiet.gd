extends RefCounted
const Folk=preload("res://future/mourners.gd")
var noise:=0.
var hunter:Sprite3D
var location:Vector2
var path:=PackedVector2Array()
var refresh:=0.
var relief:=0.
var message:=""
var linger:=0.
var captured:=false

func warn(note:String,duration:=1.6)->void:
	message=note
	linger=duration

func hush()->void:
	if is_instance_valid(hunter):hunter.queue_free()
	hunter=null
	noise=0.
	relief=0.
	refresh=0.
	path.clear()
	warn("啼哭声远了。")

func tick(w,dt:float,running:bool)->void:
	if captured or not w.yard.dreaming:return
	linger-=dt
	if not hunter:
		var last:=noise
		noise=clampf(noise+dt*(1. if running else -2.),0.,6.)
		if last<2.7 and noise>=2.7:warn("脚步惊动了什么……")
		if last<4.6 and noise>=4.6:
			warn("哭声越来越近。放慢脚步。")
			if w.has_node("/root/Preferences"):w.get_node("/root/Preferences").preview("SFX","lament")
		if noise<6.:return
		location=w.trail.behind(3.95)
		if location.distance_squared_to(w.at)<8.:
			for v:Vector2 in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP]:
				var spot:Vector2=w.paths.nearest(w.at+v*4.)
				if spot.distance_squared_to(w.at)>9.:
					location=spot
					break
		hunter=w.figure(Folk.idle("baby",0.),1.39/Folk.height("baby"))
		w.put(hunter,location)
		warn("死寂宝宝醒了！跑远、进屋或躲进空棺。",3.5)
	refresh-=dt
	if refresh<=0.:
		path=w.paths.route(location,w.at)
		refresh=.20
	var stride:=dt*4.85
	while stride>.00001 and not path.is_empty():
		var p:=location.move_toward(path[0],stride)
		if not w.paths.clear(location,p):
			path.clear()
			break
		stride-=location.distance_to(p)
		location=p
		if p==path[0]:path.remove_at(0)
	hunter.texture=Folk.idle("baby",w.clock*1.6)
	w.put(hunter,location)
	hunter.position.y+=.07+.06*cos(w.clock*10.)
	var gap:=location.distance_squared_to(w.at)
	relief=relief+dt if gap>81. else 0.
	if relief>.44:
		hush()
	elif gap<.75 and w.paths.clear(location,w.at):
		captured=true
		w.path.clear()
		w.waypoint=""
		w.pursued.emit()

func allow(id:String)->bool:
	if captured:return false
	if not hunter:return true
	if id in ["coffin","flat","enter_chapel"]:
		hush()
		return true
	warn("先甩开它，或去小屋东边找空棺。")
	return false

func draw(w)->void:
	if captured or (linger<=0. and not hunter):return
	var text:=message if linger>0. else "死寂宝宝在追你"
	var f:Font=w.get_theme_default_font()
	var width:=f.get_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,-1,19).x+44.
	var p:=Vector2((w.size.x-width)*.5,42)
	w.draw_rect(Rect2(p,Vector2(width,39)),Color("211325ed"))
	w.draw_rect(Rect2(p,Vector2(width*noise/6.,2)),Color("e35d59"))
	w.draw_string(f,p+Vector2(0,27),text,HORIZONTAL_ALIGNMENT_CENTER,width,19,Color("ffdbb2"))
	if hunter:
		var point:Vector2=w.pin_of(location,1.71).clamp(Vector2(18,18),w.size-Vector2(18,18))
		w.draw_arc(point,6.,0.,TAU,16,Color("fb7a74"),2.)
