extends Control
## Two windows into the next chapter. No encounter details or outcomes are queried.
const Gallery = preload("res://gallery.gd")
signal submitted(action: String)
var options: Array = []
var windows: Array[Rect2] = []
var hover := -1
var down := -1
var glimpses := []

## Render exactly the two places on offer. They share geometry and lighting
## with exploration, without building its navigation, actors or event state.
class Glimpse extends SubViewport:
	const Places = preload("res://future/places.gd")
	const Clay = preload("res://paper_kiln.gd")
	const Field = preload("res://future/field.gdshader")
	const District = preload("res://battle_district.gd")
	const Weather = preload("res://night_weather.gd")
	# Camera position. Aim at the chapter landmark, leaving the lower fifth
	# for the title. A standing clock and a long train need different lenses.
	const SHOTS := {
		"借火驿道":[Vector3(-4.2,6.8,8.4),Vector3(.25,1.2,-5.75)],
		"无针钟楼":[Vector3(-2.8,8.7,9.3),Vector3(0,4.02,-5.6)],
		"昨日法庭":[Vector3(2.8,6.4,7.4),Vector3(0,1.4,-5.45)],
		"不散场马戏团":[Vector3(-1.9,8.6,10.9),Vector3(0,1.84,-3.45)],
		"失页书库":[Vector3(4.9,6.6,6.4),Vector3(0,1.58,-5.45)],
		"赊命酒馆":[Vector3(2.3,5.5,6.4),Vector3(-1.8,1.2,-5.48)],
		"断旗军营":[Vector3(2.,7.7,10.95),Vector3(0,1.18,-4.74)],
		"黑蜡陈列馆":[Vector3(-2.9,5.3,6.8),Vector3(0,1.85,-5.9)],
		"沉井铸币厂":[Vector3(2.6,6.7,7.7),Vector3(0,1.6,-5.9)],
		"预葬墓园":[Vector3(-5.8,6.1,6.4),Vector3(0,3.7,-13.9)],
		"明日总装厂":[Vector3(3.,6.1,10.3),Vector3(-.6,4.47,-7.)],
		"天王星·倒悬王庭":[Vector3(-2.,7.9,9.9),Vector3(0.,3.85,-7.1)],
		"身后戏院":[Vector3(1.45,6.55,9.8),Vector3(0.,3.85,-6.8)],
		"第零行":[Vector3(-1.5,5.1,6.1),Vector3(0.,2.29,-6.2)],
		"照常镇":[Vector3(2.1,6.5,10.9),Vector3(0.,2.28,-5.3)],
		"枕下海":[Vector3(1.1,6.2,11.45),Vector3(-.48,2.49,-6.8)]
	}
	const CEILING := Vector2(376,316)
	var stage := Node3D.new()
	var material := ShaderMaterial.new()
	var clock := 0.
	var place := ""
	var active := false

	func setup(id: String) -> void:
		own_world_3d = true
		gui_disable_input = true
		msaa_3d = Viewport.MSAA_DISABLED
		place = id
		add_child(stage)
		var lens := Camera3D.new()
		stage.add_child(lens)
		lens.current = true
		lens.near = .08
		lens.far = 145.
		lens.fov = 43.
		lens.environment = Environment.new()
		lens.environment.background_mode = Environment.BG_COLOR
		lens.environment.background_color = Color(Places.TINT.get(id,["4e4350","211a28"])[1])
		var shot: Array = SHOTS.get(id,[Vector3(0.,7.,10.),Vector3(0.,1.5,-4.)])
		lens.look_at_from_position(shot[0],shot[1])
		var kiln := Clay.new(131)
		kiln.lookout = true
		# A stale name in a legacy save must not dispatch to an undefined map.
		if id == Places.HALL: id = "预葬墓园"
		elif id not in Places.names(): id = "岔路"
		if id=="预葬墓园":
			kiln.box(0,-.24,0,49,.48,39,"38404a")
			preload("res://future/necropolis.gd").build(kiln,[])
		else:Places.build(id,kiln,[],stage)
		var layout := kiln.flush(stage,"Layout")
		material.shader = preload("res://future/necropolis_light.gdshader") if id=="预葬墓园" else Field
		if id=="预葬墓园":
			material.set_shader_parameter("eye",18.)
			material.set_shader_parameter("reveal",false)
		material.set_shader_parameter("day",id==Places.SOLAR)
		material.set_shader_parameter("floor_surface",id!=Places.SOLAR)
		material.set_shader_parameter("pawn",shot[1])
		layout.material_override = material
		var air: String = District.FRAMES[id][0] if id in District.FRAMES else id
		if Weather.PLAN.has(air): Weather.add(stage,air,"preview")
		set_active(false)

	func set_active(hot: bool) -> void:
		active = hot
		stage.process_mode = Node.PROCESS_MODE_INHERIT if hot else Node.PROCESS_MODE_DISABLED
		set_process(hot)
		render_target_update_mode = UPDATE_WHEN_VISIBLE if hot else UPDATE_ONCE

	func _process(delta: float) -> void:
		clock += delta
		material.set_shader_parameter("sun_time",clock)

	func preview(board: Control, rect: Rect2, hot: bool) -> void:
		var pixels := (rect.size*board.get_global_transform_with_canvas().get_scale().abs()).max(Vector2(2,2))
		var ratio := pixels / CEILING
		var scale_ := maxf(1.,ceilf(maxf(ratio.x,ratio.y)))
		var wanted := Vector2i((pixels/scale_).round()).max(Vector2i(2,2))
		if wanted != size:
			size = wanted
			if not active: render_target_update_mode = UPDATE_ONCE
		if active != hot: set_active(hot)
		board.draw_texture_rect(get_texture(),rect,false,Color.WHITE if hot else Color("#e5dee6"))

func _ready() -> void:
	clip_contents = true
	for id in options:
		var glimpse := Glimpse.new()
		add_child(glimpse)
		glimpse.setup(id)
		glimpses.append(glimpse)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	if options.is_empty() or size.x<64. or size.y<64.: return
	var prefs = get_node("/root/Preferences")
	var gap := roundf(maxf(12.,size.x*.012))
	var width := floorf((size.x-gap*(options.size()+1))/options.size())
	for i in options.size():
		var rect := Rect2(gap+i*(width+gap),gap,width,size.y-gap*2.)
		windows.append(rect)
		var hot := i==hover
		var frame := Color("#ffdfa1" if hot else "#af835a")
		var center := rect.get_center()
		glimpses[i].preview(self,rect,hot)
		var bar := minf(62.,floorf(rect.size.y*.25))
		var band := Rect2(rect.position.x,rect.end.y-bar-minf(18.,floorf(gap)),width,bar)
		draw_rect(band,Color("#160e19da"))
		for h in [band.position.y,band.end.y]:
			draw_line(Vector2(rect.position.x,h),Vector2(rect.end.x,h),frame,1.)
		draw_rect(rect,frame,false,2. if hot else 1.)
		var words: String = prefs.word(options[i])
		var brush := Gallery.display_font()
		var line := 34 if prefs.language == "zh" else 28
		line = mini(line,roundi(bar*.65))
		var span := brush.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,line).x
		if span>width-22.:
			line = maxi(8,floori(line*(width-22.)/span))
			span = brush.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,line).x
		var at := Vector2(center.x,band.get_center().y)
		draw_string(brush,Vector2(rect.position.x,at.y+(brush.get_ascent(line)-brush.get_descent(line))*.5),words,HORIZONTAL_ALIGNMENT_CENTER,width,line,Color("#fff2cf"))
		if span+110.>width: continue
		for side in [-1,1]:
			var start := at+Vector2(side*(span*.5+22),0)
			draw_line(start,Vector2(at.x+side*(width*.5-30),at.y),Color(frame,.55))
			draw_colored_polygon(PackedVector2Array([start-Vector2(7,0),start+Vector2(0,4),start+Vector2(7,0),start-Vector2(0,4)]),frame)
