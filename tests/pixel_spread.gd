extends SceneTree
## The route picker shows only the two actual options and does not run their events.
const Spread=preload("res://chapter_spread.gd")
const Places=preload("res://future/places.gd")
const Score=preload("res://night_score.gd")
const Run=preload("res://core/run.gd")
var errors:=0
var selected:=""

func check(valid:bool,message:String)->void:
	if valid: return
	errors+=1
	push_error(message)

func _initialize()->void:
	call_deferred("run")

func check_soundtracks()->void:
	var keys:={}
	var sound:=Score.new()
	root.add_child(sound)
	for place in Places.names():
		check(Score.track_for(place)!="","soundtrack missing "+place)
	for place in Score.TRACK:
		var key:=Score.track_for(place)
		check(not keys.has(key),"repeated chapter stream "+place)
		keys[key]=true
		sound.select(key)
		check(sound.voice and is_equal_approx(sound.voice.stream.get_length(),24.),"24 second loop "+place)
		check(sound.voice and sound.voice.stream.loop_end==384000,"loop boundary "+place)
		sound.pause_music(true)
		check(sound.held and not sound.transition.is_running(),"pause "+place)
		sound.pause_music(false)
		check(not sound.held and sound.transition.is_running(),"resume "+place)
		var active=sound.voice
		sound.select(key)
		check(sound.voice==active,"hold the room through menus")
		await process_frame
		check(sound.get_child_count()<=2,"release older rooms")
	var run_state=Run.new(44,"",true)
	run_state.choose("pick_origin")
	run_state.choose("origin:scavenger")
	for district in Places.C.REGIONS+Places.C.FINALS.keys():
		run_state.begin_chapter(district)
		sound.for_story(run_state)
		check(sound.current==Score.track_for(district),"run stream "+district)
	run_state.stage=Run.Stage.END
	sound.for_story(run_state)
	check(sound.current=="" and not sound.voice,"stop at ending")
	sound.queue_free()

func run()->void:
	var visual:=DisplayServer.get_name()!="headless"
	var folder:=OS.get_environment("BELL_STAGE_SHOTS")
	root.content_scale_size=Vector2i(1280,540)
	if visual:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_position(Vector2i(-8500,-8500))
		DisplayServer.window_set_size(Vector2i(1280,540))
	await check_soundtracks()
	var chapters:Array=Places.C.REGIONS+Places.C.FINALS.keys()
	for pair in range(0,chapters.size(),2):
		var spread:=Spread.new()
		spread.options=chapters.slice(pair,pair+2)
		spread.size=Vector2(1280,540)
		spread.submitted.connect(func(id): selected=id)
		root.add_child(spread)
		await process_frame
		check(spread.glimpses.size()==2,"only two rooms")
		for i in 2:
			var glimpse=spread.glimpses[i]
			check(glimpse.place==chapters[pair+i] and glimpse.stage.has_node("Layout"),"real layout "+chapters[pair+i])
			if chapters[pair+i]=="预葬墓园":
				check(glimpse.material.shader==preload("res://future/necropolis_light.gdshader") and not glimpse.material.get_shader_parameter("reveal"),"cemetery preview without cutout")
			else:check(glimpse.material.shader==preload("res://future/field.gdshader"),"shared lighting")
			check(glimpse.size.x<=376 and glimpse.size.y<=316,"pixel budget")
		if visual:
			for i in 2:
				spread.highlight(i)
				await process_frame
				await RenderingServer.frame_post_draw
				var rect:Rect2=spread.windows[i]
				check(not spread.windows[0].intersects(spread.windows[1]),"separate hit boxes")
				var alternate=spread.glimpses[1-i]
				check(spread.glimpses[i].active and not alternate.active and not alternate.is_processing(),"one active window")
				var frozen:=hash(alternate.get_texture().get_image().get_data())
				await process_frame
				await RenderingServer.frame_post_draw
				check(hash(alternate.get_texture().get_image().get_data())==frozen,"frozen alternate")
				for pressing in [true,false]:
					var click:=InputEventMouseButton.new()
					click.button_index=MOUSE_BUTTON_LEFT
					click.pressed=pressing
					click.position=rect.get_center()
					spread._gui_input(click)
				check(selected=="chapter:"+chapters[pair+i],"submit "+chapters[pair+i])
			if folder!="":
				check(root.get_texture().get_image().save_png(folder.path_join("fork"+str(pair)+".png"))==OK,"save preview")
		spread.queue_free()
		await process_frame
	print("Chapter spread: ",errors," failures across ",chapters.size()," destinations and ",Places.names().size()," score bindings")
	quit(1 if errors else 0)
