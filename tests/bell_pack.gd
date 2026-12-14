extends SceneTree
## Executed from an absolute path beside (never inside) a release PCK.
const PORTRAITS := {
	"scavenger":"hood","thief":"swift","sheriff":"marshal","pacifist":"hd_pacifist",
	"judge":"hd_judge","patient":"hd_patient","swindler":"hd_swindler","plague":"hd_plague"
}
var failures := 0
var checks := 0

func verify(ok:bool,what:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("Pack test failed: "+what)

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var args := OS.get_cmdline_user_args()
	var branch := "rehearsal" if "--rehearse" in args else "grave" if "--grave" in args else "survey" if "--survey" in args else "knock" if "--knock" in args else "review" if "--review" in args else "menu"
	var profile := OS.get_environment("APPDATA").replace("\\","/").path_join("ScornBellPreview")
	verify(OS.get_user_data_dir().replace("\\","/").simplify_path()==profile.simplify_path(),"isolated user data: "+OS.get_user_data_dir())
	verify(not FileAccess.file_exists("res://tests/bell_pack.gd"),"only use the PCK")
	var start:String = ProjectSettings.get_setting("application/run/main_scene")
	verify(change_scene_to_file(start)==OK,"load main scene")
	for i in 12: await process_frame
	var cast=load("res://future/pixel_cast.gd")
	verify(cast.sheets.unpack("thief",54)!=null,"paper atlas included")
	if branch=="rehearsal":
		var g=current_scene.game
		verify(g.stage==g.Stage.BATTLE and g.battle.creature=="digger" and g.battle.lines[0].size()==3,"live digger rehearsal")
		verify(current_scene.pawn_path=="user://rehearsal-pawn.cfg" and not FileAccess.file_exists("user://pawn.cfg"),"separate ticket")
	elif branch=="grave":
		verify(current_scene.game.stage==current_scene.game.Stage.ORIGIN,"grave origin")
		verify(current_scene.pawn_path=="user://burial-preview-pawn.cfg","vigil profile")
	elif branch=="menu":
		verify(current_scene and current_scene.has_node("Menu/StartGame"),"start button")
		verify(current_scene and current_scene.has_node("Menu/Tutorial"),"tutorial")
		verify(current_scene and current_scene.get_node("Zack").texture != null,"title painting")
	elif branch=="survey":
		verify(current_scene and current_scene.name=="Survey" and current_scene.directory.visible,"survey startup")
		if current_scene and current_scene.name=="Survey":
			var survey=current_scene
			verify(survey.catalog.size()==34,"all places")
			for place in survey.catalog:
				survey.directory.selected.emit(place)
				await process_frame
				verify(survey.place==place and not survey.directory.visible,"menu "+place)
				verify(survey.view.survey_only if place=="守夜礼拜堂" else (survey.view.survey and survey.view.targets.is_empty()),"no encounters "+place)
			survey.change_party(3)
			survey.change_role()
			verify(survey.roster.size()==3 and survey.leader==1,"party change")
			survey.switch_pause()
			verify(not survey.view.can_process(),"pause")
			survey.toggle_directory(true)
			verify(survey.directory.visible,"return")
			verify(not FileAccess.file_exists("user://pawn.cfg"),"isolated pawn")
	elif branch=="review":
		verify(current_scene and current_scene.get("catalog") != null,"review catalog")
		if current_scene and current_scene.get("catalog") != null:
			var catalog=current_scene.catalog
			catalog.main_action.pressed.emit()
			await process_frame
			var preview=current_scene.session
			verify(preview and preview.world.has_node("Chapel/ChapelWalk"),"review chapel")
			verify(preview and preview.is_node_ready() and preview.dock.visible and preview.default_dock!=null and preview.note.get_parent()==preview,"legacy review initialization")
			current_scene.back()
			await process_frame
			verify(catalog.visible and not current_scene.session,"return to directory")
	else:
		verify(current_scene and current_scene.has_node("World/Chapel/ChapelWalk"),"direct chapter")
		if current_scene and current_scene.get("game"):
			var game=current_scene.game
			verify(game.stage==game.Stage.CHAPEL and game.leader=="scavenger","scavenger at gate")
			verify(not game.chapel.pixel and current_scene.pawn_path=="user://knock-pawn.cfg","HD and separate ledger")
			var offers: Array=[]
			for button in current_scene.box.find_children("*","Button",true,false): offers.append(button.text)
			for option in ["拿铃舌","拿喜钱","牵它的手"]: verify(option in offers,"option "+option)
	if branch=="review":
		var gallery=load("res://gallery.gd")
		var fixtures=load("res://review_fixtures.gd")
		var actors=load("res://ink_actor.gd")
		for key in PORTRAITS:
			var art=gallery.actor(key)
			verify(art and art==gallery.texture(PORTRAITS[key]) and art.get_height()>=1000,"HD "+key)
			verify(cast.walk(key,2,1.)!=null and cast.sheets.unpack(key,55)!=null,"baked walk "+key)
			verify(actors.portrait(key)==cast.frame(key,0,0),"shared portrait "+key)
			verify(not FileAccess.file_exists("res://assets/soft/walk_"+key+".png"),"retired sheet "+key)
			verify(FileAccess.file_exists("res://assets/soft/origin_"+key+".png"),"origin "+key)
		for chapter in fixtures.chapters(): verify(gallery.texture(gallery.region(chapter))!=null,chapter)
		for id in ["rose_window","glass_stag","bell_keeper","page_boy","slate","tapestry","entourage"]:
			verify(gallery.texture(id)!=null,"art "+id)
		for id in gallery.GOODS.values(): verify(gallery.texture(id)!=null,"item "+id)
		for id in load("res://night_score.gd").TRACK.values(): verify(FileAccess.file_exists("res://assets/sound/"+id+".wav"),"music "+id)
		for id in gallery.FINAL: verify(gallery.actor(id)!=null,"boss "+id)
		verify(gallery.actor("watchman")==gallery.texture("bell_keeper"),"watchman")
		await process_frame
	print("PCK ",branch," / ",checks," checks / ",failures," failures / ",OS.get_user_data_dir())
	quit(1 if failures else 0)
