extends SubViewport
## One live 3D render target per active scene. The game can rebuild its action
## controls without restarting animation or rebuilding a themed set.
const EnvironmentSet = preload("res://paper_world.gd")
const Figure = preload("res://battle_figure.gd")
const District = preload("res://battle_district.gd")
const Nave = preload("res://battle_nave.gd")
const STEP := .036
const PITCH := .42
var camera: Camera3D
var model: Node3D
var chapter := ""
var mode := ""
var cast := {}
var props := {}
var frame := Vector2.ONE
var focal_height := 1.0
var pitch := .196116
var width := 13.5
var baseline := .8
var mono := false

static func acquire(board: Control, place: String, kind: String):
	# Under Main the parent "World" gets its children replaced each turn.
	var host := board.get_parent().get_parent() if board.get_parent().name == "World" else board
	var viewport = host.get_node_or_null("LiveStage")
	if viewport == null:
		viewport = new()
		viewport.name = "LiveStage"
		viewport.own_world_3d = true
		viewport.handle_input_locally = false
		viewport.gui_disable_input = true
		viewport.msaa_3d = Viewport.MSAA_DISABLED
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		host.add_child(viewport)
	viewport.dress(place,kind)
	if viewport.in_nave(): viewport.model.board=board
	return viewport

func dress(place: String, kind: String) -> void:
	if chapter == place and mode == kind: return
	chapter = place
	mode = kind
	mono = chapter == "明日总装厂"
	if model:
		remove_child(model)
		model.queue_free()
		cast.clear()
		props.clear()
	if not camera:
		camera = Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.near = .05
		camera.far = 100.
		add_child(camera)
		camera.current = true
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if in_nave() else Camera3D.PROJECTION_ORTHOGONAL
	if in_nave(): model=Nave.new(true)
	elif District.FRAMES.has(chapter) and kind in ["battle","encounter","cabinet"]:
		model=District.build(chapter,kind)
	else: model=EnvironmentSet.build(chapter,mode)
	add_child(model)

func in_nave() -> bool:
	return mode in ["chapel","chapel_pixel"]

func measure(board: Control, extent: Vector2) -> void:
	frame = extent.max(Vector2.ONE)
	# The room and actors share one integer pixel grid. Labels, hit testing,
	# and all commands stay in native board coordinates.
	var magnification := (board.get_viewport_transform()*board.get_global_transform()).get_scale().abs()
	var target := Vector2i((frame*magnification).round()).max(Vector2i(2,2))
	# Keep the 3D set at display resolution. The actors retain their own
	# nearest-neighbour texels, independent of the camera resolution.
	if mode not in ["road","fork","battle","train","chapel","chapel_pixel"]:
		var scale_:int=maxi(1,roundi(target.y/298.))
		target=Vector2i((Vector2(target)/float(scale_)).round()).max(Vector2i(2,2))
	board.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if size != target: size = target

func point_at(at: Vector3, angle: float, elevation: float, height: float, ground_ratio: float) -> void:
	var right := Vector3(cos(angle),0,sin(angle))
	var back := Vector3(-sin(angle),0,cos(angle))
	var flat := sqrt(1.-elevation*elevation)
	var up := Vector3.UP*flat-back*elevation
	var axis := back*flat+Vector3.UP*elevation
	camera.size = height
	camera.transform = Transform3D(Basis(right,up,axis),at+up*((ground_ratio-.5)*height)+axis*32.)

func scene(board: Control, span: float, foot: float, incline := .196116) -> void:
	measure(board,board.size)
	width = span
	baseline = foot
	pitch = incline
	focal_height = frame.y*width/frame.x
	if in_nave(): Nave.compose(camera,width)
	else: point_at(Vector3.ZERO,0,pitch,focal_height,foot)
	for puppet in cast.values(): puppet.visible = false
	for prop in props.values(): prop.visible = false
	board.draw_texture_rect(get_texture(),Rect2(Vector2.ZERO,frame),false)

func preview(board: Control, rect: Rect2, focus: bool) -> void:
	measure(board,rect.size)
	point_at(Vector3.ZERO,0,.17,7.3,.77)
	board.draw_texture_rect(get_texture(),rect,false,Color.WHITE if focus else Color("#e1d8e4"))

func actor(slot: String, id: String) -> Node3D:
	var pawn: Node3D = cast.get(slot)
	if pawn != null and pawn.get_meta("key") != id:
		pawn.queue_free()
		pawn.visible = false
		pawn = null
	if pawn == null:
		pawn = Figure.field_actor(id,mono)
		pawn.set_meta("key",id)
		model.add_child(pawn)
		cast[slot] = pawn
	pawn.visible = true
	return pawn

func puppet(slot: String, id: String, foot: Vector2, height: float, yaw: float, lean := 0.) -> Node3D:
	var pawn := actor(slot,id)
	var length := height*width/frame.x/2.
	pawn.position = Vector3((foot.x/frame.x-.5)*width,.025,(foot.y/frame.y-baseline)*focal_height/pitch)
	pawn.scale = Vector3.ONE*length
	if in_nave(): Nave.anchor(camera,pawn,foot,frame,height)
	pawn.rotation = Vector3(0,yaw,0)
	pawn.set_meta("tilt",lean)
	return pawn

func scenery(id: String) -> Node3D:
	if not props.has(id):
		var piece := EnvironmentSet.landmark(id,chapter)
		model.add_child(piece)
		props[id] = piece
	props[id].visible = true
	return props[id]

func track(board: Control, road, zoom: float) -> void:
	measure(board,board.size)
	var focus: Vector2 = road.world_point()*STEP
	var at := Vector3(focus.x,0,focus.y)
	point_at(at,road.heading,PITCH,frame.y*STEP/zoom,.635)
	board.draw_texture_rect(get_texture(),Rect2(Vector2.ZERO,frame),false)
