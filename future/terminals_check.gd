extends SceneTree
const MODEL = preload("res://future/terminals.gd")
const CLAY = preload("res://paper_kiln.gd")
const SCENES := ["天王星·倒悬王庭","身后戏院","第零行","照常镇","枕下海","镜像队伍"]
const EXTENT := Rect2i(-60,-50,121,101)
var failures:=0

func _initialize()->void:
	for id in SCENES:
		var m=CLAY.new(131)
		var blocks:=[]
		MODEL.build(id,m,blocks)
		var invalid:=0
		if not m.stack.is_empty() or m.indices.size()<4096 or m.vertices.size()!=m.normals.size() or m.tints.size()!=m.vertices.size():
			invalid+=1
		for p in m.vertices:
			if not p.is_finite():invalid+=1
		for n in m.normals:
			if not n.is_finite() or n.length()<.0001:invalid+=1
		for i in m.indices:
			if i<0 or i>=m.vertices.size():invalid+=1
		print(id," geometry ",m.vertices.size()," vertices, ",m.indices.size()/3," faces, ",blocks.size()," bounds, invalid ",invalid)
		failures+=invalid
		reach(blocks,.27)
		reach(blocks,.8)
	print("Terminal geometry checks: ",failures," failures")
	quit(0 if failures==0 else 1)

func reach(blocks:Array,radius:float)->void:
	var all:={}
	for z in range(-50,51):
		for x in range(-60,61):
			var p:=Vector2i(x,z)
			var open:=true
			for r in blocks:
				if r.grow(radius).has_point(Vector2(p)*.2):
					open=false
					break
			if open:all[p]=true
	var queue:=[Vector2i(0,40)]
	var seen:={Vector2i(0,40):true}
	if not all.has(queue.front()):failures+=1
	var i:=0
	var exits:=[0,0]
	while i<queue.size():
		var p:Vector2i=queue[i]
		i+=1
		if p.y<=-47:exits[int(p.x>=0)]+=1
		for step in [Vector2i(0,-1),Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0)]:
			var target:Vector2i=p+step
			if all.has(target) and not seen.has(target):
				queue.append(target)
				seen[target]=true
	var middle:bool=seen.has(Vector2i(0,-15))
	print("    clearance ",radius," accessible ",seen.size(),"/",all.size()," far sides ",exits," centre ",middle)
	if not middle or exits[0]==0 or exits[1]==0 or (radius<.3 and seen.size()!=all.size()):
		failures+=1
		var isolates:=[]
		for p in all:
			if not seen.has(p) and isolates.size()<4:isolates.append(Vector2(p)*.2)
		print("    disconnected near ",isolates)
