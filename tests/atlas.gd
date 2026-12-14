extends SceneTree
const Places=preload("res://future/places.gd")
const World=preload("res://future/atlas_world.gd")
var failures:=0
var count:=0
var shots:=OS.get_environment("ATLAS_PROOF")
var result:=""
var quick:=OS.has_environment("ATLAS_QUICK")

func check(ok:bool,reason:String)->void:
	count+=1
	if not ok:
		failures+=1
		push_error(reason)

func _initialize()->void:
	run.call_deferred()

func photo(file:String)->void:
	if shots.is_empty():return
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	check(picture.save_png(shots.path_join(file+".png"))==OK,file)
	print(file," ",picture.get_size())

func run()->void:
	if not shots.is_empty():
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=Vector2i(1920,1080)
		root.position=Vector2i(-6000,-6000)
	change_scene_to_file("res://Start.tscn")
	for tick in 8:await process_frame
	var host=current_scene
	if not host or host.name!="Survey":
		push_error("Missing survey")
		quit(1)
		return
	check(host.directory.visible and host.view.survey,"menu")
	await photo("00-directory")
	var test_ids:=Places.names()
	check(test_ids.size()==34,"catalog")
	if quick:test_ids=["明日总装厂","预葬墓园","昨日法庭","无针钟楼","枕下海","第零行","岔路"]
	for place in test_ids:
		host.directory.selected.emit(place)
		await process_frame
		var w=host.view
		check(host.place==place and not host.directory.visible,"visit "+place)
		if place==Places.HALL:
			check(w.survey_only,"hall")
			await photo("hall")
			continue
		check(w.place==place and w.targets.is_empty() and w.survey,"isolation "+place)
		check(w.paths.free_at(w.at) and w.paths.seen.size()>1250,"landing "+place)
		check(w.port.size.x>=mini(1280,root.size.x),"viewport size "+str(w.port.size))
		if place in [Places.SOLAR,"昨日法庭","预葬墓园","无针钟楼","第零行","岔路","枕下海","镜像队伍","天王星·倒悬王庭","赊命酒馆","失页书库","不散场马戏团"]:
			await photo("scene-"+place)
		var before:Vector2=w.at
		w.move(Vector2.UP,.1,true)
		check(before!=w.at,"north from spawn "+place)
		if quick:continue
		for to in [Vector2(-7.,2.),Vector2(6.,-7.),Vector2(0.,-8.)]:
			var destination:Vector2=w.paths.nearest(to)
			w.path=w.paths.route(w.at,destination)
			var guard:=0
			while not w.path.is_empty() and guard<280:
				w.move(Vector2.ZERO,.066,true)
				guard+=1
			check(w.at.distance_to(destination)<.01 and w.paths.free_at(w.at),"path "+place+" "+str(to))
		host.toggle_directory(true)
		check(host.directory.visible and not w.can_process(),"overlay "+place)
	for source in host.LINKS:
		for link in host.LINKS[source]:
			host.visit(source)
			await process_frame
			var here=host.view
			if source==Places.HALL:
				check(here.clear_point(link[0]),"entrance "+source)
				here.at=link[0]
			else:
				var where:=Vector2(link[0])
				check(here.paths.free_at(where) and not here.paths.route(here.at,where).is_empty(),"passage "+source+" / "+link[1])
				here.path=here.paths.route(here.at,where)
				var guard:=0
				while not here.path.is_empty() and guard<250:
					here.move(Vector2.ZERO,.065,true)
					guard+=1
			check(host.destination()==link[1],"prompt "+source+" / "+link[1])
			host.through()
			await process_frame
			check(host.place==link[1],"door to "+link[1])
			if link[1]==Places.HALL:
				check(host.view.inside,"enter hall from front door")
				await photo("enter-hall")
	if quick:
		print("quick ",count," / ",failures)
		quit(failures)
		return
	host.toggle_directory(true)
	for place in Places.C.REGIONS+["岔路"]+Places.C.FINALS.keys():
		var w:=World.new()
		w.place=place
		w.roster=["scavenger","thief","judge"]
		for id in World.ANCHOR:
			if id.begins_with("fork")!=(place=="岔路"):continue
			w.stops[id]=id
		w.size=Vector2(1280,560)
		root.add_child(w)
		w.set_process(false)
		w.entered.connect(func(id):result=id)
		check(w.targets.size()==w.stops.size(),place)
		for id in w.targets:
			result=""
			w.walk_to(id)
			var guard:=0
			while result.is_empty() and not w.path.is_empty() and guard<350:
				w.move(Vector2.ZERO,.057,true)
				guard+=1
			check(result==id and w.close_to(id),"access "+place+" "+id+" at "+str(w.at)+" dest "+str(w.targets[id]))
			for p in w.followers:check(w.paths.free_at(p),"follow "+place+" "+id)
		w.queue_free()
		await process_frame
	print("Atlas checks ",count," / failures ",failures)
	quit(1 if failures else 0)
