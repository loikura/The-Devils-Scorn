extends RefCounted
## Keyboard motion, click routing and face-to-face checks all use the same
## world-space rectangles. Leave space for the feet on either side of a post.
var AREA:Rect2i
var bounds:Vector2
const CELL=.25
var field:=AStarGrid2D.new()
var solids:Array[Rect2]=[]
var seen:Dictionary={}
var seed_cell:Vector2i

func _init(blocks:Array,extent:=Vector2(12,10),entry:=Vector2(0,8))->void:
	bounds=extent
	var cap:=Vector2i((extent/CELL).floor())
	AREA=Rect2i(-cap,cap*2+Vector2i.ONE)
	field.region=AREA
	field.cell_size=Vector2.ONE*CELL
	field.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	field.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	field.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	field.update()
	for footprint:Rect2 in blocks:
		var r:=footprint.grow(.27)
		solids.append(r)
		var box:=r.grow(.014)
		for x in range(ceili(box.position.x/CELL),floori(box.end.x/CELL)+1):
			for z in range(ceili(box.position.y/CELL),floori(box.end.y/CELL)+1):
				if AREA.has_point(Vector2i(x,z)):field.set_point_solid(Vector2i(x,z))
	var best:=INF
	for x in range(-cap.x,cap.x+1):
		for z in range(-cap.y,cap.y+1):
			var c:=Vector2i(x,z)
			var d:=Vector2(c).distance_squared_to(entry/CELL)
			if d<best and not field.is_point_solid(c):
				best=d
				seed_cell=c
	var queue:Array[Vector2i]=[seed_cell]
	seen[seed_cell]=true
	var i:=0
	while i<queue.size():
		var cur:=queue[i]
		i+=1
		for step:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:=cur+step
			if AREA.has_point(n) and not seen.has(n) and not field.is_point_solid(n):
				seen[n]=true
				queue.append(n)

func free_at(p:Vector2)->bool:
	if absf(p.x)>bounds.x or absf(p.y)>bounds.y:return false
	for r in solids:
		if r.has_point(p):return false
	return true

func clear(a:Vector2,b:Vector2)->bool:
	if not free_at(b):return false
	# Intersect the complete segment with the two open axes of each
	# rectangle. Point sampling missed corners between adjacent samples.
	var v:=b-a
	var lo:=a.min(b)
	var hi:=a.max(b)
	for r in solids:
		if hi.x<r.position.x or hi.y<r.position.y or lo.x>=r.end.x or lo.y>=r.end.y:continue
		if v.x==0. or v.y==0.:return false
		var first:=(r.position-a)/v
		var last:=(r.end-a)/v
		var near_pt:=first.min(last)
		var far_pt:=first.max(last)
		if maxf(near_pt.x,near_pt.y)<=minf(far_pt.x,far_pt.y)+.000001:return false
	return true

func nearest(p:Vector2,occupied:Array=[],visible:=false)->Vector2:
	var key:=Vector2i((p/CELL).round())
	if seen.has(key) and (not visible or clear(p,Vector2(key)*CELL)):
		var empty:=true
		for other:Vector2 in occupied:
			if other.distance_squared_to(Vector2(key)*CELL)<3.24:
				empty=false
				break
		if empty:return Vector2(key)*CELL
	var dist:=INF
	var dest:=Vector2(seed_cell)*CELL
	for cell:Vector2i in seen:
		var pos:=Vector2(cell)*CELL
		var d:=pos.distance_squared_to(p)
		if d>=dist:continue
		if visible and not clear(p,pos):continue
		var valid:=true
		for other:Vector2 in occupied:
			if other.distance_squared_to(pos)<3.24:
				valid=false
				break
		if valid:
			dist=d
			dest=pos
	return dest

func route(origin:Vector2,destination:Vector2)->PackedVector2Array:
	var start:=nearest(origin,[],true)
	var end:=nearest(destination)
	if not clear(origin,start):return PackedVector2Array()
	var path:=field.get_point_path(Vector2i((start/CELL).round()),Vector2i((end/CELL).round()))
	var result:=PackedVector2Array()
	var last:=origin
	var j:=0
	while j<path.size():
		var k:=mini(path.size()-1,j+9)
		while k>j and not clear(last,path[k]):k-=1
		if path[k]!=last:result.append(path[k])
		last=path[k]
		j=k+1
	return result
