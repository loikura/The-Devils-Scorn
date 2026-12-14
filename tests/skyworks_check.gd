extends SceneTree
const Works=preload("res://future/skyworks.gd")
func _initialize()->void:
	call_deferred("run")

func run()->void:
	var group:=[Works.tower(),Works.arcade(),Works.engine()]
	for n in group:
		root.add_child(n)
		var mesh=n.get_child(0).mesh
		print(n.name," ",mesh.get_aabb()," ",mesh.surface_get_array_len(0))
		assert(mesh.get_aabb().size.x>1.)
	var dupe:=Works.tower(28.)
	assert(dupe.get_child(0).mesh==group[0].get_child(0).mesh)
	assert(dupe.scale.x==2.)
	dupe.free()
	group[0]._process(1.)
	group[2]._process(1.)
	assert(group[0].dials[0].rotation.z!=0.)
	assert(group[2].dials[0].rotation.z!=0.)
	if DisplayServer.get_name()!="headless" and OS.has_environment("CLOCK_ART"):
		var cam:=Camera3D.new()
		root.add_child(cam)
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=Vector2i(1180,680)
		root.position=Vector2i(-5500,-5500)
		cam.position=Vector3(2.,8.,34.)
		cam.fov=32.
		cam.look_at(Vector3(0.,5.8,0.))
		cam.current=true
		root.msaa_3d=Viewport.MSAA_4X
		RenderingServer.set_default_clear_color(Color("dddff0"))
		group[0].position.x=-11.
		group[0].rotation.y=.28
		group[1].position=Vector3(1.,2.,-7.)
		group[2].position=Vector3(4.5,0.,.0)
		group[2].rotation.y=-.24
		for i in 4:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("CLOCK_ART"))
	print("Skyworks tests passed")
	quit(0)
