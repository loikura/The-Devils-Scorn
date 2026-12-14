extends "res://title_button.gd"
## Keep the real button and focus transitions, draw the four menu lines in ink.
func _draw() -> void:
	if size.x < 30: return
	var font := get_theme_font("font")
	var px := get_theme_font_size("font_size")
	var middle := size*.5 + Vector2(0.,2. if button_pressed else 0.)
	var base := Vector2(0,middle.y+(font.get_ascent(px)-font.get_descent(px))*.5)
	var distance := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	var tone := Color("bfaba0").lerp(Color("fff3d5"),heat)
	if heat>.001:
		var blood := Color("bf3028",heat)
		for sign_ in [-1.,1.]:
			var nib := middle+Vector2(sign_*(distance+12.+12.*(1.-heat)),0.)
			var axis := Vector2(sign_,0.)
			var tail := nib+axis*(27.+13.*heat)
			draw_colored_polygon(PackedVector2Array([nib,nib+axis*9.-Vector2(0,3.),tail,nib+axis*7.+Vector2(0,2.)]),blood)
			draw_line(nib+axis*11.+Vector2(0,3.),tail+axis*8.+Vector2(0,-1.),Color("c6a376",.72*heat),1.,true)
			draw_circle(nib+axis*9.,1.6,Color("edd29a",heat),true,-1.,true)
		draw_string(font,base+Vector2(-1.6,2.2),text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,Color("a72022",heat*.86))
	draw_string(font,base,text,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,tone)
