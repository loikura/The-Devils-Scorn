extends SceneTree
const Districts = preload("res://future/districts.gd")
const Clay = preload("res://paper_kiln.gd")
func _initialize()->void:
	for district in ["借火驿道","无针钟楼","昨日法庭","不散场马戏团","失页书库","赊命酒馆","断旗军营","黑蜡陈列馆","沉井铸币厂"]:
		var m:=Clay.new(131)
		var blocks:=[]
		Districts.build(district,m,blocks)
		assert(m.stack.is_empty() and not blocks.is_empty() and m.indices.size()>300)
		var field:=AStarGrid2D.new()
		field.region=Rect2i(-47,-39,95,79)
		field.cell_size=Vector2(.25,.25)
		field.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		field.update()
		for r in blocks:
			assert(not r.grow(.27).has_point(Vector2(0,8)))
			for x in range(floori((r.position.x-.27)*4.),ceili((r.end.x+.27)*4.)+1):
				for z in range(floori((r.position.y-.27)*4.),ceili((r.end.y+.27)*4.)+1):
					var p:=Vector2i(x,z)
					if field.region.has_point(p) and r.grow(.27).has_point(Vector2(p)*.25):field.set_point_solid(p,true)
		var misses:={}
		for v in m.vertices:
			if v.y<.175 or v.y>1.80: continue
			var p:=Vector2(v.x,v.z)
			if absf(p.x)>12 or absf(p.y)>10:continue
			var ok:=false
			for r in blocks:
				if r.grow(.21).has_point(p):
					ok=true
					break
			if not ok:misses[p.snapped(Vector2.ONE*.5)]=true
		assert(misses.is_empty(),district+" collision footprints "+str(misses.keys().slice(0,12)))
		var visits:=[0,0,0]
		var total:=0
		var reachable:=0
		for x in range(-44,45,4):
			for z in range(-36,37,4):
				var target:=Vector2i(x,z)
				if field.is_point_solid(target):continue
				total+=1
				if field.get_id_path(Vector2i(0,32),target).is_empty():continue
				reachable+=1
				if z< -16:visits[clampi(floori((x+48.)/32.),0,2)]+=1
		print(district," vertices ",m.vertices.size()," collision boxes ",blocks.size()," 3 northern sectors ",visits," walkable metre samples ",reachable,"/",total)
		assert(not visits.has(0) and reachable==total)
	print("District connectivity passed")
	quit(0)
