extends Control
## Last public result, retained across the rebuilding of the world and its dock.
## This layer never consumes input, submits a choice or owns a game reference.
const Print = preload("res://table_etching.gd")
const Cards = preload("res://core/table_cards.gd")
const GOLD := Color("#ffd28d")
const INK := Color("#241725")
var receipt := {}
var item := ""
var item_was_taken := false
var age := 0.
var duration := 0.
var previous := [] # Player's visible hand only, for one-card flip transitions.
@onready var prefs = get_node("/root/Preferences")

static func attach(host: Node):
	var layer := host.get_node_or_null("WagerEffects") as CanvasLayer
	if layer: return layer.get_child(0)
	layer = CanvasLayer.new()
	layer.name = "WagerEffects"
	layer.layer = 5
	host.add_child(layer)
	var slip := new()
	layer.add_child(slip)
	slip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return slip

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stop()

func stop() -> void:
	receipt.clear()
	item = ""
	set_process(false)
	set_process_input(false)
	hide()

func begin(seconds: float) -> void:
	age = 0.
	duration = seconds
	modulate.a = 1.
	show()
	queue_redraw()
	set_process(true)
	set_process_input(true)

func show_item(name_: String, took: bool) -> void:
	receipt.clear()
	item = name_
	item_was_taken = took
	begin(.87)

func show_result(public_pair: Array, verdict: String, forced: bool, joke := false) -> void:
	item = ""
	receipt = {"pair":public_pair.duplicate(),"verdict":verdict,"forced":forced,"joke":joke}
	begin(1.12 if public_pair.is_empty() else 1.95)

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		stop()

func _process(delta: float) -> void:
	age += delta
	if age>=duration:
		stop()
		return
	modulate.a = smoothstep(0.,.20,duration-age)
	if age < .61 or duration-age < .28: queue_redraw()

func _draw() -> void:
	var k := minf(size.x/1080.,size.y/720.)
	if k<=0.: return
	var a := Print.new(self,k)
	var extent := size/k
	if not item.is_empty():
		var rise := 1.-pow(1.-minf(age/.26,1.),3.)
		var at := Vector2(129,147.-rise*27.)
		a.origin(at)
		a.panel(Rect2(-105,-27,210,55),Color("#1b1524ee"),18,Print.GOLD)
		a.text(Vector2(24,9),prefs.word(item),149,16,Print.PAPER)
		a.text(Vector2(24,-12),prefs.t("已选中","Picked") if item_was_taken else prefs.t("已使用","Used"),149,13,GOLD)
		a.origin(at-Vector2(73,0),.52+rise*.34,-.46*(1.-rise))
		a.item_engraving(item)
		a.flourish(Vector2.ZERO,34.,minf(1.,age/.58))
	if receipt.is_empty(): return
	var center := Vector2(extent.x*.5,extent.y*.201)
	var pair: Array = receipt.pair
	var text_: String
	match receipt.verdict:
		"win": text_ = prefs.t("笑话牌 · 全胜","Joke wins all") if receipt.joke else prefs.t("你赢一分","You score")
		"loss": text_ = prefs.t("对方得分","They score")
		"tie": text_ = prefs.t("同牌加赛","Tie · Redeal")
		_: text_ = prefs.t("本轮跳过","Passed")
	var reveal := clampf((age-.035)/.31,0.,1.)
	var glow := sin(minf(1.,age/.56)*PI)
	a.origin(center)
	a.panel(Rect2(-228,-96,456,192),Color("#20121fe6"),29,Color("#c58d5a"))
	a.panel(Rect2(-222,-90,444,180),Color.TRANSPARENT,24,Color("#e8ae745e"))
	for i in 2:
		var sign_ := -1 if i==0 else 1
		var at := center+Vector2(sign_*(149.+(1.-reveal)*32.),(1.-reveal)*19.)
		var winner: bool = receipt.verdict == ("win" if i==0 else "loss")
		if winner: at.y -= glow*9.
		var flip := .0 if pair.is_empty() else reveal
		var scale_ := maxf(.04,absf(cos(flip*PI)))
		draw_set_transform(at*k,sign_*(.07+.09*(1.-reveal)),Vector2(scale_,1.)*k)
		var rect := Rect2(-52,-74,104,148)
		if flip < .5: a.card_back(rect)
		else: a.playing_card(rect,pair[i],true,winner)
		if winner and reveal>=.5: a.flourish(Vector2.ZERO,80.,clampf((age-.19)/.40,0.,1.))
	a.origin(center)
	for side in [-1,1]:
		a.text(Vector2(side*49.,-39),prefs.t("我方","You") if side<0 else prefs.t("对方","Rival"),74,15,Print.PAPER)
		a.diamond(Vector2(0,side*62.),4,6,GOLD)
	a.diamond(Vector2(0,-39),2,3,GOLD)
	if reveal>.50:
		var color := Color("#ff958e") if receipt.verdict=="loss" else GOLD
		a.text(Vector2.ZERO,text_,166,roundi(29.+glow*2.),color)
		if receipt.forced: a.text(Vector2(0,34),prefs.t("跳过被否决","Pass denied"),146,15,Print.PAPER)
		elif receipt.verdict=="tie": a.text(Vector2(0,34),prefs.t("各补一张","Draw one each"),150,15,Print.PAPER)
		else: a.eye(Vector2(0,37),15,Color("#cb9b68"))
