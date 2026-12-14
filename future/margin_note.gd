extends Control
## Read-only ink over the world. No backdrop panel, focus targets or click blockers.
const Gallery=preload("res://gallery.gd")
var last_line:=""
var title:=Label.new()
var aim:=Label.new()
var whisper:=Label.new()
var timer:Tween
func _ready()->void:
	name="ChapterNote"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(30,20)
	size=Vector2(334,122)
	for label:Label in [title,aim,whisper]:
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("0b0a13b3"))
		label.add_theme_color_override("font_shadow_color",Color("070611d8"))
		label.add_theme_constant_override("shadow_offset_y",2)
		label.add_theme_font_size_override("font_size",16)
		label.add_theme_color_override("font_color",Color("ebe1cf"))
		add_child(label)
	title.add_theme_font_override("font",Gallery.display_font())
	title.add_theme_font_size_override("font_size",25)
	title.add_theme_color_override("font_color",Color("ffd693"))
	title.position=Vector2(20,0)
	aim.position=Vector2(20,39)
	aim.size=Vector2(338,25)
	aim.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	whisper.position=Vector2(20,72)
	whisper.add_theme_font_size_override("font_size",15)
	whisper.add_theme_color_override("font_color",Color("bcded4"))
	whisper.size=Vector2(365,48)
	whisper.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	whisper.max_lines_visible=2
	whisper.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
func _draw()->void:
	var gem:=Vector2(3,17)
	for k:int in [8,5,2]:
		var p:=PackedVector2Array([gem+Vector2.UP*k,gem+Vector2.RIGHT*k*.64,gem+Vector2.DOWN*k,gem+Vector2.LEFT*k*.64])
		draw_colored_polygon(p,Color("25151e") if k==5 else Color("ebbb79"))
	draw_line(Vector2(3,25),Vector2(3,59),Color("caa66b95"),1.)
	for i in 40:
		draw_line(Vector2(20+i*5,35),Vector2(25+i*5,35),Color(.94,.72,.46,(40-i)*.014),1.)
func set_objective(where:String,goal:String,notice:String="")->void:
	if where!=title.text:
		whisper.text=""
		last_line=""
	title.text=where
	aim.text=goal
	if notice.is_empty() or notice==last_line:return
	last_line=notice
	if timer:timer.kill()
	whisper.text=notice
	whisper.modulate.a=1.
	timer=create_tween()
	timer.tween_interval(3.4)
	timer.tween_property(whisper,"modulate:a",0.,.65)
