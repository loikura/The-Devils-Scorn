extends SceneTree
const Cast=preload("res://future/pixel_cast.gd")
const Folk=preload("res://future/mourners.gd")
func _initialize()->void:
	var base:=OS.get_environment("VIGIL_MOTION")
	if base.is_empty():
		quit(1)
		return
	for group in ["caravan","visitors"]:
		var guest:bool=group=="visitors"
		var output:=FileAccess.open(base.path_join(group+".rgba"),FileAccess.WRITE)
		for frame in 48:
			var wide:=5 if guest else 8
			var h:=196
			var image:=Image.create(wide*h,h*2,false,Image.FORMAT_RGBA8)
			image.fill(Color("1c1b2a"))
			for j in wide*2:
				var c:=j%wide
				var line:=int(j/wide)
				var o:=Vector2i(c,line)*h
				var sprite:Texture2D
				if guest:
					var role:String=Folk.IDS[j]
					sprite=Folk.idle(role,(frame/24.+j*.11)*Folk.BEATS[j]*.2)
				else:
					var role:String=Cast.TONES.keys()[c]
					sprite=Cast.idle(role,0,(frame/48.+j*.08)*Cast.PERIOD[role]) if not line else Cast.walk(role,2,frame*.5+c*.5)
				image.fill_rect(Rect2i(o+Vector2i(0,h-19),Vector2i(h,19)),Color("30283a"))
				image.fill_rect(Rect2i(o+Vector2i(32,h-18),Vector2i(h-64,4)),Color("13111f"))
				var pixels:=sprite.get_image()
				pixels.resize(170,170,Image.INTERPOLATE_NEAREST)
				image.blend_rect(pixels,Rect2i(0,0,170,170),o+Vector2i(13,10))
			output.store_buffer(image.get_data())
		output.close()
	print("motion frames complete")
	quit()
