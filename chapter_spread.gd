extends Control
## Two windows into the next chapter. No encounter details or outcomes are queried.
const Gallery = preload("res://gallery.gd")
signal submitted(action: String)
var options: Array = []
var windows: Array[Rect2] = []
var hover := -1
var down := -1
var glimpses := []

func _ready() -> void:
	clip_contents = true
	for i in options.size():
		var glimpse := preload("res://paper_stage.gd").new()
		glimpse.own_world_3d = true
		glimpse.gui_disable_input = true
		glimpse.msaa_3d = Viewport.MSAA_2X
		glimpse.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		add_child(glimpse)
		glimpse.dress(options[i],"battle")
		glimpses.append(glimpse)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(highlight.bind(-1))

func highlight(index: int) -> void:
	if index == hover: return
	hover = index
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover>=0 else Control.CURSOR_ARROW
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var index := -1
	for i in windows.size():
		if windows[i].has_point(event.position): index = i
	highlight(index)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if event.pressed:
		down = index
	else:
		var prior := down
		down = -1
		if prior >= 0 and prior == index:
			accept_event()
			submitted.emit("chapter:"+str(options[index]))

func _draw() -> void:
	windows.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0d0a12"))
	if options.is_empty(): return
	var prefs = get_node("/root/Preferences")
	var gap := maxf(12.,size.x*.012)
	var width := (size.x-gap*(options.size()+1))/options.size()
	for i in options.size():
		var rect := Rect2(gap+i*(width+gap),gap,width,size.y-gap*2.)
		windows.append(rect)
		var hot := i==hover
		var frame := Color("#ffdfa1" if hot else "#af835a")
		var center := rect.get_center()
		glimpses[i].preview(self,rect,hot)
		var band := Rect2(rect.position.x,rect.end.y-80,width,62)
		draw_rect(band,Color("#160e19da"))
		for h in [band.position.y,band.end.y]:
			draw_line(Vector2(rect.position.x,h),Vector2(rect.end.x,h),frame,1.)
		draw_rect(rect,frame,false,2. if hot else 1.)
		var words: String = prefs.word(options[i])
		var brush := Gallery.display_font()
		var line := 34 if prefs.language == "zh" else 28
		var span := brush.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,line).x
		var at := Vector2(center.x,band.get_center().y)
		draw_string(brush,Vector2(rect.position.x,at.y+(brush.get_ascent(line)-brush.get_descent(line))*.5),words,HORIZONTAL_ALIGNMENT_CENTER,width,line,Color("#fff2cf"))
		for side in [-1,1]:
			var start := at+Vector2(side*(span*.5+22),0)
			draw_line(start,Vector2(at.x+side*(width*.5-30),at.y),Color(frame,.55))
			draw_colored_polygon(PackedVector2Array([start-Vector2(7,0),start+Vector2(0,4),start+Vector2(7,0),start-Vector2(0,4)]),frame)
