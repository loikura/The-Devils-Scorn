extends SceneTree
const Walk=preload("res://chapel_walk.gd")
var shot:="" 
var failures:=0
func _initialize():
	call_deferred("start")
func expect(ok:bool,msg:String):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func snap(id:String):
	for f in 5:await process_frame
	if shot!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shot+"/"+id+".png")
func start():
	shot=OS.get_environment("CHAPEL_GEOMETRY")
	for pixel in [false,true]:
		var w=Walk.new()
		w.party=["sheriff","patient","thief"]
		w.pixel=pixel
		w.size=Vector2(1280,720)
		root.add_child(w)
		var key:="B" if pixel else "A"
		await snap(key+"entrance")
		for point in [Vector2(-3.68,10.17),Vector2(-1.,4.11),Vector2(0.,-2.),Vector2(0.,-7.),Vector2(-2.66,-9.89)]:
			w.at=point
			w.pan=1. if w.at.y<0 else 0.
			w.model.cut=w.pan
			await snap(key+str(point.y))
		w.at=Vector2(0.,-5.)
		for turn in 8:
			w.angle=turn*.25*PI
			w.heading=w.angle
			await snap(key+"indoors"+str(turn))
			expect(w.actor.position.is_equal_approx(w.to_world(w.at)),"Foot anchor "+str(turn))
		w.at=Vector2(0.,21.4)
		for id in ["grave","warden","coffin_0","coffin_1","coffin_2","cellar","altar","exit"]:
			var possible:bool=w.go_to(w.SITES[id],id)
			expect(possible,"routing "+id)
			for i in 400:
				w.walk(.04)
				expect(w.clear_point(w.at),"clipping at "+str(w.at))
				if w.steps.is_empty():break
			print(id," arrival ",w.at," interaction ",w.point_of_interest())
			expect(w.point_of_interest()==id,"interaction "+id)
		w.queue_free()
		await process_frame
		var arena=Walk.new()
		arena.pixel=pixel
		arena.battle_mode=true
		arena.size=Vector2(1280,556)
		root.add_child(arena)
		await snap(key+"arena")
		arena.queue_free()
		await process_frame
	print(failures," failures")
	quit(failures)
