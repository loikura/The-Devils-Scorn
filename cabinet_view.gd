extends Control
const Gallery = preload("res://gallery.gd")
const Figure = preload("res://battle_figure.gd")
const District = preload("res://battle_district.gd")
signal submitted(action: String)
var chapter: String
var landmark := "cabinet"
var game
const Stage = preload("res://paper_stage.gd")
var stage
var phase := 0.
var selected := -1
var shelves: Array[Rect2] = []

func _ready() -> void:
	var reflection: bool = game and landmark=="boss" and game.has_finale() and game.all_dead_before_gate()
	stage = Stage.acquire(self, "镜中" if reflection else chapter, "cabinet" if landmark=="cabinet" else "encounter")
	set_process(landmark=="cabinet")
	custom_minimum_size = Vector2(0,134)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP if landmark=="cabinet" else Control.MOUSE_FILTER_IGNORE
	mouse_exited.connect(func(): highlight(-1))

func highlight(index: int) -> void:
	if index==selected: return
	selected=index
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index>=0 and game.can_choose("claim:"+game.road.goods.offers[index]) else Control.CURSOR_ARROW
	queue_redraw()

func slot(at: Vector2) -> int:
	for i in shelves.size():
		if shelves[i].has_point(at): return i
	return -1

func _get_tooltip(at: Vector2) -> String:
	var i := slot(at)
	return game.Road.Goods.DESCRIPTIONS[game.road.goods.offers[i]] if i>=0 else ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion: highlight(slot(event.position))
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var i := slot(event.position)
		if i<0: return
		var action: String = "claim:"+game.road.goods.offers[i]
		if game.can_choose(action):
			accept_event()
			submitted.emit(action)

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	shelves.clear()
	if not stage or not game: return
	if landmark == "cabinet" and game.road and game.road.goods:
		show_counter()
		return
	var main_id: String = game.members[game.leader].get("origin",game.leader) if game.members.has(game.leader) else ""
	var subject: String = {"gate":"guard","toll":"guard","bell_warden":"boss","imp":"imp","pawn":"pawn","dealer":"dealer","court":"judge","grave":"patient","post":"archer","boss":"boss","cart":"smuggler"}.get(landmark,"")
	if landmark=="boss" and game.has_finale():
		subject = main_id if game.all_dead_before_gate() else game.road.finale
	if landmark=="bell_warden":subject=District.GARB.get(chapter,"boss")
	if landmark=="toll":subject="archer"
	stage.scene(self,8.5,.857,.155)
	var standing_y := size.y*.857
	if subject!="":
		var ht := .418 if subject=="imp" else .704 if landmark=="bell_warden" or subject=="boss" or Gallery.FINAL.has(subject) else .553
		if main_id!="": Figure.place(stage,"hero",main_id,Vector2(size.x*.282,standing_y),size.y*.432,1.,0.,false,false,0.,0.)
		Figure.place(stage,"stranger",subject,Vector2(size.x*.715,standing_y),size.y*ht,-1.,0.,false,false,0.,0.)
	elif landmark=="end":
		if main_id!="": Figure.place(stage,"hero",main_id,Vector2(size.x*.5,standing_y),size.y*.53,0.,0.,false,false,0.,0.)
	else:
		var prop: Node3D = stage.scenery("altar" if landmark=="altar" else "gate")
		prop.position = Vector3(1.32,0,4.27)
		prop.scale = Vector3.ONE*.68
		if main_id!="": Figure.place(stage,"hero",main_id,Vector2(size.x*.302,standing_y),size.y*.433,1.,0.,false,false,0.,0.)

func show_counter() -> void:
	var span := size.x
	var height := size.y
	stage.scene(self,9.6,.901,.158)
	preload("res://paper_cabinet.gd").install(stage,stage.focal_height)
	for i in game.road.goods.offers.size():
		var title: String = game.road.goods.offers[i]
		var item := Gallery.item(title)
		var center := Vector2(span*(.5+(i-1)*.2625),height*.425+4.*sin(phase*1.86+i*1.94))
		var zone := Rect2(Vector2(center.x-span*.115,height*.208),Vector2(span*.23,height*.645))
		shelves.append(zone)
		var affordable: bool = game.can_choose("claim:"+title)
		if item:
			for j in 6:
				var angle: float = (phase*.37+j*TAU/6.)+i
				var flare := center+Vector2(cos(angle),sin(angle))*(height*.172)
				var boost := .5+.5*sin(phase*3.1+j)
				var spark := Color("#ffc67a",boost*(.94 if selected==i else .41))
				draw_line(flare-Vector2(0,6),flare+Vector2(0,6),spark,1.2,true)
				draw_line(flare-Vector2(3,0),flare+Vector2(3,0),spark,1.2,true)
			var extent := item.get_size()*minf(span*.165/item.get_width(),height*.30/item.get_height())
			if selected==i and affordable: extent*=1.07
			var rect := Rect2(center-extent*.5,extent)
			draw_texture_rect(item,Rect2(rect.position+Vector2(5,6),rect.size),false,Color("#0e0c14a0"))
			draw_texture_rect(item,rect,false,Color.WHITE if affordable else Color("#8c8185"))
		var text: String = get_node("/root/Preferences").word(title)
		var baseline := height*.788+span*.011+8.
		var point := Vector2(center.x-span*.106,baseline)
		var font_size := clampi(roundi(height*.041),15,22)
		draw_string_outline(ThemeDB.fallback_font,point,text,HORIZONTAL_ALIGNMENT_CENTER,span*.212,font_size,5,Color("#17131b"))
		draw_string(ThemeDB.fallback_font,point,text,HORIZONTAL_ALIGNMENT_CENTER,span*.212,font_size,Color("#ffd394") if selected==i else Color("#f2e1c4"))
