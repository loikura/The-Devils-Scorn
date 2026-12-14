extends SceneTree
## godot --headless --path . --script res://tools/bake_paper.gd
## Add -- --check to verify existing files without writing anything.
const Cast=preload("res://future/pixel_cast.gd")
const Folk=preload("res://future/mourners.gd")
const ROOT:=Cast.Paper.ROOT
var total:=0
var draw_us:=0
var unpack_us:=0

func _initialize()->void:
	var check:=OS.get_cmdline_user_args().has("--check")
	if not check and DirAccess.make_dir_recursive_absolute(ROOT)!=OK:
		push_error("Cannot create "+ROOT)
		quit(1)
		return
	var index:={}
	for group in ["heroes","guests"]:
		var hero:bool=group=="heroes"
		var sheets:=Cast.sheets if hero else Folk.sheets
		var roles:={}
		var source:=Cast.Paper.fingerprint(Cast.SOURCES if hero else Folk.SOURCES)
		for id in (Cast.TONES.keys() if hero else Folk.IDS):
			var frames:Array[Image]=[]
			var bounds:=Rect2i()
			var start:=Time.get_ticks_usec()
			for i in (90 if hero else 12):
				var image:Image
				if hero and i>=80:
					image=Cast.Ink.new().build(id,Cast.TONES[id],2+(i-80)/5,false,0,1+i%5)
				elif hero:
					var tick:=i%20
					image=Cast.Ink.new().build(id,Cast.TONES[id],i/20,tick>=12,tick%12)
				else:
					image=Folk.new().illustrate(id,i)
				frames.append(image)
			draw_us+=Time.get_ticks_usec()-start
			if not check:
				for image in frames:
					var used:=image.get_used_rect()
					if used.has_area():bounds=bounds.merge(used) if bounds.has_area() else used
				var info:=pack_role(id,frames,bounds,10 if hero else 4)
				if info.is_empty():
					push_error("Cannot bake "+id)
					quit(1)
					return
				roles[id]=info
				sheets.entries[id]=info
			for i in frames.size():
				start=Time.get_ticks_usec()
				var restored:=sheets.unpack(id,i)
				unpack_us+=Time.get_ticks_usec()-start
				if restored==null or restored.get_data()!=frames[i].get_data():
					push_error("Missing, stale or different pixels for %s frame %d"%[id,i])
					quit(1)
					return
				if check and playback(id,i,hero).get_data()!=frames[i].get_data():
					push_error("Unexpected playback for %s frame %d"%[id,i])
					quit(1)
					return
				total+=1
			Cast.cache.clear()
			Folk.frames.clear()
			var sheet:Image=sheets.images[id]
			print(id," ",sheet.get_size()," x",sheets.entries[id].scale," verified")
		index[group]={"source":source,"roles":roles}
	if check and not check_fallbacks():
		push_error("Fallback check failed")
		quit(1)
		return
	if not check:
		var file:=FileAccess.open(ROOT+"index.json",FileAccess.WRITE)
		if file==null:
			push_error("Cannot write paper index")
			quit(1)
			return
		file.store_line(JSON.stringify(index,"\t"))
		file.close()
	print(total," identical RGBA frames. Draw ",draw_us/1000.," ms, unpack ",unpack_us/1000.," ms including first reads.")
	quit(0)

func playback(id:String,i:int,hero:bool)->Image:
	if not hero:return Folk.idle(id,(i+.5)*Folk.BEATS[Folk.IDS.find(id)]/60.).get_image()
	if i>=80:return Cast.combat(id,2+(i-80)/5,1+i%5).get_image()
	var tick:=i%20
	if tick>=12:return Cast.walk(id,i/20,(tick-12)*.5).get_image()
	return Cast.idle(id,i/20,(Cast.KEYS[tick]+.001)*Cast.PERIOD[id]).get_image()

func check_fallbacks()->bool:
	# Simulate stale source, a missing file and a bad checksum in memory.
	Cast.sheets=Cast.Paper.new("heroes",Folk.SOURCES)
	if not Cast.sheets.entries.is_empty():return false
	var role:="scavenger"
	var raw:=Cast.Ink.new().build(role,Cast.TONES[role],2,true,3)
	if playback(role,55,true).get_data()!=raw.get_data():return false
	var guest:="bride"
	Folk.sheets.images.clear()
	Folk.sheets.entries["__missing"]=Folk.sheets.entries[guest]
	if Folk.sheets.unpack("__missing",0)!=null:return false
	Folk.sheets.entries[guest].checksum=-1
	return playback(guest,3,false).get_data()==Folk.new().illustrate(guest,3).get_data() and Folk.sheets.images.is_empty()

func pack_role(id:String,frames:Array[Image],bounds:Rect2i,columns:int)->Dictionary:
	# Find the coarsest exact grid. The union preserves a common anchor even
	# when the character sways, blinks or changes direction.
	if not bounds.has_area():return {}
	for scale in range(mini(bounds.size.x,bounds.size.y),0,-1):
		if bounds.size.x%scale or bounds.size.y%scale:continue
		var size:=bounds.size/scale
		var sheet:=Image.create(size.x*columns,size.y*(frames.size()/columns),false,Image.FORMAT_RGBA8)
		var lossless:=true
		for i in frames.size():
			var tile:=frames[i].get_region(bounds)
			var original:=tile.get_data()
			tile.resize(size.x,size.y,Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(tile,Rect2i(Vector2i.ZERO,size),Vector2i(i%columns,i/columns)*size)
			tile.resize(bounds.size.x,bounds.size.y,Image.INTERPOLATE_NEAREST)
			if original!=tile.get_data():
				lossless=false
				break
		if not lossless:continue
		var path:String=ROOT+id+".png"
		if sheet.save_png(path)!=OK:return {}
		return {"columns":columns,"width":size.x,"height":size.y,"scale":scale,
			"left":bounds.position.x,"top":bounds.position.y,"checksum":hash(FileAccess.get_file_as_bytes(path))}
	return {}
