extends Button
## The label stays on a real Button for keyboard, accessibility and localization.
var emphasis := false
var heat := 0.0:
	set(value):
		heat = value
		queue_redraw()
var move: Tween
var border := PackedVector2Array()

func _ready() -> void:
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for style in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color","font_disabled_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	for change in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		change.connect(animate)
	resized.connect(shape)
	shape()

func animate() -> void:
	if move: move.kill()
	move = create_tween()
	move.tween_property(self,"heat",1. if is_hovered() or has_focus() else 0.,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func shape() -> void:
	border.clear()
	# Four mirrored lobes, with a nib-sized point on each end.
	var q := size*.5
	var wings := minf(q.x*.64,q.y*2.2)
	var arc := [Vector2(0,1), Vector2(.46,.64), Vector2(.65,.56), Vector2(.8,.54), Vector2(.9,.47), Vector2(.96,.38), Vector2(.99,.26),Vector2(1.,0)]
	for quadrant in 4:
		for j in arc.size()-1:
			var v: Vector2 = arc[j if quadrant%2==0 else arc.size()-1-j]
			var x := q.x-3.-(1.-v.y)*wings
			var y := (q.y-3.)*v.x
			if j==0 and quadrant%2==0: x = q.x-1.
			border.append(Vector2(x if quadrant in [0,3] else -x,y if quadrant<2 else -y))
	queue_redraw()

func plaque(extent: Vector2, at: Vector2, color: Color, stroke := 0.) -> void:
	draw_set_transform(at,0.,extent)
	if stroke > 0:
		var line := border.duplicate()
		line.append(border[0])
		draw_polyline(line,color,stroke,true)
	else:
		draw_colored_polygon(border,color)

func gleam(center: Vector2, r: float, color: Color) -> void:
	var star := PackedVector2Array()
	for i in 8:
		var radius := .33*r if i%2 else r
		star.append(center+Vector2.from_angle(i*PI*.25)*radius*Vector2(.77,1))
	draw_colored_polygon(star,color)

func _draw() -> void:
	if size.x < 32 or border.is_empty(): return
	var c := size*.5+Vector2(0,2 if button_pressed else 0)
	var glow := maxf(.67 if emphasis else 0.,heat)
	var fit := Vector2(.97+.03*heat, .97+.03*heat)
	var inside := fit-Vector2(10./size.x,7./size.y)
	var edge := Color("#996146").lerp(Color("#ffd188"),glow)
	plaque(fit,c+Vector2(0,2.5),Color("#110b18ec"))
	plaque(fit,c,Color("#271522"))
	plaque(inside,c,Color("#39212d").lerp(Color("#952f43"),glow))
	plaque(inside,c,Color("#855046").lerp(Color("#d57d58"),glow),.9)
	plaque(fit,c,edge,1.55)
	draw_set_transform(Vector2.ZERO)
	var ink := Color("#ffddb2").lerp(Color("#fff0cb"),glow)
	for side in [-1,1]:
		var v := Vector2(side,0)
		var p := c+v*(size.x*.5*fit.x-minf(size.y*.54,size.x*.14))
		gleam(p,6.+heat*3.,edge)
		gleam(p,3.5+heat*1.3,Color("#792c42"))
		if size.x>=210:
			var tail := p-v*18.
			draw_line(p-v*4,tail,edge,.95,true)
			draw_circle(tail,1.8,edge,true,-1.,true)
			if heat>.01: gleam(tail-v*8.,3.2*heat,ink)
	var brush := get_theme_font("font")
	var px := get_theme_font_size("font_size")
	var available := size.x-minf(100.,size.x*.36)
	while px>13 and brush.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>available: px-=1
	var base := Vector2(0,c.y+(brush.get_ascent(px)-brush.get_descent(px))*.5)
	draw_string(brush,base+Vector2(0,1.8),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,Color("#230c15"))
	draw_string(brush,base,text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,ink)
