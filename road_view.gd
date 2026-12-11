extends Control
## Moving the party never rebuilds encounter UI or advances the run RNG.
signal entered(action: String)
signal prompt_changed(text: String)
const WALK_SPEED := 355.0
const GROUND := 202.0
const INK := Color("#19202a")
const LAMP := Color("#e6bc78")
var road
var destination := -1.0
var walk_stop := ""
var last_stop := "-"
var stride := 0.0
var party_size := 1
var drag := false
var target_depth := 0.0
@onready var prefs = get_node("/root/Preferences")

func _ready() -> void:
	custom_minimum_size = Vector2(0, 275)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	set_process(false)
	_update_prompt()

func walk_to(stop: String) -> void:
	if not road.accessible(stop): return
	walk_stop = stop
	destination = road.STOPS[stop]
	target_depth = 0.
	set_process(true)

func interact() -> void:
	var stop: String = road.nearby()
	if is_inside_tree() and not stop.is_empty():
		destination = -1
		set_process(false)
		entered.emit("visit:" + stop)

func _update_prompt() -> void:
	var stop: String = road.nearby()
	if stop != last_stop:
		last_stop = stop
		prompt_changed.emit(prefs.t("靠近地点后互动","Approach a landmark") if stop.is_empty() else prefs.t("互动 · ","Interact · ") + prefs.word(road.stop_name(stop)))

func project_ground(pos: Vector2) -> Vector2:
	var camera_space := (pos - Vector2(road.x,road.depth * 60.)).rotated(-road.heading)
	return Vector2(size.x * 0.5,size.y * 0.58) + Vector2(camera_space.x,camera_space.y * 0.55)

func ground_at(pixel: Vector2) -> Vector2:
	var delta := pixel - Vector2(size.x * 0.5,size.y * 0.58)
	return Vector2(delta.x,delta.y / 0.55).rotated(road.heading) + Vector2(road.x,road.depth * 60.)

func orbit(angle: float) -> void:
	road.heading = wrapf(road.heading+angle,-PI,PI)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed: drag = false
	if event is InputEventMouseMotion and drag:
		orbit(-event.relative.x * 0.008)
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("journey_interact"):
			get_viewport().set_input_as_handled()
			interact()
		elif event.keycode == KEY_Q: orbit(-PI/8.)
		elif event.keycode == KEY_R: orbit(PI/8.)
		elif event.is_action_pressed("journey_walk_left") or event.is_action_pressed("journey_walk_right") or event.keycode in [KEY_W,KEY_S]:
			walk_stop = ""
			destination = -1
			set_process(true)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton: return
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		drag = event.pressed
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus()
		accept_event()
		var stop: String = road.nearby()
		if stop != "":
			var anchor := project_ground(Vector2(road.STOPS[stop],0))
			if Rect2(anchor-Vector2(64,105),Vector2(128,125)).has_point(event.position):
				interact()
				return
		for place in road.STOPS:
			if not road.accessible(place): continue
			var mark := project_ground(Vector2(road.STOPS[place],0.))
			if Rect2(mark-Vector2(26,66),Vector2(52,74)).has_point(event.position):
				walk_to(place)
				return
		walk_stop = ""
		var world := ground_at(event.position)
		destination = clampf(world.x,30.,road.limit())
		target_depth = clampf(world.y / 60.,-2.,2.)
		set_process(true)

func _process(delta: float) -> void:
	var axis := Input.get_axis("journey_walk_left","journey_walk_right")
	var forward := int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var before: float = road.x
	var before_depth: float = road.depth
	var position_2d := Vector2(road.x,road.depth * 60.)
	var movement := Vector2(axis,forward).normalized().rotated(road.heading)
	if movement != Vector2.ZERO:
		position_2d += movement * WALK_SPEED * delta
	elif destination >= 0:
		var goal := Vector2(destination,target_depth * 60.)
		position_2d = position_2d.move_toward(goal,WALK_SPEED*delta)
		if position_2d.is_equal_approx(goal): destination = -1
	road.x = clampf(position_2d.x,30.,road.limit())
	road.depth = clampf(position_2d.y / 60.,-2.,2.)
	var blocker: String = road.crossed_blocker(before,road.x)
	if blocker != "":
		road.x = road.STOPS[blocker]
		road.depth = 0.
		destination = -1
		set_process(false)
		entered.emit("visit:"+blocker)
		return
	if not walk_stop.is_empty() and destination < 0:
		var arrival := walk_stop
		walk_stop = ""
		set_process(false)
		if road.nearby() == arrival:
			entered.emit("visit:"+arrival)
			return
	if before != road.x or before_depth != road.depth:
		stride += before_depth-road.depth + absf(before-road.x)*0.08
		_update_prompt()
		queue_redraw()
	elif movement == Vector2.ZERO: set_process(false)

func block(center: Vector2, extent: Vector2, height: float, tint: Color) -> void:
	var base := PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		base.append(project_ground(center + corner * extent * 0.5))
	var roof := PackedVector2Array()
	for p in base: roof.append(p - Vector2(0,height))
	for i in 4:
		var j := (i+1)%4
		if base[j].x < base[i].x - 0.01:
			draw_colored_polygon(PackedVector2Array([base[i],base[j],roof[j],roof[i]]),tint.darkened(0.18 if i%2 else 0.35))
	draw_colored_polygon(roof,tint)

func caption(at: Vector2, value: String, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font,at-Vector2(94,0),prefs.word(value),HORIZONTAL_ALIGNMENT_CENTER,188,15,tint)

func _draw() -> void:
	if not road: return
	preload("res://woodcut.gd").skyline(self,road.heading,road.chapter if "chapter" in road else "")
	var end := float(road.limit())+160.
	for z in [-145.,145.]:
		draw_line(project_ground(Vector2(0,z)),project_ground(Vector2(end,z)),Color("#645c53"),2)
	var pieces := []
	for stop in road.STOPS:
		if road.visible_on_map(stop):
			var pos := Vector2(road.STOPS[stop],0)
			var anchor := project_ground(pos)
			if Rect2(Vector2(-100,-30),size+Vector2(200,150)).has_point(anchor):
				pieces.append([anchor.y,pos,stop])
	for i in party_size:
		var pos := Vector2(road.x-20.*i,road.depth*60.+8.*i)
		pieces.append([project_ground(pos).y,pos,"party"])
	pieces.sort_custom(func(a,b): return a[0]<b[0])
	for piece in pieces:
		var pos: Vector2 = piece[1]
		var anchor := project_ground(pos)
		var id: String = piece[2]
		if id == "party":
			preload("res://woodcut.gd").traveler(self,anchor,Color("#866878"),1.0,stride)
		elif id == "cabinet":
			preload("res://woodcut.gd").cabinet(self,anchor,0.78)
			caption(anchor-Vector2(0,76),road.stop_name(id),LAMP)
		elif id == "cart":
			for z in [-18.,18.]: draw_line(project_ground(pos+Vector2(-88,z)),project_ground(pos+Vector2(88,z)),Color("#9b8c75"),3)
			block(pos,Vector2(108,34),32,Color("#515a5b"))
			block(pos+Vector2(-34,0),Vector2(28,36),55,Color("#69615c"))
			block(pos+Vector2(34,0),Vector2(12,12),57,Color("#323638"))
			caption(anchor-Vector2(0,72),road.stop_name(id),LAMP)
		else:
			var small := id in ["watch","ash","cache"]
			block(pos,Vector2(20,14) if small else Vector2(44,26),14 if small else 44,Color("#685e52"))
			caption(anchor-Vector2(0,30 if small else 60),road.stop_name(id),LAMP if road.accessible(id) else Color("#8d8981"))
