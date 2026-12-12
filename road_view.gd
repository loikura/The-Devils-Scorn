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
var travellers: Array[String] = []
const Stage = preload("res://paper_stage.gd")
const PEOPLE := {"imp":"imp","toll":"guard","bell_warden":"boss","dealer":"dealer","pawn":"pawn","gate":"guard","boss":"boss","cart":"smuggler"}
const NEAR_SIDE := ["cache","dealer","ash","imp","court","pawn","bell_warden"]
const HEIGHT := {"post":5.4,"cart":3.4,"gate":3.6,"boss":3.6,"fork_out":3.6,"cabinet":2.95,"dealer":2.95,"inn":5.0,"fork_rest":5.0,"court":4.1,"pawn":4.1}
var stage
var footprints := {}
var facing := .49
var walking := false
var gait_direction := Vector2.RIGHT
var lens := 1.
var mirror := false
var drag := false
var target_depth := 0.0
@onready var prefs = get_node("/root/Preferences")

func _ready() -> void:
	var fork: bool = not ("chapter" in road)
	stage = Stage.acquire(self, "借火驿道" if fork else road.chapter,"fork" if fork else "road")
	for old in stage.props.values(): old.visible = false
	for old in stage.cast.values(): old.visible = false
	for stop in road.STOPS:
		if not road.visible_on_map(stop): continue
		var x := float(road.STOPS[stop])*Stage.STEP
		stage.scenery(stop).position = Vector3(x,0,0)
		if PEOPLE.has(stop):
			var id: String = PEOPLE[stop]
			if stop == "boss" and not fork and road.finale != "":
				id = travellers[0] if mirror and not travellers.is_empty() else road.finale
			var npc: Node3D = stage.actor(stop,id)
			npc.position = Vector3(x,.02,3.4 if stop in NEAR_SIDE else -3.45)
			npc.rotation.y = -.46
			npc.scale = Vector3.ONE*(.75 if stop=="imp" else 1.08)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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

func zoom_factor() -> float:
	return clampf(minf(size.y/290.,size.x/734.)*lens,.70,3.4)

func project_ground(pos: Vector2) -> Vector2:
	var camera_space := (pos - Vector2(road.x,road.depth * 60.)).rotated(-road.heading)
	return Vector2(size.x * 0.5,size.y * 0.635) + Vector2(camera_space.x,camera_space.y * Stage.PITCH)*zoom_factor()

func ground_at(pixel: Vector2) -> Vector2:
	var delta := pixel - Vector2(size.x * 0.5,size.y * 0.635)
	return (Vector2(delta.x,delta.y / Stage.PITCH)/zoom_factor()).rotated(road.heading) + Vector2(road.x,road.depth * 60.)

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
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		lens = clampf(lens*(1.14 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.14),.74,1.85)
		accept_event()
		queue_redraw()
		return
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		drag = event.pressed
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus()
		accept_event()
		var stop: String = road.nearby()
		# The last painted stop is in front when two landmarks overlap.
		var ordered := footprints.keys()
		ordered.reverse()
		for key in ordered:
			var site := str(key).trim_prefix("npc/")
			if not footprints[key].has_point(event.position) or not road.accessible(site): continue
			if stop==site: interact()
			else: walk_to(site)
			return
		if stop != "":
			var anchor := project_ground(Vector2(road.STOPS[stop],0))
			if Rect2(anchor-Vector2(64,105)*zoom_factor(),Vector2(128,125)*zoom_factor()).has_point(event.position):
				interact()
				return
		for place in road.STOPS:
			if not road.accessible(place): continue
			var mark := project_ground(Vector2(road.STOPS[place],0.))
			if Rect2(mark-Vector2(26,66)*zoom_factor(),Vector2(52,74)*zoom_factor()).has_point(event.position):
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
		var motion := Vector2(road.x-before,(road.depth-before_depth)*60.)
		facing = atan2(motion.x,motion.y)
		gait_direction = motion.normalized()
		walking = true
		stride += motion.length()*.068
		_update_prompt()
		queue_redraw()
	else:
		if walking:
			walking = false
			queue_redraw()
		if movement == Vector2.ZERO: set_process(false)

func marker(id: String, at: Vector2, zoom: float, labels: Array[Rect2]) -> void:
	var available: bool = road.accessible(id)
	var title: String = prefs.word(road.stop_name(id))
	var span := ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var bounds := Rect2(at-Vector2(span*.5+13.,13.),Vector2(span+26.,27.))
	if bounds.end.x<0 or bounds.position.x>size.x: return
	bounds.position = bounds.position.clamp(Vector2(6.,5.),size-bounds.size-Vector2(6.,5.)).round()
	for other in labels:
		if other.grow(3.).intersects(bounds):
			bounds.position.y = other.end.y+5
	if bounds.end.y > size.y: return
	labels.append(bounds)
	var nearest: bool = road.nearby()==id
	var tint := Color("#fff0cb") if nearest else (Color("#fbe3bc") if available else Color("#bab2bb"))
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(12)
	plate.set_border_width_all(1)
	plate.border_color = Color("#ffdea2") if nearest else Color("#dec18c8a")
	plate.bg_color = Color("#8b3844") if nearest else Color("#221b2ade")
	draw_style_box(plate,bounds)
	var center := bounds.get_center()
	var end := Vector2(at.x,at.y+14.)
	if end.y > bounds.end.y+6.: draw_line(Vector2(center.x,bounds.end.y),end,Color(INK,.5),1.8,true)
	draw_string(ThemeDB.fallback_font,bounds.position+Vector2(0,19),title,HORIZONTAL_ALIGNMENT_CENTER,bounds.size.x,15,tint)
	if available:
		var floor_pos := at+Vector2(0,(float(HEIGHT.get(id,2.15))*.907/Stage.STEP+15)*zoom)
		var radius := clampf(zoom*46.,29.,115.)
		footprints[id] = Rect2(at-Vector2(radius,0),Vector2(2.*radius,floor_pos.y-at.y+zoom*17)).merge(bounds)

func _draw() -> void:
	if not road or not stage: return
	var zoom := zoom_factor()
	stage.track(self,road,zoom)
	for i in party_size:
		var id := travellers[i] if i<travellers.size() else "scavenger"
		var puppet: Node3D = stage.actor("ally"+str(i),id)
		var trail := -gait_direction*float(i)*1.36+gait_direction.orthogonal()*.44*float(i%2)
		puppet.position = Vector3(road.x*Stage.STEP+trail.x,.035,clampf(road.depth*60.*Stage.STEP+trail.y,-4.65,4.65))
		puppet.rotation.y = facing
		puppet.scale = Vector3.ONE*1.18
		puppet.set_meta("walking",walking)
	footprints.clear()
	var anchors := []
	for stop in road.STOPS:
		if not road.visible_on_map(stop): continue
		var z := 5.74 if stop in NEAR_SIDE else -6.27
		var ground := project_ground(Vector2(road.STOPS[stop],z/Stage.STEP))
		if ground.x < -65 or ground.x > size.x+65 or ground.y < -20 or ground.y > size.y+85: continue
		var at := ground-Vector2(0,(float(HEIGHT.get(stop,2.15))*.907/Stage.STEP+15)*zoom)
		anchors.append([at.y,at,stop])
	anchors.sort_custom(func(a,b):return a[0]<b[0])
	var labels: Array[Rect2] = []
	for pair in anchors:
		var stop: String = pair[2]
		marker(stop,pair[1],zoom,labels)
		if PEOPLE.has(stop) and road.accessible(stop):
			var foot := project_ground(Vector2(road.STOPS[stop],(3.4 if stop in NEAR_SIDE else -3.45)/Stage.STEP))
			footprints["npc/"+stop] = Rect2(foot-Vector2(24,57)*zoom,Vector2(48,61)*zoom)
