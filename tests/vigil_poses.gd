extends SceneTree
const Cast=preload("res://future/pixel_cast.gd")
var rootdir=OS.get_environment("APPDATA")
var bad:=0
func _initialize():
	var sheet:=Image.create(192*9,256*4,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("625767"))
	var grid:=Image.create(192*8,256*9,false,Image.FORMAT_RGBA8)
	grid.fill(Color("392f41"))
	var changes:=0
	var frames:=0
	var clipped:=[]
	var elapsed:=Time.get_ticks_msec()
	for j in 9:
		var id=Cast.TONES.keys()[j]
		for face in 4:
			for tick in 20:
				var motion:bool=tick>11
				var beat:int=tick-12 if motion else tick
				var entry=Cast.walk(id,face,beat*.5) if motion else Cast.idle(id,face,(Cast.KEYS[beat]+.001)*Cast.PERIOD[id])
				var p=entry.get_image()
				var box=p.get_used_rect()
				if p.get_width()!=256 or box.end.y!=256 or box.position.x<3 or box.end.x>252 or box.position.y<3:
					bad+=1
					clipped.append([id,face,tick,box])
				frames+=1
				if face==3:
					p.flip_x()
					var twin=Cast.atlas(id,2,motion,beat).get_image()
					if p.get_region(Rect2i(0,0,256,256)).get_data()!=twin.get_region(Rect2i(0,0,256,256)).get_data():bad+=1
				if tick==0 and face<3:sheet.blend_rect(p,Rect2i(32,0,192,256),Vector2i(j*192,256*(face if face!=1 else 3)))
				if tick==7 and face==0:sheet.blend_rect(p,Rect2i(32,0,192,256),Vector2i(j*192,256))
				if motion and face==2:grid.blend_rect(p,Rect2i(32,0,192,256),Vector2i(beat*192,j*256))
			if face>=2:
				for gesture in range(1,6):
					var pose=Cast.combat(id,face,gesture).get_image()
					var footprint=pose.get_used_rect()
					if footprint.end.y!=256 or footprint.position.y<3 or footprint.position.x<=2 or footprint.end.x>=254:
						bad+=1
						clipped.append([id,face,gesture,footprint])
					if face==3:
						pose.flip_x()
						var peer=Cast.combat(id,2,gesture).get_image()
						if pose.get_region(Rect2i(0,0,256,256)).get_data()!=peer.get_region(Rect2i(0,0,256,256)).get_data():bad+=1
					frames+=1
			if Cast.idle(id,face,.02)==Cast.idle(id,face,Cast.PERIOD[id]*.5):bad+=1
			if Cast.idle(id,face,0.)!=Cast.idle(id,face,Cast.PERIOD[id]):bad+=1
	print("frames ",frames," failures ",bad," clipped ",clipped.slice(0,6),"ms ",Time.get_ticks_msec()-elapsed)
	sheet.save_png(rootdir.path_join("preview.png"))
	grid.resize(1024,1536,Image.INTERPOLATE_NEAREST)
	grid.save_png(rootdir.path_join("walk.png"))
	quit(0 if bad==0 else 1)
