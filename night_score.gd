extends Node
## One stream per chapter, held across HUD, conversation and combat changes.
## Notes, weather and rhythms are baked offline. Only two voices during fades.
const TRACK := {
	"预葬墓园":"grave","借火驿道":"rail","昨日法庭":"court",
	"明日总装厂":"mill","天王星·倒悬王庭":"orbit","身后戏院":"curtain",
	"第零行":"code","照常镇":"hill","枕下海":"dream","镜中":"mirror"
}
const LENGTH := 24
var current := ""
var voice: AudioStreamPlayer
var retiring: AudioStreamPlayer
var transition: Tween

func for_story(run) -> void:
	var place: String = run.road.chapter if run.road else ""
	if run.stage==run.Stage.BATTLE and run.battle and run.battle.mirror: place="镜中"
	if run.stage in [run.Stage.END,run.Stage.ORIGIN]: place=""
	select(TRACK.get(place,""))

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
	if key.is_empty(): return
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

func _exit_tree() -> void:
	if transition: transition.kill()
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
