extends Control
## The live button keeps its normal hit area, focus behaviour and accessible name.
var brush_stroke: Tween
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button := get_parent() as Button
	if button:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		hide()

func strike(button: BaseButton) -> void:
	if button.has_node("InkMark") or button.disabled or not button.is_visible_in_tree(): return
	var bounds := button.get_global_rect()
	var ancestor := button.get_parent()
	while ancestor is Control:
		if ancestor.clip_contents: bounds = bounds.intersection(ancestor.get_global_rect())
		ancestor = ancestor.get_parent()
	if bounds.size.x < 8 or bounds.size.y < 8: return
	if brush_stroke: brush_stroke.kill()
	size = Vector2(minf(bounds.size.x*.88,212.),minf(bounds.size.y,44.))
	position = (bounds.get_center()-size*.5).round()
	if button.has_meta("portrait"): position.y += bounds.size.y*.32
	progress = 0.
	modulate.a = 1.
	show()
	brush_stroke = create_tween()
	brush_stroke.tween_property(self,"progress",1.,.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	brush_stroke.tween_property(self,"modulate:a",0.,.15)
	brush_stroke.tween_callback(hide)

func _draw() -> void:
	if progress <= .001: return
	var button := get_parent() as Button
	var width := size.x
	if button:
		var font := button.get_theme_font("font")
		width = minf(size.x*.89,font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+46.)
	var start := Vector2((size.x-width)*.5,size.y*.57)
	var thickness := clampf(size.y*.025,.6,1.35)
	var trail := PackedVector2Array([Vector2(0,0),Vector2(0.13,-0.9),Vector2(0.38,0),Vector2(0.68,-2.6),Vector2(0.87,-3.1),Vector2(1,-5.0)])
	var weight := PackedFloat32Array([0.8,2.7,2.3,2.9,1.6,0.4])
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(trail.size()-1):
		var a := trail[i]
		var b := trail[i+1]
		var t := clampf((progress-a.x)/(b.x-a.x),0.0,1.0)
		if t <= 0.0: break
		if top.is_empty():
			top.append(start + Vector2(0,-weight[i]*thickness))
			bottom.append(start + Vector2(0,weight[i]*thickness))
		var p := a.lerp(b,t)
		var tip := start + Vector2(p.x*width,p.y)
		var w := lerpf(weight[i],weight[i+1],t)*thickness
		top.append(tip - Vector2(0,w))
		bottom.append(tip + Vector2(0,w))
		if t < 1.0: break
	bottom.reverse()
	top.append_array(bottom)
	if top.size() < 4: return
	draw_set_transform(Vector2(0,1.6))
	draw_colored_polygon(top,Color("#650c20"))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(top,Color("#de2f3c"))
	var end := start+Vector2(width*progress,-progress*5)
	draw_line(start+Vector2(2,3),end+Vector2(0,1.4),Color("#b4102b"),1.3,true)
	for i in 9:
		var t := float((i*29+7)%100)*.01
		if t > progress: continue
		var p := start+Vector2(t*width,(4.+(i*3)%7)*(1 if i%3 else -1)-t*5)
		draw_circle(p,(1.+i%3*.6)*thickness,Color("#bd1531"),true,-1.,true)
		if i==2 or i==5:
			draw_line(p-Vector2(0,6),p,Color("#bd1531"),1.7,true)
