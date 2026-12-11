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
var last_stop := "-"
var stride := 0.0
var party_size := 1
@onready var prefs = get_node("/root/Preferences")

func _ready() -> void:
	custom_minimum_size = Vector2(0, 275)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	set_process(false)
	_update_prompt()

func camera_left() -> float:
	return clampf(road.x - size.x * 0.40, 0, maxf(0, road.limit() + 140 - size.x))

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

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_inside_tree(): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("journey_interact"):
			get_viewport().set_input_as_handled()
			interact()
		elif event.is_action_pressed("journey_walk_left") or event.is_action_pressed("journey_walk_right"):
			destination = -1
			set_process(true)
			get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus()
		accept_event()
		var target := clampf(camera_left() + event.position.x, 30., road.limit())
		if not road.nearby().is_empty() and absf(target - road.STOPS[road.nearby()]) < 45:
			interact()
		else:
			destination = target
			set_process(true)

func _process(delta: float) -> void:
	var axis := int(Input.is_action_pressed("journey_walk_right")) - int(Input.is_action_pressed("journey_walk_left"))
	var before: float = road.x
	if axis:
		road.x = clampf(before + axis * WALK_SPEED * delta, 30, road.limit())
	elif destination >= 0:
		road.x = move_toward(before, destination, WALK_SPEED * delta)
		if is_equal_approx(road.x, destination): destination = -1
	if before != road.x:
		var blocker: String = road.crossed_blocker(before,road.x)
		if not blocker.is_empty():
			road.x = road.STOPS[blocker]
			destination = -1
			set_process(false)
			entered.emit("visit:"+blocker)
			return
		stride += absf(before - road.x) * .08
		_update_prompt()
		queue_redraw()
	else:
		set_process(false)

func caption(x: float, y: float, words: String, color := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x - 76, y), prefs.word(words), HORIZONTAL_ALIGNMENT_CENTER, 152, 15, color)

func _draw() -> void:
	if road == null: return
	var left := camera_left()
	draw_rect(Rect2(Vector2.ZERO, size), Color("#303b49"))
	for layer in 2:
		var step := 160. - layer * 37.
		var scroll := fmod(left * (0.2 + layer * .22), step)
		for i in range(-1, ceili(size.x / step) + 1):
			var x := i * step - scroll
			var top := 66. + layer * 39.
			draw_colored_polygon(PackedVector2Array([Vector2(x-40,GROUND),Vector2(x+43,top),Vector2(x+step+15,GROUND)]), Color("#394450") if layer == 0 else Color("#29333d"))
	draw_rect(Rect2(0, GROUND, size.x, size.y-GROUND), INK)
	draw_line(Vector2(0, GROUND), Vector2(size.x, GROUND), Color("#b39772"), 2)
	for stop in road.STOPS:
		if not road.visible_on_map(stop): continue
		var x: float = road.STOPS[stop] - left
		if x < -85 or x > size.x+85: continue
		var tint := LAMP if road.accessible(stop) else Color("#838891")
		if stop == "cart":
			draw_rect(Rect2(x-44,GROUND-51,88,32), Color("#805e49"))
			for wheel in [-27,27]: draw_circle(Vector2(x+wheel,GROUND-13),13, INK)
			draw_line(Vector2(x-44,GROUND-51),Vector2(x+44,GROUND-51),tint,4)
		elif stop == "cache":
			draw_rect(Rect2(x-17,GROUND-24,34,23), Color("#826d55"))
		else:
			for side in [-1,1]: draw_rect(Rect2(x+side*38-4,GROUND-76,9,76),INK)
			draw_rect(Rect2(x-47,GROUND-84,94,10),tint)
		var title: String = road.stop_name(stop)
		if stop == "cart" and not road.closed.is_empty(): title = road.closed
		if stop == "cache" and road.cached: title = "空行囊"
		caption(x, GROUND-97, title, tint)
	var px: float = road.x - left
	for i in range(1, party_size):
		var fx := px - i*20
		draw_circle(Vector2(fx,GROUND-32),6,Color("#8ba0a4"))
		draw_colored_polygon(PackedVector2Array([Vector2(fx,GROUND-27),Vector2(fx-8,GROUND-2),Vector2(fx+8,GROUND-2)]),Color("#78858b"))
	draw_circle(Vector2(px,GROUND-40),8,LAMP)
	draw_colored_polygon(PackedVector2Array([Vector2(px,GROUND-34),Vector2(px-11,GROUND-8),Vector2(px+10,GROUND-8)]),Color("#b3a394"))
	var sway := sin(stride)*4
	for leg in [-1,1]:
		draw_line(Vector2(px,GROUND-12),Vector2(px+leg*(5+sway),GROUND),LAMP,3)
	caption(px, GROUND+29, "队伍", LAMP)
