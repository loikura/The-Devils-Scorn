extends "res://main.gd"
## Real in-game controls and outcomes with an in-memory-only run.
const Fixtures = preload("res://review_fixtures.gd")
signal return_requested
signal reset_requested
var queued_move := ""
var move_at_ms := 0.
var rehearsal := ""
var current_map
var warp := 0
var help: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Intentionally skip Main.new_run() and both of its on-disk pawn ledgers.
	default_dock=dock.get_theme_stylebox("panel")
	add_child(note)
	note.hide()
	add_child(score)
	notes.item_rect_changed.connect(dock.queue_redraw)
	draw_screen()
	set_process(not queued_move.is_empty())

func _process(delta: float) -> void:
	move_at_ms += delta
	if move_at_ms < .76: return
	set_process(false)
	if queued_move.is_empty(): return
	var trigger := queued_move
	queued_move = ""
	if game.can_choose(trigger): act(trigger)

func new_run() -> void:
	reset_requested.emit()

func return_to_menu() -> void:
	return_requested.emit()

# The legacy fixture has no live inventory/pause layer. Its host owns
# navigation and pause state and renders its own diagnostics.
func restore_field()->void:
	note.hide()

func roaming()->bool:
	return false

func draw_screen() -> void:
	current_map = null
	super.draw_screen()
	# Never expose live-world journals/settings or the route back into Start.
	toolbar.hide()
	if not rehearsal.is_empty() and game.stage == Run.Stage.BATTLE:
		var replay := button_line("重演",new_run,toolbar)
		replay.tooltip_text = rehearsal
		toolbar.show()
	if game.stage in [Run.Stage.ROAD,Run.Stage.FORK] and game.members.size() > 0:
		world.anchor_bottom = 1.
		dock.hide()
	else:
		world.anchor_bottom = .75
		dock.anchor_top = world.anchor_bottom
		dock.show()

func act(id: String) -> void:
	# Skip Main.act's disk write on pledge/redeem. The actual in-memory
	# Market chooses and settles the transaction, including its inventory.
	queued_move = ""
	set_process(false)
	combat_category = ""
	if game.choose(id):
		prefs.play_action(id)
		draw_screen()

func show_road() -> void:
	var area = Fixtures.free_map(game)
	var map := RoadView.new()
	current_map = map
	map.road = area
	map.party_size = game.members.size()
	for id in game.members: map.travellers.append(game.members[id].get("origin",id))
	# No 'entered' callback or encounter commands exist on the survey map.
	place_scene(map)
	var row := HBoxContainer.new()
	world.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	row.offset_left = 14
	row.offset_top = -52
	row.offset_bottom = -12
	for i in 3:
		var b := button_line(["入口","中段","出口"][i],jump_to.bind(i),row)
		b.custom_minimum_size.x = 76
	if game.road.chapter == Fixtures.GRAVE and game.stage == Run.Stage.ROAD:
		button_line("进入守夜礼拜堂",act.bind("enter_chapel"),row)
	help = Label.new()
	help.text = "   WASD 移动    Q / R 环视    滚轮缩放"
	help.add_theme_color_override("font_outline_color",Color("#151221"))
	help.add_theme_constant_override("outline_size",5)
	row.add_child(help)

func jump_to(index: int) -> void:
	if not is_instance_valid(current_map): return
	warp = index
	var area = current_map.road
	var fork: bool = game.stage == Run.Stage.FORK
	var spot: String = (["","fork_rest","fork_out"] if fork else ["","gate","boss"])[index]
	var x := 45. if fork else 70.
	var destination := Vector2(x,area.trail.datum(x)) if spot == "" else Vector2(area.site(spot))
	area.set_point(destination)
	current_map.walk_stop = ""
	current_map.destination = -1.
	current_map.walking = false
	current_map.set_process(false)
	current_map.queue_redraw()
