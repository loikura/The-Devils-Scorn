extends Control
## An isolated miniature of the walking character used on the road.
const Cast = preload("res://future/pixel_cast.gd")
const TRIM := Color("#d09959")
const HONEY := Color("#ffdf9c")
const INK := Color("#211428")
const SIGNS := {
	"scavenger":Color("#ffb971"), "sheriff":Color("#ffdc83"),
	"thief":Color("#ff8466"), "pacifist":Color("#ffe397"),
	"judge":Color("#ffbf8e"), "patient":Color("#acdeff"),
	"swindler":Color("#e4a4ff"), "plague":Color("#b8f697")
}
var view := SubViewport.new()
var pawn: Sprite3D
var current := ""
var clock := 0.
var entrance := 0.
var frame := Rect2()
var ground := Vector2.ZERO
var k := 1.
var glow := GradientTexture2D.new()
var circle := PackedVector2Array()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.name = "WalkPreview"
	view.own_world_3d = true
	view.transparent_bg = true
	view.gui_disable_input = true
	view.handle_input_locally = false
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 2.60
	camera.near = .05
	camera.far = 20.
	view.add_child(camera)
	camera.position = Vector3(0,1.,8.)
	camera.look_at(Vector3.UP,Vector3.UP)
	camera.current = true
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1.,.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.,.25,.62,1.])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.24),Color(1,1,1,0.)])
	for i in 81: circle.append(Vector2.from_angle(i*TAU/80.))
	resized.connect(measure)
	get_viewport().size_changed.connect(measure)
	measure()

func measure() -> void:
	if size.x < 10 or size.y < 10: return
	k = minf(size.y/720.,size.x/1040.)
	ground = (size-Vector2(139,65)*k).round()
	var extent := Vector2.ONE*roundf(266.*k)
	frame = Rect2((ground-extent*Vector2(.5,.883)).round(),extent)
	var density := (get_viewport_transform()*get_global_transform()).get_scale().abs().x
	# The actor uses only whole-size texels. No filtering between pixel clusters.
	var resolution := 332 * clampi(roundi(extent.y*density/332.),1,3)
	if view.size.x != resolution: view.size = Vector2i.ONE*resolution

func cast_role(id: String) -> void:
	if current == id: return
	current = id
	if pawn:
		view.remove_child(pawn)
		pawn.queue_free()
	pawn = Sprite3D.new()
	pawn.name = "Walker"
	pawn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pawn.shaded = false
	pawn.no_depth_test = true
	pawn.position.y = 1.
	pawn.pixel_size = 2.60 / 332.
	pawn.texture = Cast.frame(id,3,0)
	clock = 0.
	pawn.set_meta("key",id)
	pawn.set_meta("walking",true)
	view.add_child(pawn)
	entrance = 1.
	pose()
	queue_redraw()

func pose() -> void:
	var ease := entrance*entrance*entrance
	pawn.position.x = roundf(36.*ease)*pawn.pixel_size
	pawn.rotation.y = -.08 * ease + .006 * sin(clock*1.07)
	var step := int(floor(clock*60.))/7%4
	pawn.texture = Cast.frame(current,3,step)

func _process(delta: float) -> void:
	if not pawn or not is_visible_in_tree(): return
	clock += delta
	entrance = maxf(0.,entrance-delta*2.7)
	pose()
	queue_redraw()

func spark(at: Vector2, r: float, tint: Color) -> void:
	var star := PackedVector2Array()
	for n in 8:
		star.append(at+Vector2.from_angle(n*.25*PI)*r*Vector2(.66,1.)*(.29 if n%2 else 1.))
	draw_colored_polygon(star,tint)

func halo(at: Vector2, radius: Vector2, color: Color) -> void:
	draw_texture_rect(glow,Rect2(at-radius,radius*2.),false,color)

func atmosphere(accent: Color) -> void:
	# Analytic trajectories keep the decor independent from the run's random seed.
	for i in 34:
		var speed := .044+.008*(i%7)
		var u := fposmod(i*.61803+clock*speed,1.)
		var x := .36+.64*fposmod(i*.39127,1.)+.018*sin(clock*.54+i)
		var at := size*Vector2(x,1.-u)
		# Keep the eyes and the profile text clear.
		if at.x < 483.*minf(size.x/1280.,size.y/720.): continue
		var near_face := (Vector2(x,1.-u)-Vector2(.728,.31)).length()
		var weight := sin(PI*u)*smoothstep(.145,.26,near_face)*(.6+.39*cos(i*19.+clock*1.8))
		var r := (1.+i%3*.37)*k
		if weight<.03: continue
		halo(at,Vector2.ONE*r*6.,Color(accent,weight*.47))
		if i%5 == 0: spark(at,r*3.3,Color(HONEY,weight))
		else: draw_circle(at,r,Color(HONEY,weight*.84),true,-1.,true)

func oval(y: float, w: float, h: float, color: Color, outline := 0.) -> void:
	var ring := PackedVector2Array()
	for point in circle: ring.append(Vector2(0,y)+point*Vector2(w,h))
	if outline>0.: draw_polyline(ring,color,outline,true)
	else:
		ring.resize(ring.size()-1)
		draw_colored_polygon(ring,color)

func music_box(accent: Color) -> void:
	halo(Vector2(0,12),Vector2(136,45),Color("#0d0617ed"))
	halo(Vector2(0,-100),Vector2(159,169),Color("#180d24ee"))
	halo(Vector2(0,-81),Vector2(113,122),Color(accent,.31+.05*sin(clock*2.)+.18*entrance))
	oval(13,99,23,INK)
	draw_rect(Rect2(-99,0,198,13),INK)
	oval(11,99,22,TRIM,1.9)
	oval(8,99,22,Color("#d67d51"),.85)
	oval(0,100,23,Color("#482135"))
	oval(0,100,23,TRIM,2.1)
	oval(0,92,19,Color("#762b3c"))
	oval(0,90,18,Color("#ffcb89"),1.)
	for n in 30:
		var phi := clock*.28+n*TAU/30.
		var p := Vector2(cos(phi)*79,sin(phi)*14)
		draw_circle(p,1.8 if n%5==0 else .9,Color(accent,.64),true,-1.,true)
	for i in 13:
		var a := PI*(i+1)/14.
		var p := Vector2(cos(a)*99, sin(a)*22+5.6)
		draw_line(p-Vector2(0,2),p+Vector2(0,2),TRIM,1.,true)
	var gem := Vector2(0,28)
	draw_circle(gem,11.,INK,true,-1.,true)
	draw_arc(gem,10.,0,TAU,32,TRIM,1.5,true)
	spark(gem,8.,accent)
	var gait := cos(clock*TAU*60./14.)
	oval(1,46.+gait*2.,8.,Color("#180b20ac"))
	halo(Vector2(0,1),Vector2(57,10),Color("#100519df"))

func _draw() -> void:
	if not pawn or not frame.has_area(): return
	var tint: Color = SIGNS[current]
	atmosphere(tint)
	draw_set_transform(ground,0.,Vector2.ONE*k)
	music_box(tint)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(view.get_texture(),frame,false)
	for i in 5:
		var t := fposmod(clock*.37+i*.236,1.)
		var at := ground+Vector2((-1. if i%2 else 1.)*(79.+13.*sin(t*PI+i)),-165.*t)*k
		spark(at,k*(3.+3.*i/5.),Color(HONEY,sin(t*PI)*.83))

