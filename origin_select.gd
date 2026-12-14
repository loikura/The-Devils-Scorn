extends Control
## One live portrait per origin. Thumbnails are cropped from the same scene
## so that hair, costume and face never change between the two views.
const Gallery = preload("res://gallery.gd")
const Roles = preload("res://core/characters.gd")
const Ribbon = preload("res://title_button.gd")
const GOLD := Color("#eab878")
const PAPER := Color("#ffe6c2")
const INK := Color("#211423")
const FACES := {
	"scavenger":Vector3(.757,.324,.622), "sheriff":Vector3(.745,.297,.58),
	"thief":Vector3(.725,.353,.603), "pacifist":Vector3(.725,.34,.59),
	"judge":Vector3(.727,.244,.48), "patient":Vector3(.72,.385,.59),
	"swindler":Vector3(.726,.349,.618), "plague":Vector3(.645,.421,.675)
}
const INTRO := {
	"scavenger":["带着 1–3 件随机物品出发。\n运气够好，里面还藏着恶魔的礼物。","Begin with 1–3 random items. A lucky find might even be a devil’s gift."],
	"sheriff":["把警徽往货箱上一放，\n就能逮捕走私犯，没收整箱货物。","Show your badge to arrest the smuggler and seize the entire shipment."],
	"thief":["戴着盗贼手套出发。偷窃失手能保住命，\n罚金和其他代价一分也少不了。","Start with thief’s gloves. Caught stealing? You escape execution, but still pay the price."],
	"pacifist":["害怕冲突，也更少招惹麻烦。\n极乐世界的陷阱很少找上你。","You start more fearful, but fewer misfortunes and false paradises cross your path."],
	"judge":["不能骗人，也不能行窃。\n到了法庭和政坛，你却如鱼得水。","You cannot lie or steal. Trials and politics are your home ground."],
	"patient":["独自上路，无法开口或学习手语。\n怯懦和傲慢永远不会增长。","Travel alone. You cannot speak or learn sign language. Fear and pride never rise."],
	"swindler":["没人肯轻信你，连交易都更难。\n可你能骗过恶魔一次，白拿一件礼物。","Merchants distrust you. Trick the devil once for a free gift. Try twice and risk your soul."],
	"plague":["在驿站和酒馆，同行者都能回满生命。\n可一旦出手，敌友都会受伤。","Inns and taverns fully heal your party. Your attacks hit friend and foe alike."]
}

var current := ""
var rows := {}
var journey
var description: Label
var commit: Button
var back: Button
var prefs
var saved_panel: StyleBox
var art: Texture2D
var dissolve: Tween
var reveal := 1.:
	set(value):
		reveal = value
		queue_redraw()
var k := 1.
var edge := Vector2(60,0)
var brush: Font
var miniature := preload("res://origin_stage.gd").new()

class Passage extends Button:
	var chosen := false
	var portrait: Texture2D
	var crop: Vector3
	var heat := 0.:
		set(value):
			heat = value
			queue_redraw()
	var motion: Tween
	var rim := PackedVector2Array()
	func _ready() -> void:
		set_meta("portrait",true)
		flat = true
		clip_text = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for style in ["normal","hover","focus","pressed","hover_pressed"]:
			add_theme_stylebox_override(style,StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		for change in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
			change.connect(animate)
		# A flattened oval lock of brass around the enamel portrait.
		for i in 64:
			var v := Vector2.from_angle(i*TAU/64.)
			rim.append(Vector2(signf(v.x)*pow(absf(v.x),.55),signf(v.y)*pow(absf(v.y),.55)))
	func animate() -> void:
		if motion: motion.kill()
		motion = create_tween()
		motion.tween_property(self,"heat",1. if is_hovered() or has_focus() else 0.,.11)
	func _draw() -> void:
		if size.x < 3: return
		var c := Vector2(size.x*.5,size.y*.5-3.*heat+(2 if button_pressed else 0))
		var half := size*.5-Vector2.ONE*3
		var edge := Color("#cca476").lerp(PAPER,heat) if not chosen else Color("#ffcf85")
		var full := PackedVector2Array()
		var inset := PackedVector2Array()
		var uv := PackedVector2Array()
		var thumb := Vector2(crop.z,crop.z)
		var origin := Vector2(crop.x,crop.y)
		if portrait:
			thumb.x *= float(portrait.get_height())/portrait.get_width()
			origin = origin.clamp(thumb*.5,Vector2.ONE-thumb*.5)
		for p in rim:
			full.append(c+p*half)
			inset.append(c+p*(half-Vector2.ONE*3.))
			uv.append(origin+p*thumb*.5)
		draw_set_transform(Vector2(0,3))
		draw_colored_polygon(full,Color("#130b18d9"))
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(full,Color("#9d253b") if chosen else INK)
		if portrait:
			var tint := Color.WHITE if chosen else Color("#e8dddc").lerp(Color.WHITE,heat)
			draw_polygon(inset,PackedColorArray([tint]),uv,portrait)
		else:
			draw_circle(c,3.,GOLD)
		full.append(full[0])
		inset.append(inset[0])
		draw_polyline(full,edge if chosen or heat>0 else Color("#966948"),2.75 if chosen else 1.2,true)
		draw_polyline(inset,Color("#fdad68") if chosen else Color("#341823"),1.3,true)
		if chosen:
			var p := c+Vector2(0,half.y-2.)
			draw_circle(p,10.,Color("#4b1524"),true,-1.,true)
			draw_arc(p,10.,0,TAU,36,GOLD,1.6,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-4,0),p+Vector2(0,-7),p+Vector2(4,0),p+Vector2(0,7)]),PAPER)

func build(host) -> void:
	journey = host
	prefs = host.prefs
	saved_panel = journey.dock.get_theme_stylebox("panel")
	journey.dock.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	custom_minimum_size.y = 640
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	brush = Gallery.display_font() if prefs.language == "zh" else ThemeDB.fallback_font
	prefs.album.open()
	prefs.album.loaded.connect(page_loaded)
	add_child(miniature)
	miniature.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id in Roles.ORIGINS:
		var entry := Passage.new()
		var data: Array = Roles.ORIGINS[id]
		entry.text = prefs.t(data[0],data[1])
		entry.tooltip_text = entry.text
		entry.crop = FACES[id]
		entry.portrait = prefs.album.pictures.get(id)
		entry.pressed.connect(select.bind(id))
		rows[id]=entry
		add_child(entry)
	description = Label.new()
	description.add_theme_color_override("font_color",Color("#f1dccc"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.clip_text = true
	description.mouse_filter = MOUSE_FILTER_PASS
	add_child(description)
	back = action(prefs.t("返回首页","Return to title"),host.return_to_menu)
	commit = action(prefs.t("以此身份独自出发","Set out alone"),depart)
	commit.emphasis = true
	resized.connect(position_menu)
	select("scavenger" if host.origin_preview.is_empty() else host.origin_preview)
	rows[current].grab_focus()
	position_menu()

func action(label: String, fn: Callable) -> Button:
	var button := Ribbon.new()
	button.text = label
	button.clip_text = true
	button.pressed.connect(fn)
	add_child(button)
	return button

func _exit_tree() -> void:
	if not is_instance_valid(journey) or not is_instance_valid(journey.dock): return
	if saved_panel: journey.dock.add_theme_stylebox_override("panel",saved_panel)
	if journey.game.stage != journey.Run.Stage.ORIGIN: prefs.album.clear()

func page_loaded(id: String) -> void:
	if not is_inside_tree(): return
	rows[id].portrait = prefs.album.pictures[id]
	rows[id].queue_redraw()
	if id == current: change_art(id)

func change_art(id: String) -> void:
	var picture: Texture2D = prefs.album.pictures.get(id)
	if not picture:
		art = null
		prefs.album.request(id)
		return
	if picture == art: return
	if dissolve: dissolve.kill()
	art = picture
	# Change face on the same frame as the name. A slight lift in light avoids
	# superimposing two expressions when rapidly comparing the cast.
	reveal = .89
	dissolve = create_tween()
	dissolve.tween_property(self,"reveal",1.,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func depart() -> void:
	journey.act("origin:"+current)

func select(id: String) -> void:
	if current == id: return
	current = id
	journey.origin_preview = id
	miniature.cast_role(id)
	for key in rows:
		rows[key].chosen = key==id
		rows[key].queue_redraw()
	var role: Array = Roles.ORIGINS[id]
	description.text = prefs.t(INTRO[id][0],INTRO[id][1])
	description.tooltip_text = prefs.t(role[2],role[3])
	change_art(id)
	queue_redraw()

func position_menu() -> void:
	if not commit or size.x < 100: return
	k = minf(size.y/720.,size.x/1280.)
	edge = Vector2(maxf(52.*k,size.x*.046), (size.y-720.*k)*.5).round()
	var index := 0
	for entry: Button in rows.values():
		entry.size = Vector2.ONE*90.*k
		entry.position = (edge+Vector2((index%4)*101,353+floorf(index/4.)*104)*k).round()
		index+=1
	description.position = (edge+Vector2(1,180)*k).round()
	description.size = Vector2(422,72)*k
	description.add_theme_font_size_override("font_size",roundi((18 if prefs.language=="zh" else 17)*k))
	back.position = (edge+Vector2(0,600)*k).round()
	back.size = Vector2(147,56)*k
	commit.position = (edge+Vector2(153,600)*k).round()
	commit.size = Vector2(246,56)*k
	back.add_theme_font_size_override("font_size",roundi(17*k))
	commit.add_theme_font_size_override("font_size",roundi(20*k))
	queue_redraw()

func scene(texture: Texture2D, alpha: float) -> void:
	var zoom := maxf(size.x/texture.get_width(),size.y/texture.get_height())
	var extent := texture.get_size()*zoom
	var offset := ((size-extent)*Vector2(.68,.29)).round()
	draw_texture_rect(texture,Rect2(offset,extent),false,Color(1,1,1,alpha))

func rule(y: float) -> void:
	var mid := Vector2(197,y)
	for dir in [-1,1]:
		var h := Vector2(dir,0)
		draw_line(mid+h*8,mid+h*194,Color("#b77c53a3"),1.,true)
		draw_circle(mid+h*190,2.,GOLD,true,-1.,true)
	draw_colored_polygon(PackedVector2Array([mid+Vector2(-5,0),mid+Vector2(0,-3),mid+Vector2(5,0),mid+Vector2(0,3)]),GOLD)

func _draw() -> void:
	if current.is_empty() or size.x<100: return
	if art: scene(art,reveal)
	else: draw_rect(Rect2(Vector2.ZERO,size),Color("#1c1320"))
	var fade := minf(edge.x+340.*k,size.x*.29)
	var shade := PackedVector2Array([Vector2(fade,0),Vector2(size.x*.55,0),size*Vector2(.55,1),Vector2(fade,size.y)])
	var shadow := Color("#0e091a96")
	var off := Color("#130d1900")
	draw_rect(Rect2(0,0,fade,size.y),shadow)
	draw_polygon(shade,PackedColorArray([shadow,off,off,shadow]))
	draw_set_transform(edge,0.,Vector2.ONE*k)
	var job: Array = Roles.ORIGINS[current]
	var zh: bool = prefs.language == "zh"
	var font := ThemeDB.fallback_font
	draw_string(brush,Vector2(0,74),prefs.t("选择初始角色","Choose an origin"),HORIZONTAL_ALIGNMENT_LEFT,-1,26 if zh else 21,GOLD)
	var name_ : String = prefs.t(job[0],job[1])
	var px := 66 if zh else 45
	draw_string(brush,Vector2(-2,155),name_,HORIZONTAL_ALIGNMENT_LEFT,-1,px,PAPER)
	rule(256)
	var names := ["怯懦","傲慢","幸运","偷窃","诈骗"] if zh else ["Fear","Pride","Luck","Theft","Fraud"]
	for i in names.size():
		var x := -4.+i*81.
		var points: int = Roles.STATS[current][i]
		draw_string(font,Vector2(x,285),names[i],HORIZONTAL_ALIGNMENT_CENTER,76,16,Color("#d8b998"))
		draw_string(font,Vector2(x,316),str(points),HORIZONTAL_ALIGNMENT_CENTER,76,24,PAPER)
		if i: draw_line(Vector2(x-3,278),Vector2(x-3,312),Color("#bf986448"))
	rule(332)
