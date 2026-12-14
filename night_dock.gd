extends PanelContainer
## The cloth and its brass binding are drawn once per layout, behind real controls.
const Gallery = preload("res://gallery.gd")
const GOLD := Color("#aa8458")
const INK := Color("#160f1c")
const FADE := Color("#ad795969")
var ornamented := true

func jewel(at: Vector2, extent: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at-extent*Vector2.RIGHT,at-extent*Vector2.DOWN,at+extent*Vector2.RIGHT,at+extent*Vector2.DOWN]),color)

func _draw() -> void:
	if not ornamented:
		if get_node_or_null("Stack/Heading") and get_node("Stack/Heading").visible:
			var edge_y:float=-64.
			for j in 40:
				var opacity:=smoothstep(.0,1.,j/40.)*.88
				draw_rect(Rect2(0,edge_y+j*2.,size.x,2.),Color(.041,.034,.072,opacity))
			draw_rect(Rect2(0,16,size.x,size.y),Color(.041,.034,.072,.88))
		return
	var cloth := Gallery.texture("tapestry")
	if cloth:
		var visible_height := minf(cloth.get_height(),size.y*cloth.get_width()/size.x)
		var crop := Rect2(0,(cloth.get_height()-visible_height)*.52,cloth.get_width(),visible_height)
		draw_texture_rect_region(cloth,Rect2(Vector2.ZERO,size),crop,Color(.74,.72,.82,.33))
	var edge := size.x
	for y in [1.,size.y-3.]:
		draw_line(Vector2(0,y),Vector2(edge,y),GOLD if y<2. else FADE,1.)
		draw_line(Vector2(5,y+3),Vector2(edge-5,y+3),FADE)
	var mid := Vector2(edge*.5,4.)
	jewel(mid,Vector2(30,7),GOLD)
	jewel(mid,Vector2(27,6),INK)
	jewel(mid,Vector2(9,4),Color("#b04540"))
	jewel(mid,Vector2(3,3),Color("#ffdd98"))
	for x in [6.,edge-6.]:
		draw_line(Vector2(x,4),Vector2(x,size.y-4),FADE)
		jewel(Vector2(x,9),Vector2(3,6),GOLD)
		jewel(Vector2(x,size.y-9),Vector2(3,6),GOLD)
	if not has_node("Stack/Body/Notes") or not get_node("Stack/Body/Notes").visible: return
	var cut: float = get_node("Stack/Body/Notes").global_position.x - global_position.x - 10.
	if cut <= 20.: return
	draw_line(Vector2(cut,43),Vector2(cut,size.y-12),FADE,1.)
	for y in [42.,size.y-12.]:
		jewel(Vector2(cut,y),Vector2(3,5),GOLD)
