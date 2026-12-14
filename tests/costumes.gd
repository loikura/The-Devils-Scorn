extends SceneTree
# Compare the actual portrait crops with gameplay poses, and verify the
# expanded-frame budget after visiting every hero in both directions.
const Player=preload("res://future/pixel_cast.gd")
const Picker=preload("res://origin_select.gd")
func _initialize()->void:
	var gallery:=Image.create(1920,720,false,Image.FORMAT_RGBA8)
	gallery.fill(Color("12111c"))
	for i in 8:
		var id:String=Picker.FACES.keys()[i]
		var focus:Vector3=Picker.FACES[id]
		var full:=Image.new()
		if full.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/soft/origin_"+id+".png"))!=OK:
			quit(1)
			return
		var dim:=full.get_size()
		var center:=Vector2i(Vector2(dim)*Vector2(focus.x,focus.y))
		var height:=int(dim.y*minf(focus.z*1.22,.86))
		var area:=Vector2i(int(height*.635),height)
		var corner:Vector2i=(center-area/2).clamp(Vector2i.ZERO,dim-area)
		var bust:=full.get_region(Rect2i(corner,area))
		bust.convert(Image.FORMAT_RGBA8)
		bust.resize(194,316,Image.INTERPOLATE_LANCZOS)
		var base:=Vector2i(i%4*480+6,i/4*360+9)
		gallery.fill_rect(Rect2i(base,Vector2i(468,341)),Color("262333"))
		gallery.blit_rect(bust,Rect2i(Vector2i.ZERO,bust.get_size()),base+Vector2i(8,12))
		gallery.fill_rect(Rect2i(base+Vector2i(210,293),Vector2i(252,2)),Color("7b6264"))
		for j in 2:
			var image:=Player.idle(id,j*2,0.).get_image()
			gallery.blend_rect(image,Rect2i(53,0,150,256),base+Vector2i(199+j*123,37))
	var out:=OS.get_environment("VIGIL_PROOF")
	if out!="" and gallery.save_png(out.path_join("costumes.png"))!=OK:
		quit(1)
		return
	var before=Player.frame("scavenger",0,0).get_image().get_data()
	for id in Player.TONES:
		for face in 4:
			for tick in 20:Player.atlas(id,face,tick>=12,tick%12)
	var restored=Player.frame("scavenger",0,0).get_image().get_data()
	var valid:=Player.cache.size()<=Player.FRAME_LIMIT and before==restored
	print("Expanded frame cache ",Player.cache.size()," / ",Player.FRAME_LIMIT," identical after eviction ",valid)
	quit(0 if valid else 1)
