extends Control
## Atlas over the live diorama. Only its buttons handle events; Escape, F1
## and gameplay input belong to the enclosing survey scene.
signal selected(id:String)
const Places=preload("res://future/places.gd")
const Gallery=preload("res://gallery.gd")
const HEADERS=["普通章节","岔路与驿站","终章与镜像","礼拜堂与遭遇"]
const IVORY=Color("fff0cc")
const GOLD=Color("d9b879")
const INK=Color("151622")
const PALE=Color("d8d6dd")
var current:=Places.SOLAR
var rows:Dictionary={}
var groups:Array=[[],[],[],[]]
var leave:Button
var brush:Font
var fade:GradientTexture2D
var floor_fade:GradientTexture2D
var k:=1.
var margin:=Vector2.ZERO
var hover:Button
var order:Array=[]
var columns:Array=[[],[]]

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brush=Gallery.display_font()
	fade=wash(false,PackedFloat32Array([0.,.61,.74,.86,1.]),PackedColorArray([
		Color("0c101efc"),Color("111527f9"),Color("111527ec"),Color("191a2c99"),Color("191a2c00")]))
	floor_fade=wash(true,PackedFloat32Array([0.,.55,1.]),PackedColorArray([
		Color("12152700"),Color("0c101eaa"),Color("090d19f9")]))
	for id in Places.names():
		var group:=0
		if id in Places.REST:group=1
		elif id==Places.HALL or id in Places.LOCAL:group=3
		elif id==Places.MIRROR or id in Places.C.FINALS:group=2
		var b:=make_button(id)
		b.pressed.connect(enter.bind(id))
		rows[id]=b
		groups[group].append(b)
		columns[group%2].append(b)
	leave=make_button("退出巡游")
	leave.pressed.connect(exit_atlas)
	wire_keys()
	resized.connect(layout)
	layout()
	focus_place(current)

func wash(vertical:bool,at:PackedFloat32Array,colors:PackedColorArray)->GradientTexture2D:
	var t:=GradientTexture2D.new()
	t.gradient=Gradient.new()
	t.gradient.offsets=at
	t.gradient.colors=colors
	t.width=1 if vertical else 512
	t.height=256 if vertical else 1
	t.fill_from=Vector2.ZERO
	t.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	return t

func make_button(title:String)->Button:
	var b:=Button.new()
	b.text=title
	b.name="Place_"+title
	b.clip_text=true
	b.focus_mode=Control.FOCUS_ALL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.flat=true
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for state in ["font","font_hover","font_focus","font_pressed","font_hover_pressed"]:
		b.add_theme_color_override(state+"_color",Color.TRANSPARENT)
	for state in ["normal","hover","focus","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.mouse_entered.connect(highlight.bind(b))
	b.mouse_exited.connect(unhighlight.bind(b))
	b.focus_entered.connect(key_hint)
	b.focus_exited.connect(queue_redraw)
	b.button_down.connect(queue_redraw)
	b.button_up.connect(queue_redraw)
	order.append(b)
	add_child(b)
	return b

func key_hint()->void:
	hover=null
	queue_redraw()

func highlight(b:Button)->void:
	hover=b
	queue_redraw()

func unhighlight(b:Button)->void:
	if hover==b:hover=null
	queue_redraw()

func wire_keys()->void:
	for i in order.size():
		var b:Button=order[i]
		b.focus_next=b.get_path_to(order[(i+1)%order.size()])
		b.focus_previous=b.get_path_to(order[i-1])
	for col in 2:
		var buttons:Array=columns[col]
		for i in buttons.size():
			var b:Button=buttons[i]
			var side:Button=columns[1-col][mini(i,columns[1-col].size()-1)]
			b.focus_neighbor_left=b.get_path_to(side)
			b.focus_neighbor_right=b.get_path_to(side)
			b.focus_neighbor_top=b.get_path_to(buttons[i-1] if i>0 else leave)
			b.focus_neighbor_bottom=b.get_path_to(buttons[i+1] if i<buttons.size()-1 else leave)
	leave.focus_neighbor_top=leave.get_path_to(columns[1][-1])
	leave.focus_neighbor_bottom=leave.get_path_to(columns[0][0])
	leave.focus_neighbor_left=leave.get_path_to(columns[1][-1])
	leave.focus_neighbor_right=leave.get_path_to(columns[0][0])

func layout()->void:
	k=minf(size.x/1280.,size.y/720.)
	if k<=0.:return
	margin=((size-Vector2(1280,720)*k)*Vector2(.20,.50)).round()
	for group in 4:
		var base:=Vector2(45+group%2*224,136 if group<2 else 465)
		for i in groups[group].size():
			var b:Button=groups[group][i]
			b.add_theme_font_size_override("font_size",maxi(1,roundi(17*k)))
			b.position=(margin+(base+Vector2(0,i*28))*k).round()
			b.size=(Vector2(213,28)*k).round()
	leave.position=(size-Vector2(174,70)*k).round()
	leave.add_theme_font_size_override("font_size",maxi(1,roundi(17*k)))
	leave.size=(Vector2(136,39)*k).round()
	queue_redraw()

func focus_place(id:String=Places.SOLAR)->void:
	current=id if id in Places.names() else Places.SOLAR
	hover=null
	show()
	if rows.has(current) and is_visible_in_tree():rows[current].grab_focus()
	queue_redraw()

func enter(id:String)->void:
	current=id
	queue_redraw()
	selected.emit(id)

func exit_atlas()->void:
	get_tree().quit()

func label(at:Vector2,words:String,px:int,tint:Color,style:Font=null)->void:
	draw_string(style if style else get_theme_default_font(),at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func star(c:Vector2,r:float,ink:Color)->void:
	var points:=PackedVector2Array()
	for i in 8:points.append(c+Vector2.from_angle(i*PI*.25)*r*(.27 if i%2 else 1.))
	draw_colored_polygon(points,ink)

func eclipse(at:Vector2,r:float)->void:
	draw_circle(at,r,GOLD)
	draw_circle(at+Vector2(r*.21,-r*.10),r*.90,INK)
	draw_arc(at,r*1.28,-PI*.34,PI*1.42,64,GOLD,1.,true)
	for i in 24:
		var v:=Vector2.from_angle(TAU*i/24.)
		draw_line(at+v*r*1.44,at+v*r*(1.76 if i%3==0 else 1.55),GOLD,1.,true)
	star(at+Vector2(r*.84,-r*.73),r*.52,IVORY)

func orrery()->void:
	# Let the scale reach both edges even on a tall or 4:3 screen.
	var c:=Vector2(-154,360)
	const R:=696.
	var sweep:=asin(clampf((size.y/k*.5+9.)/(R-6.),0.,1.))
	for delta in [-6.,0.,13.]:
		draw_arc(c,R+delta,-sweep,sweep,112,Color("eac28066" if delta==0 else "c49f6130"),1.,true)
	var marks:=floori(sweep/.014)
	for i in range(-marks,marks+1):
		var v:=Vector2.from_angle(i*.014)
		var extent:=5. if i%5 else 12.
		draw_line(c+v*R,c+v*(R+extent),Color("e6be7a54"),1.,true)
	for a in [-.449,-.214,.016,.286,.453]:
		var at:=c+Vector2.from_angle(a)*R
		draw_circle(at,5.,Color("121320"))
		draw_arc(at,6.,0.,TAU,24,Color("c8ae7372"),1.,true)
		star(at,8.,GOLD)
	# A small fixed constellation above the directory rather than a spray
	# of random dust in front of the text.
	var points:=PackedVector2Array([Vector2(329,66),Vector2(361,40),Vector2(394,51),Vector2(437,35),Vector2(412,73),Vector2(394,51)])
	draw_polyline(points,Color("dfb7764c"),1.,true)
	for i in points.size():
		if i==3 or i==1:star(points[i],5.,GOLD)
		else:draw_circle(points[i],2.,Color("d8b681a5"))

func marker(pos:Vector2)->void:
	draw_circle(pos,7.,IVORY)
	draw_circle(pos+Vector2(1,-1),6.,Color("7b372e"))
	draw_circle(pos+Vector2(2,-1),4.6,INK)
	star(pos+Vector2(5,-4),4.,IVORY)

func keycap(pos:Vector2,key:String,action:String,width:float)->void:
	draw_rect(Rect2(pos.x,pos.y-16,width,21),Color("111120af"))
	draw_rect(Rect2(pos.x,pos.y-16,width,21),Color("d2bc8e94"),false,1.)
	var font:=get_theme_default_font()
	draw_string(font,pos+Vector2(0,0),key,HORIZONTAL_ALIGNMENT_CENTER,width,14,IVORY)
	label(pos+Vector2(width+9,1),action,16,PALE)

func _draw()->void:
	if not leave or k<=0.:return
	var w:=size.x/k
	var h:=size.y/k
	var inset:=margin/k
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	draw_texture_rect(fade,Rect2(0,0,670+inset.x*1.35,h),false)
	draw_texture_rect(floor_fade,Rect2(0,h-162,w,162),false)
	draw_set_transform(margin,0.,Vector2.ONE*k)
	orrery()
	eclipse(Vector2(69,58),18.)
	label(Vector2(111,72),"巡游图录",39,IVORY,brush)
	draw_rect(Rect2(281,37,24,44),Color("972f34"))
	draw_rect(Rect2(283,39,20,40),Color("f9c78a"),false,1.)
	label(Vector2(285,56),"免",16,IVORY,brush)
	label(Vector2(285,74),"战",16,IVORY,brush)
	for group in 4:
		var p:=Vector2(46+group%2*224,121 if group<2 else 450)
		label(p,HEADERS[group],19,GOLD)
		var from:=p+Vector2(HEADERS[group].length()*19+13,-7)
		draw_line(from,p+Vector2(202,-7),Color("b992605f"),1.)
		star(p+Vector2(203,-7),4.,GOLD)
	var hot:Control=hover if hover else get_viewport().gui_get_focus_owner()
	for id in rows:
		var b:Button=rows[id]
		var here:bool=id==current
		var p:Vector2=(b.position-margin)/k
		if hot==b:
			var tint:=Color("daab6963") if not b.button_pressed else Color("a13c40aa")
			var faint:=Color(tint,0.)
			draw_polygon(PackedVector2Array([p,p+Vector2(209,0),p+Vector2(209,28),p+Vector2(0,28)]),PackedColorArray([tint,faint,faint,tint]))
			draw_line(p+Vector2(0,3),p+Vector2(0,25),GOLD,2.)
			marker(p+Vector2(17,14))
		elif here:star(p+Vector2(17,14),6.,GOLD)
		else:
			draw_rect(Rect2(p+Vector2(16,12),Vector2(2,4)),Color("a79390"))
			draw_rect(Rect2(p+Vector2(15,13),Vector2(4,2)),Color("a79390"))
		label(p+Vector2(34,20),id,18,IVORY if hot==b else (GOLD if here else PALE))
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*k)
	var origin:Vector2=leave.position/k
	draw_line(origin,origin+Vector2(136,0),GOLD,1.)
	draw_line(origin+Vector2(0,39),origin+Vector2(136,39),GOLD,1.)
	if hot==leave:draw_rect(Rect2(origin,Vector2(136,39)),Color("9d435b88"))
	star(origin+Vector2(17,20),6.,GOLD)
	label(origin+Vector2(38,26),leave.text,18,IVORY)
	var left:=w-723
	keycap(Vector2(left,h-61),"WASD","或点击移动",58.)
	keycap(Vector2(left+188,h-61),"Shift","奔跑",48.)
	keycap(Vector2(left+317,h-61),"滚轮","缩放",41.)
	if current!=Places.HALL:keycap(Vector2(left+430,h-61),"Q / R","转向",47.)
	keycap(Vector2(left,h-28),"Esc / F1","目录",77.)
	keycap(Vector2(left+188,h-28),"V","俯瞰",27.)
	keycap(Vector2(left+317,h-28),"F4","隐藏界面",34.)

