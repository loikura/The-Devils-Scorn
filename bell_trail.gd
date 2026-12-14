extends RefCounted
## Ordered footsteps, from the rear to the leader. Compress straight lines
## but keep each bend, including a 180 degree reversal at the same corner.
const GAP := 2.0
var points: Array[Vector2] = []
var lengths: Array[float] = []

func reset(path: PackedVector2Array) -> void:
	points.clear()
	lengths.clear()
	for point in path:
		record(point)

func record(point: Vector2) -> void:
	if points.is_empty():
		points.append(point)
		lengths.append(0.)
		return
	var delta := point - points[-1]
	var distance := delta.length()
	if distance < .000001: return
	var total := lengths[-1] + distance
	if points.size() > 1:
		var last := points[-1] - points[-2]
		if last.dot(delta) > 0. and absf(last.cross(delta)) <= .00001 * last.length() * distance:
			points.pop_back()
			lengths.pop_back()
	points.append(point)
	lengths.append(total)
	while lengths.size() > 2 and lengths[1] <= total - 2. * GAP:
		points.pop_front()
		lengths.pop_front()

func behind(distance: float) -> Vector2:
	var target := lengths[-1] - distance
	if target <= lengths[0]: return points[0]
	var end := lengths.bsearch(target)
	return points[end-1].lerp(points[end],
		inverse_lerp(lengths[end-1], lengths[end], target))
