extends Control
## A separate, transient viewer. No Journey, player profile, chapter ledger
## or loot RNG is constructed when the title dispatches --survey.
const Directory=preload("res://future/directory.gd")
const Places=preload("res://future/places.gd")
const Score=preload("res://night_score.gd")
const Roles=preload("res://core/characters.gd")
const Gallery=preload("res://gallery.gd")
const Chapel=preload("res://chapel_walk.gd")
const World=preload("res://future/atlas_world.gd")
const GOLD=Color("e8c98e")
const PAPER=Color("fff0d3")

const Burial=preload("res://core/burial.gd")
var grave=Burial.new(Time.get_ticks_usec())
var score:=Score.new()
var view:Control
var directory:Control
var place:String=Places.SOLAR
var catalog:=Places.names()
var actors:=Roles.ORIGINS.keys()
var roster:Array=[]
var leader:=0
var party_size:=1
var paused:=false
var hidden_ui:=false
var shade:=Control.new()
var hud:=Control.new()
var site_label:Label
var near_zoom:=1.
# Inspection links only. Unlike the chapter gates, these carry no rewards
# or encounters. Each end specifies its actual walkable landing spot.
const LINKS={
	"预葬墓园":[[Vector2(0,-14),Places.HALL]],
	Places.HALL:[[Vector2(0,-.05),"预葬墓园"]],
	"借火驿道":[[Vector2(-3.,-6.),"熄火的蒸汽列车"]],
	"熄火的蒸汽列车":[[Vector2(0,9.1),"借火驿道"]],
	"岔路":[[Vector2(-6.93,-7.88),"回头路"],[Vector2(1.84,-8.47),"借火驿"],[Vector2(8.51,-6.59),"耳语酒屋"]],
	"回头路":[[Vector2(0,9.),"岔路"]],
	"借火驿":[[Vector2(0,9.),"岔路"]],
	"耳语酒屋":[[Vector2(0,9.),"岔路"]]
}
var threshold:Label
var by_door:=""

func destination()->String:
	if paused or directory.visible or not is_instance_valid(view) or not LINKS.has(place):return ""
	if place==Burial.REGION:
		var door:Vector2=grave.positions["door" if grave.inside else "flat"]
		if view.at.distance_squared_to(door)<=2.25 and view.paths.clear(view.at,door):
			return Burial.REGION if grave.inside else Burial.ROOM
		if grave.inside:return ""
	for link in LINKS[place]:
		var spot:Vector2=link[0]
		if view.at.distance_squared_to(spot)>2.25:continue
		if place==Places.HALL:
			if view.traversable(view.at,spot):return link[1]
		elif view.paths.clear(view.at,spot):return link[1]
	return ""

func _process(_delta:float)->void:
	var next:=destination()
	if next==by_door:return
	by_door=next
	threshold.visible=not next.is_empty()
	if threshold.visible:threshold.text="E   "+next

func through()->void:
	var next:=destination()
	if next.is_empty():return
	by_door=""
	threshold.hide()
	if place==Burial.REGION and next in [Burial.REGION,Burial.ROOM]:
		grave.inside=not grave.inside
		rebuild(false,"apartment")
		return
	visit(next,true)


func _ready()->void:
	name="Survey"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	# The screen catches clicks when the map is inactive, including clicks
	# in the transparent part of the star chart and over the chapel's floor.
	shade.name="Shield"
	shade.mouse_filter=MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(score)
	build_hud()
	directory=Directory.new()
	directory.name="Directory"
	add_child(directory)
	directory.selected.connect(visit)
	rebuild(false)
	toggle_directory(true)

func members()->Array:
	var result:=[]
	for n in party_size:result.append(actors[(leader+n)%actors.size()])
	return result

func rebuild(preserve:bool,source:="")->void:
	var pose:Dictionary={}
	var point:=Vector2(0,8)
	if place==Burial.REGION:
		point=Vector2(0,16)
		if source==Places.HALL:point=Vector2(0,-12.4)
		elif source=="apartment":point=Vector2(0,4.5) if grave.inside else Vector2(-15,-7.4)
	elif source=="熄火的蒸汽列车":point=Vector2(-3.,-4.25)
	elif source=="岔路":point=Vector2(0,6.5)
	elif place=="岔路" and not source.is_empty():
		for link in LINKS[place]:
			if link[1]==source:point=link[0]+Vector2(0,1.85)
	if is_instance_valid(view):
		if preserve:
			if place==Places.HALL:pose=view.save_pose()
			else:
				point=view.at
				for item in ["orbit","yaw","panorama","overview","zoom"]:
					if item in view:pose[item]=view.get(item)
		remove_child(view)
		view.queue_free()
	roster=members()
	near_zoom=1.
	if place==Places.HALL:
		var nave:=Chapel.new()
		nave.survey_only=true
		nave.inside=source=="预葬墓园"
		nave.preview_angles=true
		nave.party=roster.duplicate()
		nave.resume_pose=pose
		view=nave
	else:
		var area:=World.new()
		area.place=place
		if place==Burial.REGION:
			area.yard=grave
			if grave.inside:area.place=Burial.ROOM
		area.survey=true
		area.roster=roster.duplicate()
		area.spawn=point
		for item in pose:area.set(item,pose[item])
		view=area
	view.name="SurveyWorld"
	view.mouse_filter=MOUSE_FILTER_STOP
	view.size=size
	add_child(view)
	move_child(view,0)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	score.select(Score.track_for(place))
	refresh()

func visit(id:String,door:=false)->void:
	if not id in catalog:return
	var old_place:=place
	var changed:=place!=id
	place=id
	if changed:grave.inside=false
	paused=false
	if changed:rebuild(false,old_place if door else "")
	toggle_directory(false)

func jump(offset:int)->void:
	visit(catalog[posmod(catalog.find(place)+offset,catalog.size())])

func toggle_directory(open:bool)->void:
	if open:directory.focus_place(place)
	else:directory.hide()
	refresh()

func change_role()->void:
	leader=(leader+1)%actors.size()
	rebuild(true)

func change_party(n:int=0)->void:
	if n==0:n=party_size%3+1
	if party_size==n:return
	party_size=clampi(n,1,3)
	rebuild(true)

func switch_pause()->void:
	paused=not paused
	refresh()

func switch_hud()->void:
	hidden_ui=not hidden_ui
	refresh()

func refresh()->void:
	var frozen:=paused or directory.visible
	if score.held!=paused:score.pause_music(paused)
	shade.visible=frozen
	view.process_mode=Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	hud.visible=not directory.visible and not hidden_ui
	site_label.text=Burial.ROOM if place==Burial.REGION and grave.inside else place
	if paused:site_label.text+="   ·   暂停"

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
	if event.keycode in [KEY_ESCAPE,KEY_F1]:
		toggle_directory(not directory.visible)
	elif directory.visible:return
	else:
		match event.keycode:
			KEY_E:through()
			KEY_PAGEUP:jump(-1)
			KEY_PAGEDOWN:jump(1)
			KEY_F4:switch_hud()
			KEY_P:switch_pause()
			KEY_C:change_role()
			KEY_1,KEY_2,KEY_3:change_party(event.keycode-KEY_1+1)
			KEY_V:
				if place!=Places.HALL or paused:return
				if view.zoom>.741:
					near_zoom=view.zoom
					view.zoom=.74
				else:view.zoom=maxf(near_zoom,.75)
			_:return
	get_viewport().set_input_as_handled()

func build_hud()->void:
	hud.name="Hud"
	hud.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	threshold=Label.new()
	threshold.mouse_filter=Control.MOUSE_FILTER_IGNORE
	threshold.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	threshold.add_theme_constant_override("outline_size",5)
	threshold.custom_minimum_size=Vector2(200,40)
	threshold.visible=false
	hud.add_child(threshold)
	threshold.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_MINSIZE)
	threshold.position.y-=19.
	site_label=Label.new()
	site_label.position=Vector2(28,20)
	site_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	site_label.add_theme_color_override("font_color",GOLD)
	site_label.add_theme_constant_override("outline_size",5)
	site_label.add_theme_font_override("font",Gallery.display_font())
	site_label.add_theme_font_size_override("font_size",22)
	hud.add_child(site_label)

