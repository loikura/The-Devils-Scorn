extends Control
## Read-only presentation of the same seats. The run validates every submitted action.
signal submitted(action: String)
var game
var combat_group := ""
var target_actions := {}
var hit_areas := {}
const GOLD := Color("#edc28a")
const IVORY := Color("#e4dfd5")
const BLUE := Color("#84b6bd")
const RED := Color("#c28a78")

class PropButton extends Button:
	var action := ""
	var board_id := 0
	func _get_drag_data(_position: Vector2) -> Variant:
		var preview := Label.new()
		preview.text = text
		set_drag_preview(preview)
		return {"board": board_id, "action": action}

func _ready() -> void:
	custom_minimum_size = Vector2(0,154)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func set_targets(actions: Dictionary, group: String) -> void:
	combat_group = group
	target_actions.clear()
	if group != "basic" and not group.begins_with("skill"): return
	for action: String in actions:
		if action.begins_with(group+":"):
			target_actions[action.get_slice(":",1)] = action

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	for action in hit_areas:
		if hit_areas[action].has_point(event.position) and game.can_choose(action.get_slice("|",0)):
			accept_event()
			submitted.emit(action.get_slice("|",0))
			return

func _get_tooltip(at: Vector2) -> String:
	for action in hit_areas:
		if hit_areas[action].has_point(at): return str(game.options().get(action.get_slice("|",0),""))
	return ""

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	return game.stage == game.Stage.CART and at.y >= 60 and data is Dictionary and data.get("board") == get_instance_id() and game.can_choose(str(data.get("action","")))

func _drop_data(at: Vector2, data: Variant) -> void:
	if _can_drop_data(at,data):
		submitted.emit(str(data.action))

func prop(action: String, caption: String) -> Button:
	var button := PropButton.new()
	button.action = action
	button.board_id = get_instance_id()
	button.text = caption
	button.tooltip_text = "点按使用，或拖到桌面"
	button.pressed.connect(func(): submitted.emit(action))
	return button

func words(x: float, y: float, width: float, value: String, tint := IVORY, font_size := 16) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),get_node("/root/Preferences").word(value),HORIZONTAL_ALIGNMENT_CENTER,width,font_size,tint)

func _draw() -> void:
	if game == null: return
	hit_areas.clear()
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO,size),Color("#20262d"))
	if game.stage == game.Stage.BATTLE:
		var b = game.battle
		draw_line(Vector2(8,105),Vector2(w-8,105),Color("#837666"),2)
		for side in 2:
			var row: Array
			if b.phase == b.Phase.SETUP:
				row = (b.formation if not b.formation.is_empty() else game.members.keys()) if side == 0 or b.mirror else (["boss"] if b.cart_fight or b.gate_fight or b.trial or b.merchant != "" or b.creature != "" else (["guard","boss"] if b.witness else ["guard","archer","boss"]))
			else: row = b.living(side)
			for i in row.size():
				var id: String = row[i]
				var x := w * (0.43 - i*0.154 if side == 0 else 0.57+i*0.154)
				var target: String = target_actions.get(id,target_actions.get("all","") if side == 1 else "")
				if not target.is_empty():
					var area := Rect2(x-39,43,78,102)
					# Group attacks share one action; each eligible enemy remains clickable.
					hit_areas[target+"|"+id] = area
					draw_rect(area,Color("#554451"),true)
					draw_rect(area,Color("#b69a73"),false,1.5)
				var c := BLUE if side == 0 else RED
				var face := 1 if side == 0 else -1
				preload("res://woodcut.gd").traveler(self,Vector2(x,104),c.darkened(.18),1.05)
				draw_line(Vector2(x,78),Vector2(x+face*22,70),c,4)
				var boss_title := "岗哨守卫" if b.gate_fight else ("走私犯" if b.cart_fight else "守门首领")
				var title: String
				if b.units.has(id): title = b.units[id].name
				elif side == 0: title = game.members[id].name
				elif b.mirror: title = "镜中" + game.members[id].name
				elif b.creature != "": title = game.road.NAMES[b.creature]
				elif b.trial: title = "先判官"
				elif b.merchant != "": title = game.road.NAMES[b.merchant]
				else: title = {"guard":"持盾侍卫","archer":"提灯弩手","boss":boss_title}[id]
				words(x-51,126,102,title,c,14)
				if b.units.has(id):
					var u: Dictionary = b.units[id]
					draw_rect(Rect2(x-28,133,56,4),Color("#475059"))
					draw_rect(Rect2(x-28,133,56.*u.hp/u.max_hp,4),c)
				if b.units.has(id) and game.rules_version >= 15:
					var actor: Dictionary = b.units[id]
					words(x-55,151,110,"%d/%d  ·  盾%d" % [actor.hp,actor.max_hp,actor.guard],IVORY,13)
				if id == b.turn: words(x-45,35,90,"▼ 行动中",GOLD,14)
		return
	var merchant: bool = game.stage == game.Stage.CART
	var title := "走私犯" if merchant or game.wager_source == game.Stage.CART else "对家"
	words(0,24,w,title,GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(w*.18,58),Vector2(w*.82,58),Vector2(w-10,145),Vector2(10,145)]),Color("#544438") if merchant else Color("#304b4c"))
	if merchant:
		var road = game.road
		if road.refuses():
			words(0,110,w,"已收桌",GOLD)
			return
		var things: Array = road.stock if road.tab == "trade" else (["地图", "桌角钥匙"] if road.distracted and game.Road.KEY in road.stock else ["账本"])
		if road.invited and road.tab == "talk": things = things + ["宴杯"]
		for i in things.size():
			var x := w/2 + (i-(things.size()-1)*.5)*minf(w*.15,107)
			draw_rect(Rect2(x-43,82,86,38),Color("#302c2a"))
			words(x-43,106,86,things[i],IVORY,14)
	elif game.stage == game.Stage.SELECT_FIGHTER:
		words(0,108,w,get_node("/root/Preferences").t("等待入座","Waiting for a player"),IVORY)
	else:
		var cards := mini(8,game.table.hands[0].size())
		for i in cards:
			var x := w*.5 + (i-(cards-1)*.5)*37
			draw_rect(Rect2(x-13,67,26,37),Color("#956d58"))
			draw_rect(Rect2(x-10,70,20,31),GOLD,false,1)
		words(0,133,w,"第 %d 小轮 · 抢 %d 胜" % [game.table.round_no,game.table.goal],IVORY,15)
