extends SceneTree
const Cast=preload("res://future/mourners.gd")
var checks:=0
var errors:=0
func check(ok:bool,caption:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error(caption)
func _initialize()->void:
	var out:=OS.get_environment("MOURNERS_CAPTURE")
	var sheet:=Image.create(85*5,85*2,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("282535"))
	var loops:=Image.create(85*12,85*10,false,Image.FORMAT_RGBA8)
	loops.fill(Color("282535"))
	var sizes:=[]
	for index in Cast.IDS.size():
		var id:String=Cast.IDS[index]
		var period:float=Cast.BEATS[index]*.2
		var before:=Time.get_ticks_usec()
		var h:=Cast.height(id)
		var hashes:={}
		check(h>.33 and h<.99,"height "+id)
		var boots:Array=[]
		var times:Array=[]
		for j in 12:
			var seconds:float=period*(j+.25)/12.
			var start:=Time.get_ticks_usec()
			var tex:=Cast.idle(id,seconds)
			times.append(Time.get_ticks_usec()-start)
			var im:=tex.get_image()
			var box:=im.get_used_rect()
			check(im.get_size()==Vector2i.ONE*256,"resolution "+id)
			check(box.position.x>1 and box.position.y>0 and box.end.x<255 and box.end.y==256,id+" stance "+str(box))
			check(Cast.idle(id,seconds+period)==tex,id+" seamless")
			hashes[hash(im.get_data())]=true
			im.resize(85,85,Image.INTERPOLATE_NEAREST)
			if j==0:
				for x in 85:
					if im.get_pixel(x,84).a>.5:boots.append(x)
			for x in boots:check(im.get_pixel(x,84).a>.5,id+" foot "+str(x))
			if not out.is_empty():
				if j==1:sheet.blend_rect(im,Rect2i(0,0,85,85),Vector2i(index%5,index/5)*85)
				loops.blend_rect(im,Rect2i(0,0,85,85),Vector2i(j,index)*85)
		check(hashes.size()>=6,id+" motion")
		times.sort()
		print(id," height=",h," distinct=",hashes.size()," build us p50=",times[6]," max=",times[11]," total ",Time.get_ticks_usec()-before)
	if not out.is_empty():
		sheet.save_png(out.path_join("native.png"))
		sheet.resize(85*5*4,85*2*4,Image.INTERPOLATE_NEAREST)
		sheet.save_png(out.path_join("cast.png"))
		loops.save_png(out.path_join("loops.png"))
	print("Mourners ",checks," checks, ",errors," failures.")
	quit(1 if errors else 0)
