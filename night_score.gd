extends Node
## One stream per chapter, held across HUD, conversation and combat changes.
## Notes, weather and rhythms are baked offline. Only two voices during fades.
const TRACK := {
	"预葬墓园":"grave","借火驿道":"rail","昨日法庭":"court",
	"无针钟楼":"belfry","不散场马戏团":"circus","失页书库":"library","赊命酒馆":"tavern",
	"断旗军营":"camp","黑蜡陈列馆":"waxworks","沉井铸币厂":"mint",
	"明日总装厂":"mill","天王星·倒悬王庭":"orbit","身后戏院":"curtain",
	"第零行":"code","照常镇":"hill","枕下海":"dream","镜中":"mirror"
}
## Non-story rooms in the survey borrow a district's ambience. Only TRACK
## is iterated by the packer, so each soundtrack is present just once.
const AMBIENCE := {
	"镜像队伍":"镜中","守夜礼拜堂":"预葬墓园","岔路":"照常镇","回头路":"预葬墓园",
	"极乐世界":"枕下海","灰烬公证所":"身后戏院","渡鸦邮局":"失页书库","无名渡口":"天王星·倒悬王庭",
	"借火驿":"借火驿道","耳语酒屋":"赊命酒馆","当铺":"沉井铸币厂","奸商摊位":"不散场马戏团",
	"无声岗哨":"断旗军营","失物橱窗":"黑蜡陈列馆","熄火的蒸汽列车":"借火驿道",
	"终章门楼":"无针钟楼","扎克的契约厅":"昨日法庭","赌桌":"赊命酒馆"
}
const LENGTH := 24
var current := ""
var voice: AudioStreamPlayer
var retiring: AudioStreamPlayer
var transition: Tween
var held := false

static func track_for(place: String) -> String:
	return TRACK.get(AMBIENCE.get(place,place),"")

func pause_music(paused: bool) -> void:
	held=paused
	for player in [voice,retiring]:
		if is_instance_valid(player): player.stream_paused=held
	if transition and transition.is_valid():
		if held: transition.pause()
		else: transition.play()

func for_story(run) -> void:
	var place: String = run.road.chapter if run.road else ""
	if run.stage==run.Stage.BATTLE and run.battle and run.battle.mirror: place="镜中"
	if run.stage in [run.Stage.END,run.Stage.ORIGIN]: place=""
	select(track_for(place))

func select(key: String) -> void:
	if current==key: return
	current=key
	if transition: transition.kill()
	if is_instance_valid(retiring):
		retiring.stop()
		retiring.queue_free()
	retiring=voice
	voice=null
	transition=create_tween().set_parallel()
	if retiring:
		transition.tween_property(retiring,"volume_db",-64.,.72)
		transition.tween_callback(retiring.queue_free).set_delay(.78)
	if key.is_empty():
		if not retiring: transition.kill()
		return
	var data := FileAccess.get_file_as_bytes("res://assets/sound/"+key+".wav")
	var loop := AudioStreamWAV.load_from_buffer(data)
	if not loop: return
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = loop.mix_rate*LENGTH
	voice = AudioStreamPlayer.new()
	voice.bus = "Music"
	voice.stream = loop
	voice.volume_db = -54.
	add_child(voice)
	# A dummy audio driver can outlive very fast CI scenes at process shutdown.
	if DisplayServer.get_name()!="headless": voice.play()
	transition.tween_property(voice,"volume_db",-9.,1.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if held: pause_music(true)

func _exit_tree() -> void:
	if transition: transition.kill()
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
